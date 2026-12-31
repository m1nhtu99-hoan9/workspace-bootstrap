use std::{ffi::OsString, fs::File, io::{self, Read, Write}, os::{fd::{AsRawFd, FromRawFd}, unix::process::{CommandExt, ExitStatusExt}}, process::{Child, Command, Stdio}, sync::atomic::{AtomicI32, Ordering}, time::{Duration, Instant}};
use vte::{Params, Parser, Perform};
const MODES: &[u16] = &[1, 7, 12, 25, 47, 1000, 1002, 1003, 1004, 1006, 1015, 1016, 1047, 1048, 1049, 2004, 2026];
const RESET: &[u8] = b"\x1b[=0u\x1b[<u\x1b[?1;7;12;47;1000;1002;1003;1004;1006;1015;1016;1047;1048;1049;2004;2026l\x1b[?7;25h\x1b[0 q\x1b[0m";
static STOP: AtomicI32 = AtomicI32::new(0);
static RESIZE: AtomicI32 = AtomicI32::new(0);
extern "C" fn signal(n: i32) { if n == libc::SIGWINCH { RESIZE.store(1, Ordering::Relaxed); } else { STOP.store(n, Ordering::Relaxed); } }
pub fn uid() -> u32 {
    // SAFETY: geteuid takes no pointers and has no preconditions.
    unsafe { libc::geteuid() }
}
#[derive(Default)]
struct Screen(Vec<u8>);
impl Perform for Screen {
    fn print(&mut self, c: char) { if !c.is_control() { self.0.extend_from_slice(c.encode_utf8(&mut [0; 4]).as_bytes()); } }
    fn execute(&mut self, b: u8) { if matches!(b, 8..=13) { self.0.push(b); } }
    fn esc_dispatch(&mut self, i: &[u8], ignore: bool, b: u8) { if !ignore && i.is_empty() && matches!(b, b'7' | b'8' | b'D' | b'E' | b'M' | b'=' | b'>') { self.0.extend_from_slice(&[27, b]); } }
    fn csi_dispatch(&mut self, p: &Params, i: &[u8], ignore: bool, a: char) {
        let allowed = match (i, a) {
            (b"", 'A'|'B'|'C'|'D'|'E'|'F'|'G'|'H'|'I'|'J'|'K'|'L'|'M'|'P'|'S'|'T'|'X'|'Z'|'@'|'a'|'b'|'d'|'e'|'f'|'m'|'r'|'s'|'u') => true,
            (b"?", 'h'|'l') => p.iter().all(|s| s.len() == 1 && MODES.contains(&s[0])),
            (b">"|b"<"|b"=", 'u') => true,
            (b" ", 'q') => p.len() == 1 && p.iter().all(|s| s.len() == 1 && s[0] <= 6),
            _ => false,
        };
        if ignore || !allowed { return; }
        self.0.extend_from_slice(b"\x1b[");
        if i != b" " { self.0.extend_from_slice(i); }
        for (n, s) in p.iter().enumerate() { if n > 0 { self.0.push(b';'); }
            for (m, v) in s.iter().enumerate() { if m > 0 { self.0.push(b':'); } let _ = write!(self.0, "{v}"); }
        }
        if i == b" " { self.0.push(b' '); } self.0.push(a as u8);
    }
}
#[derive(Default)]
struct Filter { parser: Parser, screen: Screen, gate: u8, utf: [u8; 4], len: usize, need: usize }
impl Filter {
    fn character(&mut self, c: char) {
        if self.gate >= 2 {
            if matches!(c, '\x07'|'\x18'|'\x1a'|'\u{9c}') || self.gate == 3 && c == '\\' || self.gate == 4 && ('@'..='~').contains(&c) { self.gate = 0; }
            else if self.gate != 4 { self.gate = if c == '\x1b' { 3 } else { 2 }; }
            return;
        }
        if ('\u{80}'..='\u{9f}').contains(&c) {
            self.parser.advance(&mut self.screen, b"\x18");
            self.gate = match c { '\u{90}'|'\u{98}'|'\u{9d}'|'\u{9e}'|'\u{9f}' => 2, '\u{9b}' => 4, _ => 0 }; return;
        }
        if self.gate == 1 {
            self.gate = 0;
            if matches!(c, 'P'|'X'|']'|'^'|'_') { self.parser.advance(&mut self.screen, b"\x18"); self.gate = 2; return; }
            self.parser.advance(&mut self.screen, b"\x1b");
        }
        if c == '\x1b' { self.gate = 1; } else { self.parser.advance(&mut self.screen, c.encode_utf8(&mut [0; 4]).as_bytes()); }
    }
    fn feed(&mut self, bytes: &[u8]) {
        for &b in bytes {
            if self.need != 0 && !(128..192).contains(&b) { self.need = 0; self.len = 0; }
            if self.need == 0 {
                if b < 160 { self.character(b as char); continue; }
                self.need = match b { 194..=223 => 2, 224..=239 => 3, 240..=244 => 4, _ => continue }; self.len = 0;
            }
            self.utf[self.len] = b; self.len += 1;
            if self.len == self.need { if let Ok(s) = std::str::from_utf8(&self.utf[..self.len]) { if let Some(c) = s.chars().next() { self.character(c); } } self.need = 0; self.len = 0; }
        }
    }
}
fn check(n: i32) -> io::Result<()> { if n < 0 { Err(io::Error::last_os_error()) } else { Ok(()) } }
struct Terminal { original: libc::termios, flags: i32, handlers: Vec<(i32, libc::sigaction)> }
impl Drop for Terminal {
    fn drop(&mut self) {
        // SAFETY: saved attributes belong to the still-open standard terminal descriptor.
        unsafe { libc::tcsetattr(0, libc::TCSANOW, &self.original); }
        STOP.store(0, Ordering::Relaxed); let _ = send(1, RESET);
        // SAFETY: the saved flags belong to the still-open standard output descriptor.
        unsafe { libc::fcntl(1, libc::F_SETFL, self.flags); }
        // SAFETY: each saved sigaction was read from the same valid signal number.
        unsafe { for (n, old) in &self.handlers { libc::sigaction(*n, old, std::ptr::null_mut()); } }
    }
}
impl Terminal {
    fn enter() -> io::Result<Self> {
        // SAFETY: all FFI pointers reference initialized, live local storage; descriptors are standard I/O.
        unsafe {
            if libc::isatty(0) != 1 || libc::isatty(1) != 1 { return Err(io::Error::other("tty requires terminal stdin and stdout; run from a terminal")); }
            let mut original = std::mem::zeroed(); check(libc::tcgetattr(0, &mut original))?;
            let flags = libc::fcntl(1, libc::F_GETFL); check(flags)?;
            let mut guard = Self { original, flags, handlers: Vec::new() };
            STOP.store(0, Ordering::Relaxed); RESIZE.store(1, Ordering::Relaxed);
            for n in [libc::SIGWINCH, libc::SIGTERM, libc::SIGHUP, libc::SIGINT, libc::SIGQUIT] {
                let mut new: libc::sigaction = std::mem::zeroed(); new.sa_sigaction = signal as *const () as usize; libc::sigemptyset(&mut new.sa_mask);
                let mut old = std::mem::zeroed(); check(libc::sigaction(n, &new, &mut old))?; guard.handlers.push((n, old));
            }
            let mut raw = original; libc::cfmakeraw(&mut raw); check(libc::tcsetattr(0, libc::TCSANOW, &raw))?;
            check(libc::fcntl(1, libc::F_SETFL, flags | libc::O_NONBLOCK))?; Ok(guard)
        }
    }
}
struct Process(Child, bool);
impl Process {
    fn ended(&self) -> io::Result<bool> {
        // SAFETY: waitid examines this child without reaping, preserving process-group identity.
        unsafe { let mut info: libc::siginfo_t = std::mem::zeroed(); check(libc::waitid(libc::P_PID, self.0.id(), &mut info, libc::WEXITED | libc::WNOHANG | libc::WNOWAIT))?; Ok(info.si_pid() != 0) }
    }
    fn finish(&mut self) -> io::Result<std::process::ExitStatus> {
        // SAFETY: the child has not been reaped, so its process group cannot be reused.
        unsafe { libc::kill(-(self.0.id() as i32), libc::SIGKILL); } let status = self.0.wait()?; self.1 = false; Ok(status)
    }
}
impl Drop for Process { fn drop(&mut self) { if self.1 { let _ = self.finish(); } } }
fn size(fd: i32) -> io::Result<()> {
    // SAFETY: both ioctls use the platform winsize type and valid terminal descriptors.
    unsafe { let mut ws: libc::winsize = std::mem::zeroed(); check(libc::ioctl(0, libc::TIOCGWINSZ, &mut ws))?; check(libc::ioctl(fd, libc::TIOCSWINSZ, &ws)) }
}
fn send(fd: i32, bytes: &[u8]) -> io::Result<()> {
    let end = Instant::now() + Duration::from_secs(5); let mut left = bytes;
    while !left.is_empty() {
        if STOP.load(Ordering::Relaxed) != 0 || Instant::now() >= end { return Err(io::Error::other("terminal write stopped")); }
        let mut poll = libc::pollfd { fd, events: libc::POLLOUT, revents: 0 };
        // SAFETY: poll sees one live pollfd and write sees the live remainder of the byte slice.
        unsafe { if libc::poll(&mut poll, 1, 100) <= 0 { continue; }
            let n = libc::write(fd, left.as_ptr().cast(), left.len());
            if n > 0 { left = &left[n as usize..]; } else if n < 0 && !matches!(io::Error::last_os_error().kind(), io::ErrorKind::Interrupted|io::ErrorKind::WouldBlock) { return Err(io::Error::last_os_error()); }
        }
    } Ok(())
}
pub fn run(args: &[OsString]) -> io::Result<i32> {
    let args = args.strip_prefix(&[OsString::from("--")]).ok_or_else(|| io::Error::other("usage: box-guard tty -- COMMAND ARGS"))?;
    let command = args.first().ok_or_else(|| io::Error::other("tty needs a command after --"))?;
    let _terminal = Terminal::enter()?; let (mut master, mut slave) = (-1, -1);
    // SAFETY: openpty writes two descriptor slots; null optional arguments use platform defaults.
    unsafe { check(libc::openpty(&mut master, &mut slave, std::ptr::null_mut(), std::ptr::null_mut(), std::ptr::null_mut()))?; }
    // SAFETY: successful openpty returned two uniquely owned descriptors, transferred immediately to File.
    let (mut master, slave) = unsafe { (File::from_raw_fd(master), File::from_raw_fd(slave)) };
    let fd = master.as_raw_fd();
    // SAFETY: fcntl changes only the owned PTY master's flags.
    unsafe { check(libc::fcntl(fd, libc::F_SETFD, libc::FD_CLOEXEC))?; check(libc::fcntl(fd, libc::F_SETFL, libc::O_NONBLOCK))?; }
    size(fd)?;
    let mut cmd = Command::new(command); cmd.args(&args[1..]).stdin(Stdio::from(slave.try_clone()?)).stdout(Stdio::from(slave.try_clone()?)).stderr(Stdio::from(slave));
    // SAFETY: only async-signal-safe syscalls run after fork; no allocation occurs in this closure.
    unsafe { cmd.pre_exec(|| { if libc::setsid() < 0 || libc::ioctl(0, libc::TIOCSCTTY as _, 0) < 0 { return Err(io::Error::last_os_error()); } Ok(()) }); }
    let mut child = Process(cmd.spawn()?, true); drop(cmd);
    let mut filter = Filter::default(); let mut buf = [0; 8192]; let mut closed = false; let mut drain = None;
    loop {
        if STOP.load(Ordering::Relaxed) != 0 { return Ok(128 + STOP.load(Ordering::Relaxed)); }
        if RESIZE.swap(0, Ordering::Relaxed) != 0 { size(fd)?; }
        let mut polls = [libc::pollfd { fd: 0, events: libc::POLLIN, revents: 0 }, libc::pollfd { fd: if closed { -1 } else { fd }, events: libc::POLLIN, revents: 0 }];
        // SAFETY: poll borrows the two initialized descriptors for the duration of this call.
        let ready = unsafe { libc::poll(polls.as_mut_ptr(), 2, 100) };
        if ready < 0 { if io::Error::last_os_error().kind() == io::ErrorKind::Interrupted { continue; } return Err(io::Error::last_os_error()); }
        if polls[0].revents != 0 { let n = io::stdin().read(&mut buf)?; if n == 0 { return Ok(2); } send(fd, &buf[..n])?; }
        if polls[1].revents != 0 { match master.read(&mut buf) {
            Ok(0) => closed = true,
            Ok(n) => { filter.feed(&buf[..n]); send(1, &filter.screen.0)?; filter.screen.0.clear(); }
            Err(e) if e.kind() == io::ErrorKind::WouldBlock || e.kind() == io::ErrorKind::Interrupted => {},
            Err(e) if e.raw_os_error() == Some(libc::EIO) => closed = true,
            Err(e) => return Err(e),
        }}
        if child.ended()? { let deadline = drain.get_or_insert_with(|| Instant::now() + Duration::from_secs(1)); if closed || Instant::now() >= *deadline { break; } }
    }
    let status = child.finish()?; Ok(status.code().unwrap_or_else(|| 128 + status.signal().unwrap_or(1)))
}
#[cfg(test)]
#[path = "../tests/unit/terminal.rs"]
mod tests;
