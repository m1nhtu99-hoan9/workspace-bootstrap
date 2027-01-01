#![forbid(unsafe_code)]
use std::{
    env, fs,
    io::{self, BufReader, Read, Write},
    net::{Shutdown, SocketAddr, TcpStream},
    os::unix::{
        fs::{MetadataExt, PermissionsExt},
        net::{UnixListener, UnixStream},
    },
    path::Path,
    sync::{
        Arc,
        atomic::{AtomicUsize, Ordering},
    },
    thread,
    time::{Duration, Instant},
};

const HEAD: usize = 32 * 1024;
const HEADERS: usize = 64;
const BODY: usize = 16 * 1024 * 1024;
const RESPONSE: usize = 64 * 1024 * 1024;
const CONNECTIONS: usize = 16;
const REQUEST_IDLE: Duration = Duration::from_secs(5);
const UPSTREAM_IDLE: Duration = Duration::from_secs(270);
const TOTAL: Duration = Duration::from_secs(600);
const ACCEPT_RETRY: Duration = Duration::from_millis(100);

fn bad() -> io::Error {
    io::Error::new(io::ErrorKind::InvalidData, "invalid HTTP framing")
}

fn too_large() -> io::Error {
    io::Error::new(io::ErrorKind::FileTooLarge, "HTTP size limit exceeded")
}

fn expired() -> io::Error {
    io::Error::new(io::ErrorKind::TimedOut, "HTTP deadline exceeded")
}

trait Socket: Read + Write {
    fn read_timeout(&self, duration: Duration) -> io::Result<()>;
    fn write_timeout(&self, duration: Duration) -> io::Result<()>;
}

macro_rules! socket {
    ($socket:ty) => {
        impl Socket for $socket {
            fn read_timeout(&self, duration: Duration) -> io::Result<()> {
                self.set_read_timeout(Some(duration))
            }
            fn write_timeout(&self, duration: Duration) -> io::Result<()> {
                self.set_write_timeout(Some(duration))
            }
        }
    };
}
socket!(UnixStream);
socket!(TcpStream);

struct Wire<Stream> {
    socket: Stream,
    end: Instant,
    read_idle: Duration,
    write_idle: Duration,
}

impl<Stream> Wire<Stream> {
    fn timeout(&self, idle: Duration) -> io::Result<Duration> {
        self.end
            .checked_duration_since(Instant::now())
            .filter(|duration| !duration.is_zero())
            .map(|remaining| remaining.min(idle))
            .ok_or_else(expired)
    }
}

impl<Stream: Socket> Read for Wire<Stream> {
    fn read(&mut self, bytes: &mut [u8]) -> io::Result<usize> {
        self.socket.read_timeout(self.timeout(self.read_idle)?)?;
        self.socket.read(bytes)
    }
}

impl<Stream: Socket> Write for Wire<Stream> {
    fn write(&mut self, bytes: &[u8]) -> io::Result<usize> {
        self.socket.write_timeout(self.timeout(self.write_idle)?)?;
        self.socket.write(bytes)
    }

    fn flush(&mut self) -> io::Result<()> {
        self.socket.flush()
    }
}

fn line(reader: &mut impl Read, limit: usize) -> io::Result<Vec<u8>> {
    let mut output = Vec::new();
    loop {
        let mut byte = [0];
        reader.read_exact(&mut byte)?;
        output.push(byte[0]);
        if output.len() > limit {
            return Err(too_large());
        }
        if byte[0] == b'\n' {
            if !output.ends_with(b"\r\n") {
                return Err(bad());
            }
            return Ok(output);
        }
    }
}

fn head(reader: &mut impl Read) -> io::Result<Vec<u8>> {
    let mut output = line(reader, HEAD)?;
    loop {
        let line = line(reader, HEAD - output.len())?;
        let done = line == b"\r\n";
        if !done
            && (line[0].is_ascii_whitespace()
                || line.contains(&b'\t')
                || line[..line.len() - 2]
                    .splitn(2, |&byte| byte == b':')
                    .nth(1)
                    .is_some_and(|value| value != b" " && value.ends_with(b" ")))
        {
            return Err(bad());
        }
        output.extend(line);
        if done {
            return Ok(output);
        }
    }
}

#[derive(Clone, Copy)]
enum Frame {
    Length(usize),
    Chunked,
    Eof,
}

fn framing(headers: &[httparse::Header<'_>], request: bool, limit: usize) -> io::Result<Frame> {
    let mut length = None;
    let mut chunked = false;
    for header in headers {
        match header.name.to_ascii_lowercase().as_str() {
            "content-length" => {
                if length.is_some()
                    || header.value.is_empty()
                    || !header.value.iter().all(u8::is_ascii_digit)
                {
                    return Err(bad());
                }
                length = Some(
                    std::str::from_utf8(header.value)
                        .map_err(|_| bad())?
                        .parse::<usize>()
                        .map_err(|_| bad())?,
                );
            }
            "transfer-encoding" => {
                if chunked || !header.value.eq_ignore_ascii_case(b"chunked") {
                    return Err(bad());
                }
                chunked = true;
            }
            _ => {}
        }
    }
    if chunked && length.is_some() {
        return Err(bad());
    }
    match (length, chunked) {
        (Some(length), false) if length <= limit => Ok(Frame::Length(length)),
        (Some(_), false) => Err(too_large()),
        (None, true) => Ok(Frame::Chunked),
        (None, false) if !request => Ok(Frame::Eof),
        _ => Err(bad()),
    }
}

fn copy_bytes(
    reader: &mut impl Read,
    writer: &mut impl Write,
    mut remaining: usize,
) -> io::Result<()> {
    let mut bytes = [0; 8192];
    while remaining > 0 {
        let count = reader.read(&mut bytes[..remaining.min(8192)])?;
        if count == 0 {
            return Err(bad());
        }
        writer.write_all(&bytes[..count])?;
        remaining -= count;
    }
    Ok(())
}

fn chunk_line(reader: &mut impl Read, limit: usize) -> io::Result<Vec<u8>> {
    line(reader, limit).map_err(|error| {
        if error.kind() == io::ErrorKind::FileTooLarge {
            bad()
        } else {
            error
        }
    })
}

fn body(
    reader: &mut impl Read,
    writer: &mut impl Write,
    frame: Frame,
    limit: usize,
) -> io::Result<()> {
    let mut total = 0usize;
    match frame {
        Frame::Length(length) => {
            if length > limit {
                return Err(too_large());
            }
            copy_bytes(reader, writer, length)
        }
        Frame::Chunked => loop {
            let chunk_header = chunk_line(reader, 32)?;
            let size = &chunk_header[..chunk_header.len() - 2];
            if size.is_empty() || !size.iter().all(u8::is_ascii_hexdigit) {
                return Err(bad());
            }
            let length = usize::from_str_radix(std::str::from_utf8(size).map_err(|_| bad())?, 16)
                .map_err(|_| bad())?;
            if length == 0 {
                if chunk_line(reader, 2)? != b"\r\n" {
                    return Err(bad());
                }
                return Ok(());
            }
            total = total
                .checked_add(length)
                .filter(|count| *count <= limit)
                .ok_or_else(too_large)?;
            copy_bytes(reader, writer, length)?;
            if chunk_line(reader, 2)? != b"\r\n" {
                return Err(bad());
            }
        },
        Frame::Eof => {
            let mut bytes = [0; 8192];
            loop {
                let count = reader.read(&mut bytes)?;
                if count == 0 {
                    return Ok(());
                }
                total = total
                    .checked_add(count)
                    .filter(|count| *count <= limit)
                    .ok_or_else(too_large)?;
                writer.write_all(&bytes[..count])?;
            }
        }
    }
}

struct Chunks<'a, W>(&'a mut W);

impl<W: Write> Write for Chunks<'_, W> {
    fn write(&mut self, bytes: &[u8]) -> io::Result<usize> {
        if !bytes.is_empty() {
            write!(self.0, "{:x}\r\n", bytes.len())?;
            self.0.write_all(bytes)?;
            self.0.write_all(b"\r\n")?;
        }
        Ok(bytes.len())
    }

    fn flush(&mut self) -> io::Result<()> {
        self.0.flush()
    }
}

fn hop(name: &str, headers: &[httparse::Header<'_>]) -> bool {
    const DROPPED: &[&str] = &[
        "host",
        "connection",
        "keep-alive",
        "proxy-connection",
        "proxy-authenticate",
        "proxy-authorization",
        "te",
        "trailer",
        "transfer-encoding",
        "upgrade",
        "content-length",
        "authorization",
        "x-api-key",
        "set-cookie",
    ];
    DROPPED
        .iter()
        .any(|candidate| name.eq_ignore_ascii_case(candidate))
        || headers
            .iter()
            .filter(|header| header.name.eq_ignore_ascii_case("connection"))
            .any(|header| {
                header
                    .value
                    .split(|byte| *byte == b',')
                    .any(|value| value.trim_ascii().eq_ignore_ascii_case(name.as_bytes()))
            })
}

fn headers(
    writer: &mut impl Write,
    headers: &[httparse::Header<'_>],
    token: &[u8],
) -> io::Result<()> {
    for header in headers {
        let leaks_token = header
            .name
            .as_bytes()
            .windows(token.len())
            .chain(header.value.windows(token.len()))
            .any(|value| value == token);
        if !hop(header.name, headers) && !leaks_token {
            writer.write_all(header.name.as_bytes())?;
            writer.write_all(b": ")?;
            writer.write_all(header.value)?;
            writer.write_all(b"\r\n")?;
        }
    }
    Ok(())
}

struct Config {
    upstream: SocketAddr,
    token: String,
    auth: String,
    upstream_idle: Duration,
}

#[derive(Debug)]
#[repr(u16)]
enum Failure {
    BadRequest = 400,
    NotFound = 404,
    MethodNotAllowed = 405,
    RequestTimeout = 408,
    PayloadTooLarge = 413,
    HeadersTooLarge = 431,
    BadGateway = 502,
    GatewayTimeout = 504,
}

fn timeout(error: &io::Error) -> bool {
    matches!(
        error.kind(),
        io::ErrorKind::TimedOut | io::ErrorKind::WouldBlock
    )
}

fn request_failure(error: io::Error, oversize: Failure) -> Failure {
    if timeout(&error) {
        Failure::RequestTimeout
    } else if error.kind() == io::ErrorKind::FileTooLarge {
        oversize
    } else {
        Failure::BadRequest
    }
}

fn upstream_failure(error: io::Error) -> Failure {
    if timeout(&error) {
        Failure::GatewayTimeout
    } else {
        Failure::BadGateway
    }
}

fn forward(
    client: &mut BufReader<Wire<UnixStream>>,
    config: &Config,
    path: &str,
    request_headers: &[httparse::Header<'_>],
    payload: Vec<u8>,
    started: &mut bool,
) -> io::Result<()> {
    let end = client.get_ref().end;
    let remaining = end
        .checked_duration_since(Instant::now())
        .ok_or_else(expired)?;
    let socket = TcpStream::connect_timeout(&config.upstream, remaining.min(REQUEST_IDLE))?;
    let mut upstream = BufReader::new(Wire {
        socket,
        end,
        read_idle: config.upstream_idle,
        write_idle: config.upstream_idle,
    });
    let writer = upstream.get_mut();
    write!(
        writer,
        "POST {path} HTTP/1.1\r\nHost: {}\r\n",
        config.upstream
    )?;
    headers(writer, request_headers, config.token.as_bytes())?;
    write!(
        writer,
        "{}: {}{}\r\nContent-Length: {}\r\nConnection: close\r\n\r\n",
        config.auth,
        if config.auth == "authorization" {
            "Bearer "
        } else {
            ""
        },
        config.token,
        payload.len()
    )?;
    let upload = upstream.get_ref().socket.try_clone()?;
    thread::scope(|scope| {
        let sent = scope.spawn(move || {
            Wire {
                socket: upload,
                end,
                read_idle: config.upstream_idle,
                write_idle: config.upstream_idle,
            }
            .write_all(&payload)
        });
        let result = (|| {
            let raw = head(&mut upstream)?;
            let mut slots = [httparse::EMPTY_HEADER; HEADERS];
            let mut response = httparse::Response::new(&mut slots);
            if !response.parse(&raw).map_err(|_| bad())?.is_complete()
                || response.version != Some(1)
            {
                return Err(bad());
            }
            let status = response
                .code
                .filter(|status| (200..=599).contains(status))
                .ok_or_else(bad)?;
            let frame = framing(response.headers, false, RESPONSE)?;
            let writer = client.get_mut();
            *started = true;
            write!(writer, "HTTP/1.1 {status} Upstream\r\n")?;
            headers(writer, response.headers, config.token.as_bytes())?;
            let has_body = !matches!(status, 204 | 304);
            match frame {
                Frame::Length(length) if status != 204 => {
                    write!(writer, "Content-Length: {length}\r\n")?
                }
                _ if has_body => writer.write_all(b"Transfer-Encoding: chunked\r\n")?,
                _ => {}
            }
            writer.write_all(b"Connection: close\r\n\r\n")?;
            if !has_body {
                return Ok(());
            }
            match frame {
                Frame::Length(_) => body(&mut upstream, writer, frame, RESPONSE),
                Frame::Chunked | Frame::Eof => {
                    body(&mut upstream, &mut Chunks(writer), frame, RESPONSE)?;
                    writer.write_all(b"0\r\n\r\n")
                }
            }
        })();
        if !sent.is_finished() {
            let _ = upstream.get_ref().socket.shutdown(Shutdown::Write);
        }
        let sent = sent
            .join()
            .map_err(|_| io::Error::other("upload thread panicked"))?;
        result.map_err(|error| sent.err().unwrap_or(error))
    })
}

fn exchange(
    client: &mut BufReader<Wire<UnixStream>>,
    config: &Config,
    started: &mut bool,
) -> Result<(), Failure> {
    let raw = head(client).map_err(|error| request_failure(error, Failure::HeadersTooLarge))?;
    let mut slots = [httparse::EMPTY_HEADER; HEADERS];
    let mut request = httparse::Request::new(&mut slots);
    let complete = request
        .parse(&raw)
        .map_err(|error| match error {
            httparse::Error::TooManyHeaders => Failure::HeadersTooLarge,
            _ => Failure::BadRequest,
        })?
        .is_complete();
    if !complete {
        return Err(Failure::BadRequest);
    }
    if request.method != Some("POST") {
        return Err(Failure::MethodNotAllowed);
    }
    let path = request.path.ok_or(Failure::BadRequest)?;
    if request.version != Some(1)
        || !raw.starts_with(format!("POST {path} HTTP/1.1\r\n").as_bytes())
    {
        return Err(Failure::BadRequest);
    }
    if !matches!(
        path,
        "/v1/messages" | "/v1/messages?beta=true" | "/v1/responses" | "/v1/chat/completions"
    ) {
        return Err(Failure::NotFound);
    }
    if request.headers.iter().any(|header| {
        header.name.eq_ignore_ascii_case("upgrade")
            || header.name.eq_ignore_ascii_case("expect")
            || header
                .name
                .get(..14)
                .is_some_and(|prefix| prefix.eq_ignore_ascii_case("sec-websocket-"))
    }) {
        return Err(Failure::BadRequest);
    }
    let frame = framing(request.headers, true, BODY)
        .map_err(|error| request_failure(error, Failure::PayloadTooLarge))?;
    let mut payload = Vec::new();
    body(client, &mut payload, frame, BODY)
        .map_err(|error| request_failure(error, Failure::PayloadTooLarge))?;
    forward(client, config, path, request.headers, payload, started).map_err(upstream_failure)
}

fn handle(socket: UnixStream, config: &Config) {
    handle_until(socket, config, Instant::now() + TOTAL);
}

fn handle_until(socket: UnixStream, config: &Config, end: Instant) {
    let mut client = BufReader::new(Wire {
        socket,
        end,
        read_idle: REQUEST_IDLE,
        write_idle: config.upstream_idle,
    });
    let mut started = false;
    if let Err(failure) = exchange(&mut client, config, &mut started) {
        if !started {
            let writer = client.get_mut();
            writer.end = Instant::now() + Duration::from_secs(1);
            let allow = if matches!(failure, Failure::MethodNotAllowed) {
                "Allow: POST\r\n"
            } else {
                ""
            };
            let _ = write!(
                writer,
                "HTTP/1.1 {} Refused\r\n{allow}Content-Length: 0\r\nConnection: close\r\n\r\n",
                failure as u16
            );
        }
    }
}

struct Slot(Arc<AtomicUsize>);
impl Drop for Slot {
    fn drop(&mut self) {
        self.0.fetch_sub(1, Ordering::AcqRel);
    }
}

fn config(args: &[std::ffi::OsString]) -> io::Result<Config> {
    if !(2..=3).contains(&args.len()) {
        return Err(io::Error::other(
            "usage: box-guard broker SOCKET LOOPBACK_IP:PORT [authorization|x-api-key]",
        ));
    }
    let upstream: SocketAddr = args[1]
        .to_str()
        .ok_or_else(bad)?
        .parse()
        .map_err(|_| bad())?;
    if !upstream.ip().is_loopback() || upstream.port() == 0 {
        return Err(io::Error::other(
            "upstream must be a loopback IP with a port",
        ));
    }
    let token = env::var("UPSTREAM_TOKEN")
        .map_err(|_| io::Error::other("set UPSTREAM_TOKEN before starting the broker"))?;
    if token.is_empty() || !token.bytes().all(|byte| (33..=126).contains(&byte)) {
        return Err(io::Error::other(
            "UPSTREAM_TOKEN must contain nonempty printable ASCII without spaces",
        ));
    }
    let auth = match args.get(2) {
        Some(value) => value.to_str().ok_or_else(bad)?,
        None => "authorization",
    };
    if !matches!(auth, "authorization" | "x-api-key") {
        return Err(io::Error::other(
            "auth header must be authorization or x-api-key",
        ));
    }
    Ok(Config {
        upstream,
        token,
        auth: auth.to_owned(),
        upstream_idle: UPSTREAM_IDLE,
    })
}

pub fn run(args: &[std::ffi::OsString]) -> io::Result<i32> {
    let config = Arc::new(config(args)?);
    let path = Path::new(&args[0]);
    let parent = path
        .parent()
        .filter(|parent| !parent.as_os_str().is_empty())
        .ok_or_else(bad)?;
    let metadata = fs::symlink_metadata(parent)?;
    if !metadata.is_dir()
        || metadata.uid() != crate::tty::uid()
        || metadata.mode() & 0o7777 != 0o700
    {
        return Err(io::Error::other(
            "socket parent must be owned by this user with mode 0700",
        ));
    }
    let listener = UnixListener::bind(path)?;
    fs::set_permissions(path, fs::Permissions::from_mode(0o600))?;
    let active = Arc::new(AtomicUsize::new(0));
    for incoming in listener.incoming() {
        let mut socket = match incoming {
            Ok(socket) => socket,
            Err(error)
                if matches!(
                    error.kind(),
                    io::ErrorKind::Interrupted | io::ErrorKind::ConnectionAborted
                ) =>
            {
                continue;
            }
            Err(error)
                if matches!(
                    error.raw_os_error(),
                    Some(libc::EMFILE | libc::ENFILE | libc::ENOBUFS | libc::ENOMEM)
                ) =>
            {
                thread::sleep(ACCEPT_RETRY);
                continue;
            }
            Err(error) => return Err(error),
        };
        if active
            .fetch_update(Ordering::AcqRel, Ordering::Acquire, |count| {
                (count < CONNECTIONS).then_some(count + 1)
            })
            .is_err()
        {
            if socket.set_write_timeout(Some(config.upstream_idle)).is_ok() {
                let _ = socket.write_all(
                    b"HTTP/1.1 503 Busy\r\nContent-Length: 0\r\nConnection: close\r\n\r\n",
                );
            }
            continue;
        }
        let slot = Slot(active.clone());
        let config = config.clone();
        let _ = thread::Builder::new().spawn(move || {
            let _slot = slot;
            handle(socket, &config);
        });
    }
    Ok(0)
}

#[cfg(test)]
#[path = "../tests/unit/broker.rs"]
mod tests;
