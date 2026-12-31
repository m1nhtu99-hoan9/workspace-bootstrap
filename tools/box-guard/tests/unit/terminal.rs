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
                let mut seq = vec![27, introducer];
                seq.extend(payload);
                seq.extend(ending);
                split(&seq, b"");
                let mut c1 = vec![introducer + 64];
                c1.extend(payload);
                c1.extend(if ending == b"\x1b\\" {
                    &b"\x9c"[..]
                } else {
                    ending
                });
                split(&c1, b"");
                let mut encoded = vec![0xc2, introducer + 64];
                encoded.extend(payload);
                encoded.extend(ending);
                split(&encoded, b"");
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
#[test]
#[ignore = "called in an isolated pseudo-terminal by panic_restores_terminal"]
fn panic_child() {
    let _guard = Terminal::enter().unwrap();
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
