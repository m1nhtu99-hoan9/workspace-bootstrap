mod broker;
mod tty;
use std::{env, process::ExitCode};
fn main() -> ExitCode {
    let args: Vec<_> = env::args_os().skip(1).collect();
    let result = match args.first().and_then(|s| s.to_str()) {
        Some("broker") => broker::run(&args[1..]),
        Some("tty") => tty::run(&args[1..]),
        Some("reset") if args.len() == 1 => tty::reset(),
        _ => Err(std::io::Error::other(
            "usage: box-guard broker SOCKET LOOPBACK_IP:PORT [authorization|x-api-key] | tty -- COMMAND ARGS | reset",
        )),
    };
    match result {
        Ok(n) => ExitCode::from(n as u8),
        Err(e) => {
            eprintln!("box-guard: {e}");
            ExitCode::from(2)
        }
    }
}
