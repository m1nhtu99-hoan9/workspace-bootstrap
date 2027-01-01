use super::*;
fn split(input: &[u8], expected: &[u8]) {
    for cut in 0..=input.len() {
        let mut f = Filter::default();
        f.feed(&input[..cut]);
        f.feed(&input[cut..]);
        assert_eq!(
            f.screen.output.iter().copied().collect::<Vec<_>>(),
            expected,
            "cut {cut}, input {input:?}"
        );
    }
}
#[test]
fn printable_text_and_known_controls_are_normalized() {
    for (input, expected) in [
        ("Hello, 世界\r\n".as_bytes(), "Hello, 世界\r\n".as_bytes()),
        (
            &b"\x08\t\n\x0b\x0c\r\x07\x00\x7f"[..],
            &b"\x08\t\n\x0b\x0c\r\x07"[..],
        ),
        (b"\x1b[0003;0004H", b"\x1b[3;4H"),
        (b"\x1b[K", b"\x1b[0K"),
        (
            b"\x1b[38;2;10;20;30m\x1b[4:3m",
            b"\x1b[38;2;10;20;30m\x1b[4:3m",
        ),
        (
            b"\x1b[?1049h\x1b[?25l\x1b[6 q",
            b"\x1b[?1049h\x1b[?25l\x1b[6 q",
        ),
        (
            b"\x1b[?1000;1002;1003;1004;1006;1015;1016;2004;2026h",
            b"\x1b[?1000;1002;1003;1004;1006;1015;1016;2004;2026h",
        ),
        (b"\x1b[>1u\x1b[<2u\x1b[=3;1u", b"\x1b[>1u\x1b[<2u\x1b[=3;1u"),
        (
            b"\x1b7\x1b8\x1bD\x1bE\x1bM\x1b=\x1b>",
            b"\x1b7\x1b8\x1bD\x1bE\x1bM\x1b=\x1b>",
        ),
        (b"bad\xff\xfe\xc0\xaf\xed\xa0\x80good", b"badgood"),
    ] {
        split(input, expected);
    }
    for action in b"ABCDEFGHIJKLMPSTXZ@abdefmrsu" {
        let seq = [27, b'[', b'2', *action];
        split(&seq, &seq);
    }
}
#[test]
fn terminal_queries_and_unknown_commands_never_pass() {
    for seq in [
        "\x1b[c",
        "\x1b[0c",
        "\x1b[>c",
        "\x1b[>0c",
        "\x1b[5n",
        "\x1b[6n",
        "\x1b[?6n",
        "\x1b[>q",
        "\x1b[?1$p",
        "\x1b[?u",
        "\x1b[18t",
        "\x1b[5i",
        "\x1b[?9999h",
        "\x1b[?25;9999h",
        "\x1b[?47h",
        "\x1b[?1047h",
        "\x1b[?1048h",
        "\x1b[?2048h",
        "\x1b[7 q",
        "\x1bZ",
        "\x1bc",
        "\x1b(B",
    ] {
        split(seq.as_bytes(), b"");
    }
}
#[test]
fn all_control_strings_are_dropped_with_each_ending() {
    for introducer in [b']', b'P', b'_', b'^', b'X'] {
        for payload in [
            &b"52;c;Y2xpcGJvYXJk"[..],
            b"8;;https://example.invalid",
            b"0;title",
            b"2;title",
            b"arbitrary",
        ] {
            for ending in [&b"\x07"[..], b"\x1b\\", b"\x18", b"\x1a", b""] {
                if ending == b"\x07" && introducer != b']' {
                    continue;
                }
                let expected = if ending.is_empty() {
                    &b""[..]
                } else {
                    b"visible"
                };
                let mut seq = vec![27, introducer];
                seq.extend(payload);
                seq.extend(ending);
                seq.extend(expected);
                split(&seq, expected);
                let mut c1 = vec![introducer + 64];
                c1.extend(payload);
                c1.extend(if ending == b"\x1b\\" {
                    &b"\x9c"[..]
                } else {
                    ending
                });
                c1.extend(expected);
                split(&c1, expected);
                let mut encoded = vec![0xc2, introducer + 64];
                encoded.extend(payload);
                encoded.extend(ending);
                encoded.extend(expected);
                split(&encoded, expected);
            }
        }
    }
}
#[test]
fn c1_csi_and_encoded_controls_never_pass() {
    for seq in [
        &b"\x9b31m"[..],
        b"\xc2\x9b31m",
        b"\x9b?25h",
        b"\x9b6n",
        b"\x9b>1u",
        b"\x84",
        b"\x85",
        b"\xc2\x85",
        b"\x9c",
    ] {
        split(seq, b"");
    }
}
#[test]
fn unfinished_and_endless_sequences_use_bounded_storage() {
    for seq in [
        &b"\x1b"[..],
        b"\x1b[",
        b"\x1b[1;",
        b"\x1b[>1",
        b"\xc3",
        b"\x9b1",
        b"\x1b]52;c;",
        b"\x1bP1;",
    ] {
        split(seq, b"");
    }
    for start in [&b"\x1b["[..], b"\x1b]52;", b"\x1bP", b"\x9d52;"] {
        let mut f = Filter::default();
        f.feed(start);
        for _ in 0..1024 {
            f.feed(&[b'1'; 8192]);
            assert!(f.screen.output.is_empty());
        }
    }
    let mut f = Filter::default();
    for _ in 0..1024 {
        f.feed(&[b'x'; 8192]);
        assert_eq!(
            f.screen.output.iter().copied().collect::<Vec<_>>(),
            [b'x'; 8192]
        );
        f.screen.output.clear();
        assert!(f.screen.output.capacity() <= 16384);
    }
    split(b"\x1b]52;c;payload\x18visible", b"visible");
    split(b"\x1b[999999999999999999999999m", b"\x1b[65535m");
}
#[derive(Default)]
struct Display {
    active: usize,
    cursor: [(u16, u16); 2],
    saved: [((u16, u16), u16); 2],
    color: [u16; 2],
    keys: [[u16; 8]; 2],
    key_index: [usize; 2],
    margins: (u16, u16),
    keypad: bool,
    modes: std::collections::BTreeSet<u16>,
    cursor_style: u16,
}

impl Perform for Display {
    fn esc_dispatch(&mut self, _: &[u8], _: bool, byte: u8) {
        let active = self.active;
        match byte {
            b'7' => self.saved[active] = (self.cursor[active], self.color[active]),
            b'8' => (self.cursor[active], self.color[active]) = self.saved[active],
            b'=' | b'>' => self.keypad = byte == b'=',
            _ => unreachable!(),
        }
    }

    fn csi_dispatch(&mut self, params: &Params, kind: &[u8], _: bool, action: char) {
        let active = self.active;
        let mut values = params.iter().flatten().copied();
        let n = values.next().unwrap_or(0);
        match (kind, action) {
            (b"?", 'h' | 'l') => {
                for mode in std::iter::once(n).chain(values) {
                    match (mode, action) {
                        (1049, 'h') => {
                            self.esc_dispatch(b"", false, b'7');
                            self.active = 1;
                            self.cursor[1] = self.cursor[0];
                            self.color[1] = self.color[0];
                        }
                        (1049, 'l') => {
                            self.active = 0;
                            self.esc_dispatch(b"", false, b'8');
                        }
                        (_, 'h') => {
                            self.modes.insert(mode);
                        }
                        _ => {
                            self.modes.remove(&mode);
                        }
                    }
                }
            }
            (b"", 'H') => self.cursor[active] = (n, values.next().unwrap()),
            (b"", 'r') => {
                self.margins = (n.max(1), values.next().unwrap_or(24));
                self.cursor[active] = (1, 1);
            }
            (b"", 'm') => self.color[active] = n,
            (b" ", 'q') => self.cursor_style = n,
            (b"=", 'u') => self.keys[active][self.key_index[active]] = n,
            (b">", 'u') => {
                self.key_index[active] = (self.key_index[active] + 1) % 8;
                self.keys[active][self.key_index[active]] = n;
            }
            (b"<", 'u') => {
                for _ in 0..n.max(1).min(8) {
                    self.keys[active][self.key_index[active]] = 0;
                    self.key_index[active] = (self.key_index[active] + 7) % 8;
                }
            }
            _ => unreachable!(),
        }
    }
}

#[test]
fn reset_restores_the_main_cursor_and_clears_both_screens_keyboard_modes() {
    for alternate in [b"".as_slice(), b"\x1b[?1049h", b"\x1b[?1049h\x1b[?1049l"] {
        let mut parser = Parser::new();
        let mut display = Display::default();
        // Seed the inactive screen too: a prior program may have left it dirty.
        for enter in [b"\x1b[?1049h".as_slice(), b"\x1b[?1049l"] {
            parser.advance(&mut display, enter);
            for _ in 0..8 {
                parser.advance(&mut display, b"\x1b[>31u");
            }
        }
        parser.advance(&mut display, b"\x1b[2;3H\x1b7\x1b[9;11H\x1b[31m");
        parser.advance(&mut display, alternate);
        parser.advance(
            &mut display,
            b"\x1b[3;6r\x1b[9;11H\x1b[32m\x1b=\x1b[6 q\x1b[?1;12;1000;1002;1003;1004;1006;1015;1016;2004;2026h",
        );
        if display.active == 1 {
            parser.advance(&mut display, b"\x1b[4;5H");
        }
        parser.advance(&mut display, RESET);
        assert_eq!(display.active, 0);
        assert_eq!(display.cursor[0], (9, 11));
        assert_eq!(display.keys, [[0; 8]; 2]);
        assert_eq!(display.margins, (1, 24));
        assert!(!display.keypad);
        assert_eq!(display.color, [0; 2]);
        assert_eq!(display.cursor_style, 0);
        assert_eq!(display.modes, [7, 25].into());
    }
}

#[test]
#[ignore = "called in an isolated pseudo-terminal by panic_restores_terminal"]
fn panic_child() {
    let mut guard = Terminal::enter().unwrap();
    guard.reset_display = true;
    eprintln!("about-to-panic");
    panic!("deliberate terminal unwind");
}
#[test]
fn panic_restores_terminal() {
    let status = Command::new("python3")
        .args(["tests/pty.py", "panic"])
        .arg(std::env::current_exe().unwrap())
        .status()
        .unwrap();
    assert!(status.success());
}

#[test]
fn bell_is_allowed_only_outside_control_strings() {
    split(b"\x07", b"\x07");
    split(b"\x1b]52;c;payload\x07\x07", b"\x07");
    split(b"\x9d52;c;payload\x07\x07", b"\x07");
    for introducer in [b'P', b'X', b'^', b'_'] {
        for prefix in [
            vec![27, introducer],
            vec![introducer + 64],
            vec![0xc2, introducer + 64],
        ] {
            let mut input = prefix;
            input.extend(b"hidden\x07still hidden\x1b\\visible");
            split(&input, b"visible");
        }
    }
}

#[test]
fn input_short_read_keeps_the_remainder_pollable() {
    let mut child = Command::new(std::env::current_exe().unwrap())
        .args(["--exact", "tty::tests::input_short_read_child", "--ignored"])
        .stdin(Stdio::piped())
        .stdout(Stdio::piped())
        .stderr(Stdio::piped())
        .spawn()
        .unwrap();
    let mut stdin = child.stdin.take().unwrap();
    stdin.write_all(&[b'x'; 8192]).unwrap();
    let output = child.wait_with_output().unwrap();
    assert!(output.status.success(), "{output:?}");
}

#[test]
#[ignore = "called with an open input pipe by input_short_read_keeps_the_remainder_pollable"]
fn input_short_read_child() {
    let mut pending = VecDeque::from(vec![0; PENDING_BYTES - 1]);
    let mut bytes = [0; READ_BYTES];
    assert!(read_stdin(&mut pending, &mut bytes).unwrap());
    let mut poll = libc::pollfd {
        fd: 0,
        events: libc::POLLIN,
        revents: 0,
    };
    // SAFETY: poll borrows one initialised descriptor.
    assert_eq!(unsafe { libc::poll(&mut poll, 1, 0) }, 1);
    assert_ne!(poll.revents & libc::POLLIN, 0);
}

#[test]
fn transient_input_race_keeps_later_typing() {
    struct WouldBlock;
    impl Read for WouldBlock {
        fn read(&mut self, _: &mut [u8]) -> io::Result<usize> {
            Err(io::ErrorKind::WouldBlock.into())
        }
    }
    let mut pending = VecDeque::new();
    let mut bytes = [0; READ_BYTES];
    assert!(read_pending(&mut WouldBlock, &mut pending, &mut bytes).unwrap());
    read_pending(&mut &b"typing-after-race"[..], &mut pending, &mut bytes).unwrap();
    let (source, mut destination) = std::os::unix::net::UnixStream::pair().unwrap();
    write_pending(source.as_raw_fd(), &mut pending).unwrap();
    let mut received = [0; 17];
    destination.read_exact(&mut received).unwrap();
    assert_eq!(&received, b"typing-after-race");
}
