use std::{env, process::ExitCode};

fn main() -> ExitCode {
    let mut args = env::args_os().skip(1);
    match args.next().as_deref().and_then(|arg| arg.to_str()) {
        Some(command @ ("broker" | "tty")) => eprintln!("{command}: not built yet"),
        _ => eprintln!("Usage: box-guard <broker|tty>"),
    }
    ExitCode::from(2)
}
