use std::{
    collections::VecDeque,
    ffi::OsString,
    fs::File,
    io::{self, Read, Write},
    os::{
        fd::{AsRawFd, FromRawFd},
        unix::process::{CommandExt, ExitStatusExt},
    },
    process::{Child, Command, Stdio},
    sync::atomic::{AtomicI32, Ordering},
};
use vte::{Params, Parser, Perform};

const MODES: &[u16] = &[
    1, 7, 12, 25, 1000, 1002, 1003, 1004, 1006, 1015, 1016, 1049, 2004, 2026,
];
// Ghostty restores the saved cursor on 1049l even if the main screen is active.
// Revisit the alternate screen to clear its separate keyboard stack even after a normal exit.
const RESET: &[u8] = concat!(
    "\x1b7\x1b[?1049l\x1b[?1049h\x1b[<8u\x1b[0m\x1b[?1049l\x1b[<8u",
    "\x1b[r\x1b8\x1b[?1;12;1000;1002;1003;1004;1006;1015;1016;2004l",
    "\x1b>\x1b[?7;25h\x1b[0 q\x1b[0m\x1b[?2026l",
)
.as_bytes();
const PENDING_BYTES: usize = 64 * 1024;
const READ_BYTES: usize = 4096;
// The reserve covers a read batch plus a completed CSI's fixed-size parameter array.
const RENDER_RESERVE: usize = 16 * 1024;
const POLL_MILLISECONDS: i32 = 100;
static STOP: AtomicI32 = AtomicI32::new(0);
static RESIZE: AtomicI32 = AtomicI32::new(0);

extern "C" fn signal(number: i32) {
    if number == libc::SIGWINCH {
        RESIZE.store(1, Ordering::Relaxed);
    } else {
        STOP.store(number, Ordering::Relaxed);
    }
}

pub fn uid() -> u32 {
    // SAFETY: geteuid takes no pointers and has no preconditions.
    unsafe { libc::geteuid() }
}

#[derive(Default)]
struct Screen {
    output: VecDeque<u8>,
}

impl Write for Screen {
    fn write(&mut self, bytes: &[u8]) -> io::Result<usize> {
        self.output.extend(bytes);
        Ok(bytes.len())
    }

    fn flush(&mut self) -> io::Result<()> {
        Ok(())
    }
}

impl Perform for Screen {
    fn print(&mut self, character: char) {
        if !character.is_control() {
            self.output
                .extend(character.encode_utf8(&mut [0; 4]).as_bytes());
        }
    }

    fn execute(&mut self, byte: u8) {
        if matches!(byte, 7..=13) {
            self.output.push_back(byte);
        }
    }

    fn esc_dispatch(&mut self, intermediates: &[u8], ignore: bool, byte: u8) {
        if !ignore
            && intermediates.is_empty()
            && matches!(byte, b'7' | b'8' | b'D' | b'E' | b'M' | b'=' | b'>')
        {
            self.output.extend([27, byte]);
        }
    }

    fn csi_dispatch(
        &mut self,
        parameters: &Params,
        intermediates: &[u8],
        ignore: bool,
        action: char,
    ) {
        let allowed = match (intermediates, action) {
            (
                b"",
                'A' | 'B' | 'C' | 'D' | 'E' | 'F' | 'G' | 'H' | 'I' | 'J' | 'K' | 'L' | 'M' | 'P'
                | 'S' | 'T' | 'X' | 'Z' | '@' | 'a' | 'b' | 'd' | 'e' | 'f' | 'm' | 'r' | 's' | 'u',
            ) => true,
            (b"?", 'h' | 'l') => parameters
                .iter()
                .all(|part| part.len() == 1 && MODES.contains(&part[0])),
            (b">" | b"<" | b"=", 'u') => true,
            (b" ", 'q') => {
                parameters.len() == 1
                    && parameters
                        .iter()
                        .all(|part| part.len() == 1 && part[0] <= 6)
            }
            _ => false,
        };
        if ignore || !allowed {
            return;
        }
        self.output.extend(b"\x1b[");
        if intermediates != b" " {
            self.output.extend(intermediates);
        }
        for (index, parameter) in parameters.iter().enumerate() {
            if index > 0 {
                self.output.push_back(b';');
            }
            for (subindex, value) in parameter.iter().enumerate() {
                if subindex > 0 {
                    self.output.push_back(b':');
                }
                let _ = write!(self, "{value}");
            }
        }
        if intermediates == b" " {
            self.output.push_back(b' ');
        }
        self.output.push_back(action as u8);
    }
}

#[derive(Default, PartialEq, Eq)]
enum ControlState {
    #[default]
    Ground,
    Escape,
    ControlString,
    ControlStringEscape,
    C1Csi,
}

#[derive(Default)]
struct Filter {
    parser: Parser,
    screen: Screen,
    state: ControlState,
    osc: bool,
    utf8: [u8; 4],
    utf8_length: usize,
    utf8_expected: usize,
}

impl Filter {
    fn character(&mut self, character: char) {
        match self.state {
            ControlState::ControlString | ControlState::ControlStringEscape => {
                if matches!(character, '\x18' | '\x1a' | '\u{9c}')
                    || self.osc && character == '\x07'
                    || self.state == ControlState::ControlStringEscape && character == '\\'
                {
                    self.state = ControlState::Ground;
                } else {
                    self.state = if character == '\x1b' {
                        ControlState::ControlStringEscape
                    } else {
                        ControlState::ControlString
                    };
                }
                return;
            }
            ControlState::C1Csi => {
                if matches!(character, '\x07' | '\x18' | '\x1a' | '\u{9c}')
                    || ('@'..='~').contains(&character)
                {
                    self.state = ControlState::Ground;
                }
                return;
            }
            _ => {}
        }
        if ('\u{80}'..='\u{9f}').contains(&character) {
            self.parser.advance(&mut self.screen, b"\x18");
            self.osc = character == '\u{9d}';
            self.state = match character {
                '\u{90}' | '\u{98}' | '\u{9d}' | '\u{9e}' | '\u{9f}' => ControlState::ControlString,
                '\u{9b}' => ControlState::C1Csi,
                _ => ControlState::Ground,
            };
            return;
        }
        if self.state == ControlState::Escape {
            self.state = ControlState::Ground;
            if matches!(character, 'P' | 'X' | ']' | '^' | '_') {
                self.parser.advance(&mut self.screen, b"\x18");
                self.osc = character == ']';
                self.state = ControlState::ControlString;
                return;
            }
            self.parser.advance(&mut self.screen, b"\x1b");
        }
        if character == '\x1b' {
            self.state = ControlState::Escape;
        } else {
            self.parser.advance(
                &mut self.screen,
                character.encode_utf8(&mut [0; 4]).as_bytes(),
            );
        }
    }

    fn feed(&mut self, bytes: &[u8]) {
        for &byte in bytes {
            if self.utf8_expected != 0 && !(128..192).contains(&byte) {
                self.utf8_expected = 0;
                self.utf8_length = 0;
            }
            if self.utf8_expected == 0 {
                if byte < 160 {
                    self.character(byte as char);
                    continue;
                }
                self.utf8_expected = match byte {
                    194..=223 => 2,
                    224..=239 => 3,
                    240..=244 => 4,
                    _ => continue,
                };
                self.utf8_length = 0;
            }
            self.utf8[self.utf8_length] = byte;
            self.utf8_length += 1;
            if self.utf8_length == self.utf8_expected {
                if let Ok(text) = std::str::from_utf8(&self.utf8[..self.utf8_length]) {
                    if let Some(character) = text.chars().next() {
                        self.character(character);
                    }
                }
                self.utf8_expected = 0;
                self.utf8_length = 0;
            }
        }
    }
}

fn check(result: i32) -> io::Result<()> {
    if result < 0 {
        Err(io::Error::last_os_error())
    } else {
        Ok(())
    }
}

fn transient(error: &io::Error) -> bool {
    matches!(
        error.kind(),
        io::ErrorKind::Interrupted | io::ErrorKind::WouldBlock
    )
}

struct Terminal {
    original: libc::termios,
    flags: [i32; 2],
    handlers: Vec<(i32, libc::sigaction)>,
    reset_display: bool,
}

impl Drop for Terminal {
    fn drop(&mut self) {
        // SAFETY: saved attributes and flags belong to the still-open standard terminal descriptors.
        unsafe {
            libc::tcsetattr(0, libc::TCSANOW, &self.original);
            libc::fcntl(1, libc::F_SETFL, self.flags[1] | libc::O_NONBLOCK);
            // A stalled terminal must not delay signal cleanup; emergency reset is best effort.
            if self.reset_display {
                libc::write(1, RESET.as_ptr().cast(), RESET.len());
            }
            for (descriptor, flags) in self.flags.iter().enumerate() {
                libc::fcntl(descriptor as i32, libc::F_SETFL, *flags);
            }
        }
        // SAFETY: each saved sigaction was read from the same valid signal number.
        unsafe {
            for (number, old) in &self.handlers {
                libc::sigaction(*number, old, std::ptr::null_mut());
            }
        }
    }
}

impl Terminal {
    fn enter() -> io::Result<Self> {
        // SAFETY: all FFI pointers reference live local storage; descriptors are standard I/O.
        unsafe {
            if libc::isatty(0) != 1 || libc::isatty(1) != 1 {
                return Err(io::Error::other(
                    "tty requires terminal stdin and stdout; run from a terminal",
                ));
            }
            let mut original = std::mem::zeroed();
            check(libc::tcgetattr(0, &mut original))?;
            let flags = [libc::fcntl(0, libc::F_GETFL), libc::fcntl(1, libc::F_GETFL)];
            for value in flags {
                check(value)?;
            }
            let mut guard = Self {
                original,
                flags,
                handlers: Vec::new(),
                reset_display: false,
            };
            STOP.store(0, Ordering::Relaxed);
            RESIZE.store(1, Ordering::Relaxed);
            for number in [
                libc::SIGWINCH,
                libc::SIGTERM,
                libc::SIGHUP,
                libc::SIGINT,
                libc::SIGQUIT,
            ] {
                let mut new: libc::sigaction = std::mem::zeroed();
                new.sa_sigaction = signal as *const () as usize;
                libc::sigemptyset(&mut new.sa_mask);
                let mut old = std::mem::zeroed();
                check(libc::sigaction(number, &new, &mut old))?;
                guard.handlers.push((number, old));
            }
            let mut raw = original;
            libc::cfmakeraw(&mut raw);
            check(libc::tcsetattr(0, libc::TCSANOW, &raw))?;
            for (descriptor, flags) in flags.iter().enumerate() {
                check(libc::fcntl(
                    descriptor as i32,
                    libc::F_SETFL,
                    flags | libc::O_NONBLOCK,
                ))?;
            }
            Ok(guard)
        }
    }
}

struct Process {
    child: Child,
    unreaped: bool,
}

impl Process {
    fn ended(&self) -> io::Result<bool> {
        // SAFETY: waitid examines this child without reaping, preserving process-group identity.
        unsafe {
            let mut info: libc::siginfo_t = std::mem::zeroed();
            check(libc::waitid(
                libc::P_PID,
                self.child.id(),
                &mut info,
                libc::WEXITED | libc::WNOHANG | libc::WNOWAIT,
            ))?;
            Ok(info.si_pid() != 0)
        }
    }

    fn kill_group(&self) {
        // SAFETY: the child has not been reaped, so its process group cannot be reused.
        unsafe {
            libc::kill(-(self.child.id() as i32), libc::SIGKILL);
        }
    }

    fn finish(&mut self) -> io::Result<std::process::ExitStatus> {
        self.kill_group();
        let status = self.child.wait()?;
        self.unreaped = false;
        Ok(status)
    }
}

impl Drop for Process {
    fn drop(&mut self) {
        if self.unreaped {
            let _ = self.finish();
        }
    }
}

fn size(descriptor: i32) -> io::Result<()> {
    // SAFETY: both ioctls use the platform winsize type and valid terminal descriptors.
    unsafe {
        let mut window: libc::winsize = std::mem::zeroed();
        check(libc::ioctl(0, libc::TIOCGWINSZ, &mut window))?;
        check(libc::ioctl(descriptor, libc::TIOCSWINSZ, &window))
    }
}

fn open_pty(original: &libc::termios) -> io::Result<(File, File)> {
    let (mut master, mut slave) = (-1, -1);
    let mut settings = *original;
    // SAFETY: openpty writes two descriptor slots and reads the saved terminal settings.
    unsafe {
        check(libc::openpty(
            &mut master,
            &mut slave,
            std::ptr::null_mut(),
            &mut settings,
            std::ptr::null_mut(),
        ))?;
    }
    // SAFETY: successful openpty returned two uniquely owned descriptors, transferred to File.
    let (master, slave) = unsafe { (File::from_raw_fd(master), File::from_raw_fd(slave)) };
    // SAFETY: fcntl changes only the flags of the two owned PTY descriptors.
    unsafe {
        for file in [&master, &slave] {
            check(libc::fcntl(
                file.as_raw_fd(),
                libc::F_SETFD,
                libc::FD_CLOEXEC,
            ))?;
        }
        check(libc::fcntl(
            master.as_raw_fd(),
            libc::F_SETFL,
            libc::O_NONBLOCK,
        ))?;
    }
    size(master.as_raw_fd())?;
    Ok((master, slave))
}

fn spawn(args: &[OsString], slave: File) -> io::Result<Process> {
    let mut command = Command::new(&args[0]);
    command
        .args(&args[1..])
        .env_remove("UPSTREAM_TOKEN")
        .stdin(Stdio::from(slave.try_clone()?))
        .stdout(Stdio::from(slave.try_clone()?))
        .stderr(Stdio::from(slave));
    // SAFETY: only async-signal-safe syscalls run after fork; no allocation occurs in this closure.
    unsafe {
        command.pre_exec(|| {
            if libc::setsid() < 0 || libc::ioctl(0, libc::TIOCSCTTY as _, 0) < 0 {
                return Err(io::Error::last_os_error());
            }
            Ok(())
        });
    }
    let child = command.spawn()?;
    Ok(Process {
        child,
        unreaped: true,
    })
}

fn write_pending(descriptor: i32, pending: &mut VecDeque<u8>) -> io::Result<()> {
    let bytes = pending.as_slices().0;
    // SAFETY: write borrows the live first slice; the descriptor is nonblocking.
    let written = unsafe { libc::write(descriptor, bytes.as_ptr().cast(), bytes.len()) };
    if written < 0 {
        let error = io::Error::last_os_error();
        return if transient(&error) {
            Ok(())
        } else {
            Err(error)
        };
    }
    if written == 0 {
        return Err(io::Error::new(
            io::ErrorKind::WriteZero,
            "terminal write made no progress",
        ));
    }
    pending.drain(..written as usize);
    Ok(())
}

fn read_pending(
    reader: &mut impl Read,
    pending: &mut VecDeque<u8>,
    bytes: &mut [u8],
) -> io::Result<bool> {
    let available = bytes.len().min(PENDING_BYTES - pending.len());
    match reader.read(&mut bytes[..available]) {
        Ok(0) => Ok(false),
        Ok(count) => {
            pending.extend(&bytes[..count]);
            Ok(true)
        }
        Err(error) if transient(&error) => Ok(true),
        Err(error) => Err(error),
    }
}

fn read_stdin(pending: &mut VecDeque<u8>, bytes: &mut [u8]) -> io::Result<bool> {
    // SAFETY: descriptor 0 stays open; ManuallyDrop prevents File from closing it.
    let mut stdin = std::mem::ManuallyDrop::new(unsafe { File::from_raw_fd(0) });
    read_pending(&mut *stdin, pending, bytes)
}

struct Relay {
    master: File,
    child: Process,
    filter: Filter,
    input: VecDeque<u8>,
    stdin_open: bool,
    master_closed: bool,
    child_finished: bool,
    reset_queued: bool,
}

impl Relay {
    fn polls(&self) -> [libc::pollfd; 3] {
        let can_read_input = self.stdin_open && self.input.len() < PENDING_BYTES;
        let can_read_output = !self.master_closed
            && self.filter.screen.output.len() <= PENDING_BYTES - RENDER_RESERVE;
        let master_events = if can_read_output { libc::POLLIN } else { 0 }
            | if !self.input.is_empty() {
                libc::POLLOUT
            } else {
                0
            };
        [
            libc::pollfd {
                fd: if can_read_input { 0 } else { -1 },
                events: libc::POLLIN,
                revents: 0,
            },
            libc::pollfd {
                fd: if master_events != 0 {
                    self.master.as_raw_fd()
                } else {
                    -1
                },
                events: master_events,
                revents: 0,
            },
            libc::pollfd {
                fd: if self.filter.screen.output.is_empty() {
                    -1
                } else {
                    1
                },
                events: libc::POLLOUT,
                revents: 0,
            },
        ]
    }

    fn read_output(&mut self, bytes: &mut [u8]) -> io::Result<()> {
        match self.master.read(bytes) {
            Ok(0) => self.master_closed = true,
            Ok(count) => self.filter.feed(&bytes[..count]),
            Err(error) if transient(&error) => {}
            Err(error) if error.raw_os_error() == Some(libc::EIO) => self.master_closed = true,
            Err(error) => return Err(error),
        }
        if self.master_closed {
            self.stdin_open = false;
            self.input.clear();
        }
        Ok(())
    }

    fn run(&mut self) -> io::Result<i32> {
        let mut bytes = [0; READ_BYTES];
        loop {
            let stop = STOP.load(Ordering::Relaxed);
            if stop != 0 {
                return Ok(128 + stop);
            }
            if RESIZE.swap(0, Ordering::Relaxed) != 0 && !self.master_closed {
                size(self.master.as_raw_fd())?;
            }
            let mut polls = self.polls();
            // SAFETY: poll borrows the three initialized descriptors for the duration of this call.
            let ready = unsafe { libc::poll(polls.as_mut_ptr(), 3, POLL_MILLISECONDS) };
            if ready < 0 {
                let error = io::Error::last_os_error();
                if transient(&error) {
                    continue;
                }
                return Err(error);
            }
            if STOP.load(Ordering::Relaxed) != 0 {
                continue;
            }
            if polls[0].revents != 0 && !read_stdin(&mut self.input, &mut bytes)? {
                return Ok(2);
            }
            if polls[1].revents & (libc::POLLIN | libc::POLLHUP | libc::POLLERR) != 0
                && self.filter.screen.output.len() <= PENDING_BYTES - RENDER_RESERVE
            {
                self.read_output(&mut bytes)?;
            }
            if polls[1].revents & libc::POLLOUT != 0 && !self.input.is_empty() {
                if let Err(error) = write_pending(self.master.as_raw_fd(), &mut self.input) {
                    if error.raw_os_error() != Some(libc::EIO) {
                        return Err(error);
                    }
                    self.stdin_open = false;
                    self.input.clear();
                }
            }
            if polls[2].revents != 0 {
                write_pending(1, &mut self.filter.screen.output)?;
            }
            if !self.child_finished && self.child.ended()? {
                self.child_finished = true;
                self.stdin_open = false;
                self.input.clear();
                self.child.kill_group();
            }
            if self.child_finished && self.master_closed && !self.reset_queued {
                self.filter.screen.output.extend(RESET);
                self.reset_queued = true;
            }
            if self.child_finished && self.master_closed && self.filter.screen.output.is_empty() {
                let status = self.child.finish()?;
                return Ok(status
                    .code()
                    .unwrap_or_else(|| 128 + status.signal().unwrap_or(1)));
            }
        }
    }
}

pub fn reset() -> io::Result<i32> {
    let mut stdout = io::stdout().lock();
    stdout.write_all(RESET)?;
    stdout.flush()?;
    Ok(0)
}

pub fn run(args: &[OsString]) -> io::Result<i32> {
    let args = args
        .strip_prefix(&[OsString::from("--")])
        .filter(|args| !args.is_empty())
        .ok_or_else(|| io::Error::other("usage: box-guard tty -- COMMAND ARGS"))?;
    let mut terminal = Terminal::enter()?;
    let (master, slave) = open_pty(&terminal.original)?;
    let mut relay = Relay {
        master,
        child: spawn(args, slave)?,
        filter: Filter::default(),
        input: VecDeque::new(),
        stdin_open: true,
        master_closed: false,
        child_finished: false,
        reset_queued: false,
    };
    terminal.reset_display = true;
    let result = relay.run();
    terminal.reset_display = !relay.reset_queued || !relay.filter.screen.output.is_empty();
    result
}

#[cfg(test)]
#[path = "../tests/unit/terminal.rs"]
mod tests;
