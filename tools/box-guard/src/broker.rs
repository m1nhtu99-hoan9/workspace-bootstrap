#![forbid(unsafe_code)]
use std::{env, fs, io::{self, BufReader, Read, Write}, net::{SocketAddr, TcpStream}, os::unix::{fs::{MetadataExt, PermissionsExt}, net::{UnixListener, UnixStream}}, path::Path, sync::{Arc, atomic::{AtomicUsize, Ordering}}, thread, time::{Duration, Instant}};
const HEAD: usize = 32 * 1024;
const HEADERS: usize = 64;
const BODY: usize = 16 * 1024 * 1024;
const RESPONSE: usize = 64 * 1024 * 1024;
const CONNECTIONS: usize = 16;
const IDLE: Duration = Duration::from_secs(5);
const UPSTREAM_IDLE: Duration = Duration::from_secs(90);
const TOTAL: Duration = Duration::from_secs(600);
fn bad() -> io::Error { io::Error::new(io::ErrorKind::InvalidData, "invalid HTTP framing") }
trait Socket: Read + Write { fn timeout(&self, time: Duration) -> io::Result<()>; }
macro_rules! socket { ($t:ty) => { impl Socket for $t { fn timeout(&self, t: Duration) -> io::Result<()> { self.set_read_timeout(Some(t))?; self.set_write_timeout(Some(t)) } } }; }
socket!(UnixStream); socket!(TcpStream);
struct Wire<S> { socket: S, end: Instant, idle: Duration }
impl<S: Socket> Wire<S> {
    fn arm(&self) -> io::Result<()> { self.socket.timeout(self.end.checked_duration_since(Instant::now()).filter(|t| !t.is_zero()).ok_or_else(bad)?.min(self.idle)) }
}
impl<S: Socket> Read for Wire<S> { fn read(&mut self, b: &mut [u8]) -> io::Result<usize> { self.arm()?; self.socket.read(b) } }
impl<S: Socket> Write for Wire<S> {
    fn write(&mut self, b: &[u8]) -> io::Result<usize> { self.arm()?; self.socket.write(b) }
    fn flush(&mut self) -> io::Result<()> { self.socket.flush() }
}
fn line(r: &mut impl Read, limit: usize) -> io::Result<Vec<u8>> {
    let mut out = Vec::new();
    loop { let mut b = [0]; r.read_exact(&mut b)?; out.push(b[0]);
        if out.len() > limit { return Err(bad()); }
        if b[0] == b'\n' { if !out.ends_with(b"\r\n") { return Err(bad()); } return Ok(out); }
    }
}
fn head(r: &mut impl Read) -> io::Result<Vec<u8>> {
    let mut out = line(r, HEAD)?;
    loop { let l = line(r, HEAD - out.len())?; let done = l == b"\r\n";
        if !done && (l[0].is_ascii_whitespace() || l.contains(&b'\t') || l[..l.len()-2].ends_with(b" ")) { return Err(bad()); }
        out.extend(l); if done { return Ok(out); }
    }
}
#[derive(Clone, Copy)]
enum Frame { Length(usize), Chunked, Eof }
fn framing(h: &[httparse::Header<'_>], request: bool, limit: usize) -> io::Result<Frame> {
    let mut length = None; let mut chunked = false;
    for h in h { match h.name.to_ascii_lowercase().as_str() {
        "content-length" => { if length.is_some() || h.value.is_empty() || !h.value.iter().all(u8::is_ascii_digit) { return Err(bad()); }
            length = Some(std::str::from_utf8(h.value).map_err(|_| bad())?.parse::<usize>().map_err(|_| bad())?); }
        "transfer-encoding" => { if chunked || !h.value.eq_ignore_ascii_case(b"chunked") { return Err(bad()); } chunked = true; }
        _ => {}
    }}
    if chunked && length.is_some() { return Err(bad()); }
    match (length, chunked) { (Some(n), false) if n <= limit => Ok(Frame::Length(n)), (None, true) => Ok(Frame::Chunked), (None, false) if !request => Ok(Frame::Eof), _ => Err(bad()) }
}
fn body(r: &mut impl Read, w: &mut impl Write, f: Frame, limit: usize) -> io::Result<()> {
    let mut total: usize = 0; let mut buf = [0; 8192];
    let mut copy = |n: usize, r: &mut dyn Read| -> io::Result<()> {
        total = total.checked_add(n).filter(|n| *n <= limit).ok_or_else(bad)?;
        let mut left = n; while left > 0 { let take = left.min(buf.len()); let got = r.read(&mut buf[..take])?; if got == 0 { return Err(bad()); } w.write_all(&buf[..got])?; left -= got; } Ok(())
    };
    match f {
        Frame::Length(n) => copy(n, r),
        Frame::Chunked => { loop {
            let l = line(r, 32)?; let s = &l[..l.len()-2];
            if s.is_empty() || !s.iter().all(u8::is_ascii_hexdigit) { return Err(bad()); }
            let n = usize::from_str_radix(std::str::from_utf8(s).map_err(|_| bad())?, 16).map_err(|_| bad())?;
            if n == 0 { if line(r, 2)? != b"\r\n" { return Err(bad()); } return Ok(()); }
            copy(n, r)?; if line(r, 2)? != b"\r\n" { return Err(bad()); }
        } },
        Frame::Eof => { loop { let n = r.read(&mut buf)?; if n == 0 { return Ok(()); }
            total += n; if total > limit { return Err(bad()); } w.write_all(&buf[..n])?;
        } }
    }
}
fn hop(name: &str, headers: &[httparse::Header<'_>]) -> bool {
    matches!(name, "host" | "connection" | "keep-alive" | "proxy-connection" | "proxy-authenticate" | "proxy-authorization" | "te" | "trailer" | "transfer-encoding" | "upgrade" | "content-length" | "authorization" | "x-api-key") ||
        headers.iter().filter(|h| h.name.eq_ignore_ascii_case("connection")).any(|h| h.value.split(|b| *b == b',').any(|v| String::from_utf8_lossy(v).trim().eq_ignore_ascii_case(name)))
}
fn headers(w: &mut impl Write, hs: &[httparse::Header<'_>], token: &[u8]) -> io::Result<()> {
    for h in hs { if !hop(&h.name.to_ascii_lowercase(), hs) && !h.name.as_bytes().windows(token.len()).chain(h.value.windows(token.len())).any(|s| s == token) {
        w.write_all(h.name.as_bytes())?; w.write_all(b": ")?; w.write_all(h.value)?; w.write_all(b"\r\n")?;
    }} Ok(())
}
struct Config { upstream: SocketAddr, token: String, auth: String }
fn exchange(client: &mut BufReader<Wire<UnixStream>>, cfg: &Config, started: &mut bool) -> io::Result<()> {
    let raw = head(client)?; let mut slots = [httparse::EMPTY_HEADER; HEADERS]; let mut req = httparse::Request::new(&mut slots);
    if !req.parse(&raw).map_err(|_| bad())?.is_complete() { return Err(bad()); }
    let path = req.path.ok_or_else(bad)?;
    if req.method != Some("POST") || req.version != Some(1) || !matches!(path, "/v1/messages" | "/v1/messages?beta=true" | "/v1/responses" | "/v1/chat/completions") || !raw.starts_with(format!("POST {path} HTTP/1.1\r\n").as_bytes()) { return Err(bad()); }
    if req.headers.iter().any(|h| h.name.eq_ignore_ascii_case("upgrade") || h.name.eq_ignore_ascii_case("expect") || h.name.to_ascii_lowercase().starts_with("sec-websocket-")) { return Err(bad()); }
    let f = framing(req.headers, true, BODY)?; let mut payload = Vec::new(); body(client, &mut payload, f, BODY)?;
    let end = client.get_ref().end;
    let socket = TcpStream::connect_timeout(&cfg.upstream, end.checked_duration_since(Instant::now()).ok_or_else(bad)?.min(IDLE))?;
    let mut upstream = BufReader::new(Wire { socket, end, idle: UPSTREAM_IDLE });
    let u = upstream.get_mut(); write!(u, "POST {path} HTTP/1.1\r\nHost: {}\r\n", cfg.upstream)?;
    headers(u, req.headers, cfg.token.as_bytes())?;
    write!(u, "{}: {}{}\r\nContent-Length: {}\r\nConnection: close\r\n\r\n", cfg.auth, if cfg.auth == "authorization" { "Bearer " } else { "" }, cfg.token, payload.len())?;
    u.write_all(&payload)?; drop(payload);
    let raw = head(&mut upstream)?; let mut slots = [httparse::EMPTY_HEADER; HEADERS]; let mut res = httparse::Response::new(&mut slots);
    if !res.parse(&raw).map_err(|_| bad())?.is_complete() || res.version != Some(1) { return Err(bad()); }
    let status = res.code.filter(|n| (200..=599).contains(n)).ok_or_else(bad)?;
    let f = framing(res.headers, false, RESPONSE)?; let c = client.get_mut();
    *started = true; write!(c, "HTTP/1.1 {status} Upstream\r\n")?; headers(c, res.headers, cfg.token.as_bytes())?;
    c.write_all(b"Connection: close\r\n\r\n")?;
    if status == 204 || status == 304 { return Ok(()); }
    body(&mut upstream, c, f, RESPONSE)
}
fn handle(socket: UnixStream, cfg: &Config) {
    let mut client = BufReader::new(Wire { socket, end: Instant::now() + TOTAL, idle: IDLE }); let mut started = false;
    if exchange(&mut client, cfg, &mut started).is_err() && !started { let _ = client.get_mut().write_all(b"HTTP/1.1 400 Refused\r\nContent-Length: 0\r\nConnection: close\r\n\r\n"); }
}
struct Slot(Arc<AtomicUsize>);
impl Drop for Slot { fn drop(&mut self) { self.0.fetch_sub(1, Ordering::AcqRel); } }
pub fn run(args: &[std::ffi::OsString]) -> io::Result<i32> {
    if !(2..=3).contains(&args.len()) { return Err(io::Error::other("usage: box-guard broker SOCKET LOOPBACK_IP:PORT [authorization|x-api-key]")); }
    let upstream: SocketAddr = args[1].to_str().ok_or_else(bad)?.parse().map_err(|_| bad())?;
    if !upstream.ip().is_loopback() || upstream.port() == 0 { return Err(io::Error::other("upstream must be a loopback IP with a port")); }
    let token = env::var("UPSTREAM_TOKEN").map_err(|_| io::Error::other("set UPSTREAM_TOKEN before starting the broker"))?;
    if token.is_empty() || !token.bytes().all(|b| (33..=126).contains(&b)) { return Err(io::Error::other("UPSTREAM_TOKEN must contain nonempty printable ASCII without spaces")); }
    let auth = match args.get(2) { Some(s) => s.to_str().ok_or_else(bad)?, None => "authorization" };
    if !matches!(auth, "authorization" | "x-api-key") { return Err(io::Error::other("auth header must be authorization or x-api-key")); }
    let path = Path::new(&args[0]); let parent = path.parent().filter(|p| !p.as_os_str().is_empty()).ok_or_else(bad)?;
    let meta = fs::symlink_metadata(parent)?;
    if !meta.is_dir() || meta.uid() != crate::tty::uid() || meta.mode() & 0o7777 != 0o700 { return Err(io::Error::other("socket parent must be owned by this user with mode 0700")); }
    let listener = UnixListener::bind(path)?; fs::set_permissions(path, fs::Permissions::from_mode(0o600))?;
    let cfg = Arc::new(Config { upstream, token, auth: auth.to_owned() }); let active = Arc::new(AtomicUsize::new(0));
    for incoming in listener.incoming() { let socket = match incoming { Ok(s) => s, Err(e) if matches!(e.kind(), io::ErrorKind::Interrupted | io::ErrorKind::ConnectionAborted) => continue, Err(e) => return Err(e) };
        if active.fetch_update(Ordering::AcqRel, Ordering::Acquire, |n| (n < CONNECTIONS).then_some(n + 1)).is_err() {
            socket.set_write_timeout(Some(IDLE))?; let _ = (&socket).write_all(b"HTTP/1.1 503 Busy\r\nContent-Length: 0\r\nConnection: close\r\n\r\n"); continue;
        }
        let slot = Slot(active.clone()); let cfg = cfg.clone();
        let _ = thread::Builder::new().spawn(move || { let _slot = slot; handle(socket, &cfg); });
    } Ok(0)
}
#[cfg(test)]
#[path = "../tests/unit/broker.rs"]
mod tests;
