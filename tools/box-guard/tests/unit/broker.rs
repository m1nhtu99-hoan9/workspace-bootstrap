use super::*;
use std::{
    net::{Shutdown, TcpListener},
    sync::mpsc,
};
const TOKEN: &str = "unit-real-credential";
fn request(path: &str, framing: &str, payload: &[u8]) -> Vec<u8> {
    let mut r = format!("POST {path} HTTP/1.1\r\nHost: ignored\r\nAuthorization: fake-one\r\nx-API-key: fake-two\r\nConnection: keep-alive, x-hidden\r\nx-hidden: remove\r\nSet-Cookie: request=discard\r\nX-Empty: \r\nContent-Type: application/json\r\n{framing}\r\n").into_bytes();
    r.extend(payload);
    r
}
fn local(listener: &TcpListener, auth: &str) -> Config {
    Config {
        upstream: listener.local_addr().unwrap(),
        token: TOKEN.into(),
        auth: auth.into(),
        upstream_idle: UPSTREAM_IDLE,
    }
}
fn client(cfg: Config, raw: &[u8]) -> (UnixStream, thread::JoinHandle<()>) {
    let (mut client, server) = UnixStream::pair().unwrap();
    client
        .set_read_timeout(Some(Duration::from_secs(2)))
        .unwrap();
    let worker = thread::spawn(move || handle(server, &cfg));
    // A broker that refuses may close before the client is done sending; its answer stays readable.
    if let Err(error) = client
        .write_all(raw)
        .and_then(|()| client.shutdown(Shutdown::Write))
    {
        assert!(
            matches!(
                error.kind(),
                io::ErrorKind::BrokenPipe | io::ErrorKind::NotConnected
            ),
            "{error}"
        );
    }
    (client, worker)
}
#[test]
fn allowed_formats_stream_and_replace_keys() {
    for path in [
        "/v1/messages",
        "/v1/messages?beta=true",
        "/v1/responses",
        "/v1/chat/completions",
    ] {
        for auth in ["authorization", "x-api-key"] {
            for chunked in [false, true] {
                let listener = TcpListener::bind("127.0.0.1:0").unwrap();
                let cfg = local(&listener, auth);
                let (release, wait) = mpsc::channel();
                let (seen, received) = mpsc::channel();
                let upstream = thread::spawn(move || {
                    let (s, _) = listener.accept().unwrap();
                    s.set_read_timeout(Some(Duration::from_secs(2))).unwrap();
                    let mut s = BufReader::new(s);
                    let raw = head(&mut s).unwrap();
                    let mut slots = [httparse::EMPTY_HEADER; HEADERS];
                    let mut req = httparse::Request::new(&mut slots);
                    req.parse(&raw).unwrap();
                    let mut payload = Vec::new();
                    let f = framing(req.headers, true, BODY).unwrap();
                    body(&mut s, &mut payload, f, BODY).unwrap();
                    assert_eq!(payload, b"{}");
                    seen.send(String::from_utf8(raw).unwrap()).unwrap();
                    write!(s.get_mut(), "HTTP/1.1 201 {TOKEN}\r\nContent-Type: text/event-stream\r\nTransfer-Encoding: chunked\r\nConnection: x-hidden\r\nx-hidden: private\r\nx-echo: {TOKEN}\r\n{TOKEN}: private\r\nsEt-CoOkIe: response=discard\r\nX-Empty: \r\n\r\n21\r\ndata: first\n\n").unwrap();
                    wait.recv_timeout(Duration::from_secs(2)).unwrap();
                    s.get_mut()
                        .write_all(b"data: last event!\n\n!\r\n0\r\n\r\n")
                        .unwrap();
                });
                let raw = request(
                    path,
                    if chunked {
                        "Transfer-Encoding: chunked\r\n"
                    } else {
                        "Content-Length: 2\r\n"
                    },
                    if chunked {
                        b"2\r\n{}\r\n0\r\n\r\n"
                    } else {
                        b"{}"
                    },
                );
                let (mut c, worker) = client(cfg, &raw);
                let mut initial = Vec::new();
                while !initial.ends_with(b"data: first\n\n") {
                    let mut b = [0];
                    c.read_exact(&mut b).unwrap();
                    initial.push(b[0]);
                }
                release.send(()).unwrap();
                c.read_to_end(&mut initial).unwrap();
                worker.join().unwrap();
                upstream.join().unwrap();
                let sent = received.recv().unwrap();
                assert!(!sent.contains("fake-"));
                assert!(!sent.contains("x-hidden:"));
                assert!(!sent.to_ascii_lowercase().contains("set-cookie:"));
                assert!(sent.contains("X-Empty: \r\n"));
                assert!(!sent.to_ascii_lowercase().contains("transfer-encoding"));
                assert_eq!(sent.matches(TOKEN).count(), 1);
                assert!(sent.contains(&format!(
                    "{auth}: {}{TOKEN}",
                    if auth == "authorization" {
                        "Bearer "
                    } else {
                        ""
                    }
                )));
                let mut wire = initial.as_slice();
                let response = String::from_utf8(head(&mut wire).unwrap()).unwrap();
                assert!(response.starts_with("HTTP/1.1 201 Upstream\r\n"));
                assert!(!response.contains(TOKEN));
                assert!(!response.contains("x-hidden"));
                assert!(!response.to_ascii_lowercase().contains("set-cookie:"));
                assert!(response.contains("X-Empty: \r\n"));
                assert!(response.contains("Transfer-Encoding: chunked\r\n"));
                let mut decoded = Vec::new();
                body(&mut wire, &mut decoded, Frame::Chunked, RESPONSE).unwrap();
                assert_eq!(decoded, b"data: first\n\ndata: last event!\n\n!");
                assert!(wire.is_empty());
            }
        }
    }
}
#[test]
fn refused_requests_never_connect_upstream() {
    let mut cases: Vec<(u16, Vec<u8>)> = [
        (
            405,
            "GET /v1/messages HTTP/1.1\r\nContent-Length: 0\r\n\r\n",
        ),
        (
            405,
            "CONNECT /v1/messages HTTP/1.1\r\nContent-Length: 0\r\n\r\n",
        ),
        (
            404,
            "POST http://localhost/v1/messages HTTP/1.1\r\nContent-Length: 0\r\n\r\n",
        ),
        (
            404,
            "POST /v1/pi/stream HTTP/1.1\r\nContent-Length: 0\r\n\r\n",
        ),
        (
            404,
            "POST /v1/messages?x=1 HTTP/1.1\r\nContent-Length: 0\r\n\r\n",
        ),
        (
            404,
            "POST /v1/responses?beta=true HTTP/1.1\r\nContent-Length: 0\r\n\r\n",
        ),
        (
            404,
            "POST /v1/messages?beta=true&x=1 HTTP/1.1\r\nContent-Length: 0\r\n\r\n",
        ),
        (
            400,
            "POST /v1/messages HTTP/1.0\r\nContent-Length: 0\r\n\r\n",
        ),
        (
            400,
            " POST /v1/messages HTTP/1.1\r\nContent-Length: 0\r\n\r\n",
        ),
        (
            400,
            "POST  /v1/messages HTTP/1.1\r\nContent-Length: 0\r\n\r\n",
        ),
        (
            400,
            "POST\t/v1/messages HTTP/1.1\r\nContent-Length: 0\r\n\r\n",
        ),
        (400, "POST /v1/messages HTTP/1.1\nContent-Length: 0\n\n"),
    ]
    .iter()
    .map(|(status, raw)| (*status, raw.as_bytes().to_vec()))
    .collect();
    for h in [
        "Upgrade: websocket\r\nContent-Length: 0",
        "SEC-WebSocket-Key: fake\r\nContent-Length: 0",
        "Expect: 100-continue\r\nContent-Length: 0",
        "Content-Length: 0\r\nTransfer-Encoding: chunked",
        "Content-Length: 0\r\nContent-Length: 0",
        "Content-Length: -1",
        "Content-Length: +2",
        "Content-Length: 1,1",
        "Content-Length: 9999999999999999999999999999",
        "Content-Length : 0",
        "Content-Length:\t0",
        "Content-Length: 0 ",
        "X: value: \r\nContent-Length: 0",
        "Content-Length: 0\r\n folded: yes",
        "Transfer-Encoding: gzip",
        "Transfer-Encoding: chunked\r\nTransfer-Encoding: chunked",
        "Host: ignored",
    ] {
        cases.push((
            400,
            format!("POST /v1/messages HTTP/1.1\r\n{h}\r\n\r\n").into_bytes(),
        ));
    }
    cases.push((
        413,
        format!(
            "POST /v1/messages HTTP/1.1\r\nContent-Length: {}\r\n\r\n",
            BODY + 1
        )
        .into_bytes(),
    ));
    cases.push((
        413,
        request(
            "/v1/messages",
            "Transfer-Encoding: chunked\r\n",
            format!("{:x}\r\n", BODY + 1).as_bytes(),
        ),
    ));
    for malformed in [
        "+1\r\na\r\n0\r\n\r\n",
        "1;ext=x\r\na\r\n0\r\n\r\n",
        "1\na\r\n0\r\n\r\n",
        "1\r\naX\n0\r\n\r\n",
        "0\r\nX: trailer\r\n\r\n",
        "2\r\na",
    ] {
        cases.push((
            400,
            request(
                "/v1/messages",
                "Transfer-Encoding: chunked\r\n",
                malformed.as_bytes(),
            ),
        ));
    }
    cases.push((
        431,
        format!(
            "POST /v1/messages HTTP/1.1\r\nX: {}\r\nContent-Length: 0\r\n\r\n",
            "x".repeat(HEAD)
        )
        .into_bytes(),
    ));
    cases.push((
        431,
        format!(
            "POST /v1/messages HTTP/1.1\r\n{}Content-Length: 0\r\n\r\n",
            "X: x\r\n".repeat(HEADERS)
        )
        .into_bytes(),
    ));
    for (n, (status, raw)) in cases.iter().enumerate() {
        let listener = TcpListener::bind("127.0.0.1:0").unwrap();
        listener.set_nonblocking(true).unwrap();
        let (mut c, worker) = client(local(&listener, "authorization"), raw);
        let mut response = String::new();
        c.read_to_string(&mut response).unwrap();
        worker.join().unwrap();
        assert!(
            response.starts_with(&format!("HTTP/1.1 {status}")),
            "case {n}: {response:?}"
        );
        if *status == 405 {
            assert!(response.contains("\r\nAllow: POST\r\n"));
        }
        assert_eq!(
            listener.accept().unwrap_err().kind(),
            io::ErrorKind::WouldBlock,
            "case {n}"
        );
    }
}
#[test]
fn pipelined_bytes_are_never_another_upstream_request() {
    for inside in [false, true] {
        let second = b"POST /v1/messages HTTP/1.1\r\nContent-Length: 0\r\n\r\n";
        let listener = TcpListener::bind("127.0.0.1:0").unwrap();
        let cfg = local(&listener, "authorization");
        let upstream = thread::spawn(move || {
            let (s, _) = listener.accept().unwrap();
            let mut s = BufReader::new(s);
            let raw = head(&mut s).unwrap();
            let mut hs = [httparse::EMPTY_HEADER; HEADERS];
            let mut req = httparse::Request::new(&mut hs);
            req.parse(&raw).unwrap();
            let mut got = Vec::new();
            body(
                &mut s,
                &mut got,
                framing(req.headers, true, BODY).unwrap(),
                BODY,
            )
            .unwrap();
            s.get_mut()
                .write_all(b"HTTP/1.1 200 OK\r\nContent-Length: 2\r\n\r\nok")
                .unwrap();
            let mut extra = Vec::new();
            s.read_to_end(&mut extra).unwrap();
            assert!(extra.is_empty());
            assert_eq!(got, if inside { second.as_slice() } else { b"{}" });
            listener.set_nonblocking(true).unwrap();
            assert_eq!(
                listener.accept().unwrap_err().kind(),
                io::ErrorKind::WouldBlock
            );
        });
        let mut raw = request(
            "/v1/messages",
            &format!(
                "Content-Length: {}\r\n",
                if inside { second.len() } else { 2 }
            ),
            if inside { second } else { b"{}" },
        );
        if !inside {
            raw.extend(second);
        }
        let (mut c, worker) = client(cfg, &raw);
        let mut out = String::new();
        c.read_to_string(&mut out).unwrap();
        assert!(out.ends_with("ok"));
        worker.join().unwrap();
        upstream.join().unwrap();
    }
}
#[test]
fn response_framing_and_limits_fail_closed() {
    for hs in [
        format!("Content-Length: {}", RESPONSE + 1),
        "Content-Length: 1\r\nTransfer-Encoding: chunked".into(),
        "Content-Length: 1\r\nContent-Length: 1".into(),
        "Transfer-Encoding: gzip".into(),
        "Content-Length: -1".into(),
        " folded: yes".into(),
    ] {
        let listener = TcpListener::bind("127.0.0.1:0").unwrap();
        let cfg = local(&listener, "authorization");
        let server = thread::spawn(move || {
            let (s, _) = listener.accept().unwrap();
            let mut s = BufReader::new(s);
            head(&mut s).unwrap();
            let _ = write!(s.get_mut(), "HTTP/1.1 200 OK\r\n{hs}\r\n\r\na");
        });
        let (mut c, worker) = client(cfg, &request("/v1/messages", "Content-Length: 0\r\n", b""));
        let mut out = String::new();
        c.read_to_string(&mut out).unwrap();
        assert!(out.starts_with("HTTP/1.1 502"));
        worker.join().unwrap();
        server.join().unwrap();
    }
    for f in [Frame::Length(9), Frame::Chunked, Frame::Eof] {
        let mut input = &b"123456789"[..];
        let chunked = b"9\r\n123456789\r\n0\r\n\r\n";
        if matches!(f, Frame::Chunked) {
            input = chunked;
        }
        let mut out = Vec::new();
        assert!(body(&mut input, &mut out, f, 8).is_err());
        assert!(out.len() <= 8);
    }
}
#[test]
fn limits_match_the_request_and_response_budget() {
    assert_eq!(BODY, 16 * 1024 * 1024);
    assert_eq!(RESPONSE, 64 * 1024 * 1024);
    assert_eq!(TOTAL, Duration::from_secs(600));
}

#[test]
fn paused_client_can_read_the_whole_answer() {
    let listener = TcpListener::bind("127.0.0.1:0").unwrap();
    let config = local(&listener, "authorization");
    let upstream = thread::spawn(move || {
        let (connection, _) = listener.accept().unwrap();
        let mut connection = BufReader::new(connection);
        head(&mut connection).unwrap();
        let chunk = [b'a'; 8192];
        let writer = connection.get_mut();
        write!(
            writer,
            "HTTP/1.1 200 OK\r\nContent-Length: {}\r\n\r\n",
            128 * chunk.len()
        )
        .unwrap();
        for _ in 0..128 {
            if writer.write_all(&chunk).is_err() {
                break;
            }
        }
    });
    let raw = request("/v1/messages", "Content-Length: 0\r\n", b"");
    let (connection, worker) = client(config, &raw);
    let mut connection = BufReader::new(connection);
    assert!(head(&mut connection).unwrap().starts_with(b"HTTP/1.1 200"));
    thread::sleep(REQUEST_IDLE + Duration::from_millis(500));
    let mut answer = Vec::new();
    connection.read_to_end(&mut answer).unwrap();
    assert_eq!(answer.len(), 1024 * 1024);
    assert!(answer.iter().all(|&byte| byte == b'a'));
    worker.join().unwrap();
    upstream.join().unwrap();
}

#[test]
fn early_gateway_refusal_reaches_client_when_request_write_stalls() {
    let listener = TcpListener::bind("127.0.0.1:0").unwrap();
    let config = local(&listener, "authorization");
    let (release, wait) = mpsc::channel();
    let upstream = thread::spawn(move || {
        let (connection, _) = listener.accept().unwrap();
        let mut connection = BufReader::new(connection);
        head(&mut connection).unwrap();
        connection
            .get_mut()
            .write_all(b"HTTP/1.1 401 Unauthorized\r\nContent-Length: 6\r\n\r\ndenied")
            .unwrap();
        wait.recv_timeout(Duration::from_secs(3)).unwrap();
    });
    let mut raw = request("/v1/messages", "Content-Length: 16777216\r\n", b"");
    raw.resize(raw.len() + 16 * 1024 * 1024, b'x');
    let (mut connection, worker) = client(config, &raw);
    let mut response = String::new();
    connection.read_to_string(&mut response).unwrap();
    release.send(()).unwrap();
    worker.join().unwrap();
    upstream.join().unwrap();
    assert!(response.starts_with("HTTP/1.1 401"));
    assert!(response.ends_with("\r\n\r\ndenied"));
}

#[test]
fn stalled_upload_still_reports_upstream_timeout() {
    let listener = TcpListener::bind("127.0.0.1:0").unwrap();
    let mut config = local(&listener, "authorization");
    config.upstream_idle = Duration::from_millis(100);
    let (release, wait) = mpsc::channel();
    let upstream = thread::spawn(move || {
        let (connection, _) = listener.accept().unwrap();
        let mut connection = BufReader::new(connection);
        head(&mut connection).unwrap();
        wait.recv_timeout(Duration::from_secs(2)).unwrap();
    });
    let mut raw = request("/v1/messages", "Content-Length: 16777216\r\n", b"");
    raw.resize(raw.len() + BODY, b'x');
    let (mut connection, worker) = client(config, &raw);
    let mut response = String::new();
    connection.read_to_string(&mut response).unwrap();
    release.send(()).unwrap();
    worker.join().unwrap();
    upstream.join().unwrap();
    assert!(response.starts_with("HTTP/1.1 504"), "{response:?}");
}

#[test]
fn expired_deadline_still_sends_a_failure_response() {
    let listener = TcpListener::bind("127.0.0.1:0").unwrap();
    let config = local(&listener, "authorization");
    let upstream = thread::spawn(move || {
        let (mut socket, _) = listener.accept().unwrap();
        let mut data = [0; 4096];
        while socket.read(&mut data).unwrap_or(0) != 0 {}
    });
    let (mut client, server) = UnixStream::pair().unwrap();
    let worker = thread::spawn(move || {
        handle_until(server, &config, Instant::now() + Duration::from_millis(100));
    });
    client
        .write_all(&request("/v1/messages", "Content-Length: 0\r\n", b""))
        .unwrap();
    let mut response = String::new();
    client.read_to_string(&mut response).unwrap();
    worker.join().unwrap();
    upstream.join().unwrap();
    assert!(response.starts_with("HTTP/1.1 504"));
}

#[test]
fn absolute_deadline_stops_even_an_active_peer() {
    let (s, mut peer) = UnixStream::pair().unwrap();
    peer.write_all(b"x").unwrap();
    let mut wire = Wire {
        socket: s,
        read_idle: REQUEST_IDLE,
        write_idle: UPSTREAM_IDLE,
        end: Instant::now() - Duration::from_millis(1),
    };
    assert_eq!(
        wire.read(&mut [0]).unwrap_err().kind(),
        io::ErrorKind::TimedOut
    );
}

#[test]
fn unreachable_and_silent_gateways_are_retryable() {
    let listener = TcpListener::bind("127.0.0.1:0").unwrap();
    let config = local(&listener, "authorization");
    drop(listener);
    let raw = request("/v1/messages", "Content-Length: 0\r\n", b"");
    let (mut connection, worker) = client(config, &raw);
    let mut response = String::new();
    connection.read_to_string(&mut response).unwrap();
    worker.join().unwrap();
    assert!(response.starts_with("HTTP/1.1 502"));

    for started in [false, true] {
        let listener = TcpListener::bind("127.0.0.1:0").unwrap();
        let mut config = local(&listener, "authorization");
        config.upstream_idle = Duration::from_millis(50);
        let (release, wait) = mpsc::channel();
        let upstream = thread::spawn(move || {
            let (connection, _) = listener.accept().unwrap();
            let mut connection = BufReader::new(connection);
            head(&mut connection).unwrap();
            if started {
                connection
                    .get_mut()
                    .write_all(
                        b"HTTP/1.1 200 OK\r\nTransfer-Encoding: chunked\r\n\r\n4\r\npart\r\n",
                    )
                    .unwrap();
            }
            wait.recv_timeout(Duration::from_secs(2)).unwrap();
        });
        let (mut connection, worker) = client(config, &raw);
        let mut response = Vec::new();
        connection.read_to_end(&mut response).unwrap();
        release.send(()).unwrap();
        worker.join().unwrap();
        upstream.join().unwrap();
        if started {
            let mut wire = response.as_slice();
            let response = head(&mut wire).unwrap();
            assert!(response.starts_with(b"HTTP/1.1 200"));
            assert!(response.ends_with(b"Transfer-Encoding: chunked\r\nConnection: close\r\n\r\n"));
            let mut decoded = Vec::new();
            assert!(body(&mut wire, &mut decoded, Frame::Chunked, RESPONSE).is_err());
            assert_eq!(decoded, b"part");
        } else {
            assert!(response.starts_with(b"HTTP/1.1 504"));
        }
    }
}
