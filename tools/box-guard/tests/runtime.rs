use std::process::Command;
#[test]
fn broker_socket_and_gateway_contract() {
    let status = Command::new("python3")
        .args(["tests/runtime.py", env!("CARGO_BIN_EXE_box-guard")])
        .status()
        .unwrap();
    assert!(status.success());
}
#[test]
fn real_pseudo_terminal_lifecycle() {
    let status = Command::new("python3")
        .args(["tests/pty.py", "lifecycle", env!("CARGO_BIN_EXE_box-guard")])
        .status()
        .unwrap();
    assert!(status.success());
}

#[test]
fn large_paste_survives_a_slow_child() {
    let status = Command::new("python3")
        .args([
            "tests/backpressure.py",
            "paste",
            env!("CARGO_BIN_EXE_box-guard"),
        ])
        .status()
        .unwrap();
    assert!(status.success());
}

#[test]
fn paused_terminal_preserves_child_output() {
    let status = Command::new("python3")
        .args([
            "tests/backpressure.py",
            "output",
            env!("CARGO_BIN_EXE_box-guard"),
        ])
        .status()
        .unwrap();
    assert!(status.success());
}

#[test]
fn signals_interrupt_both_backpressure_directions() {
    let status = Command::new("python3")
        .args([
            "tests/backpressure.py",
            "signals",
            env!("CARGO_BIN_EXE_box-guard"),
        ])
        .status()
        .unwrap();
    assert!(status.success());
}

#[test]
fn terminal_child_gets_no_upstream_token_or_extra_terminal_descriptor() {
    let status = Command::new("python3")
        .args(["tests/pty.py", "env", env!("CARGO_BIN_EXE_box-guard")])
        .status()
        .unwrap();
    assert!(status.success());
}
