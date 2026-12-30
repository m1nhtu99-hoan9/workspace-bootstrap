import WThomas.Core
import WThomas.Spec
import WThomas.DocCheck
import WThomas.Tokenizer
import WThomas.Baseline
import WThomas.Slop

open WThomas
open WThomas.Tokenizer
open WThomas.Baseline
open WThomas.Slop

private def formatResult (r : CheckResult) : String :=
  if r.detail.isEmpty then s!"{r.verdict.toString}  {r.name}"
  else s!"{r.verdict.toString}  {r.name}  {r.detail}"

private def usageText : String :=
  "Score a draft against Thomas's writing baseline and the w-thomas Craft Bar.\n\n" ++
  "Usage:\n" ++
  "  w-thomas-score --reader <reader> [--known-terms <path>] <file>\n" ++
  "  w-thomas-score --check-docs <skill-dir>\n" ++
  "  w-thomas-score --help | -h | --version\n\n" ++
  "Readers: A, B, C, D, E, agent-brief, thomas-in-chat, engineer-in-code, team-in-public, team-by-choice, thomas-journal\n" ++
  "Use '-' as <file> to read from stdin."

/-- Parse a `known-to-reader.txt` file: strip `#` comments and blank lines. -/
private def parseKnownTerms (content : String) : List String :=
  (content.splitOn "\n").filterMap fun ln =>
    let beforeHash := match ln.splitOn "#" with | h :: _ => h | [] => ""
    let trimmed := beforeHash.trimAscii.toString
    if trimmed.isEmpty then none else some trimmed

/-- Load known team acronyms: explicit `--known-terms`, else `<exe-dir>/../references/known-to-reader.txt`,
    else `$HOME/.agents/skills/w-thomas/references/known-to-reader.txt`, else built-in default. -/
private def loadKnownTerms (explicitPath : Option String) : IO (Except String (List String)) := do
  match explicitPath with
  | some p =>
    try
      let content ← IO.FS.readFile p
      return .ok (parseKnownTerms content)
    catch e =>
      return .error s!"error: cannot read known-terms file '{p}': {e}"
  | none =>
    let exePath ← IO.appPath
    let relPath? := exePath.parent.bind (·.parent) |>.map (· / "references" / "known-to-reader.txt")
    let candidates : List System.FilePath :=
      (match relPath? with | some p => [p] | none => []) ++
      (match ← IO.getEnv "HOME" with
       | some h => [System.FilePath.mk h / ".agents" / "skills" / "w-thomas" / "references" / "known-to-reader.txt"]
       | none => [])
    for c in candidates do
      if ← c.pathExists then
        try
          let content ← IO.FS.readFile c
          return .ok (parseKnownTerms content)
        catch _ => pure ()
    return .ok defaultKnownToTeam

private structure CliOpts where
  reader     : Option String := none
  filePath   : Option String := none
  knownTerms : Option String := none
  checkDocs  : Option String := none
  showHelp   : Bool := false
  showVer    : Bool := false

private def parseArgs (args : List String) : Except String CliOpts :=
  let rec go (rest : List String) (opts : CliOpts) : Except String CliOpts :=
    match rest with
    | [] => .ok opts
    | "--help" :: _ | "-h" :: _ => .ok { opts with showHelp := true }
    | "--version" :: _ => .ok { opts with showVer := true }
    | "--check-docs" :: dir :: tail =>
      go tail { opts with checkDocs := some dir }
    | "--reader" :: r :: tail =>
      go tail { opts with reader := some r }
    | "--known-terms" :: p :: tail =>
      go tail { opts with knownTerms := some p }
    | arg :: tail =>
      if arg.startsWith "--reader=" then
        go tail { opts with reader := some (arg.drop 9).toString }
      else if arg.startsWith "--known-terms=" then
        go tail { opts with knownTerms := some (arg.drop 14).toString }
      else if arg.startsWith "--check-docs=" then
        go tail { opts with checkDocs := some (arg.drop 13).toString }
      else if arg != "-" && arg.startsWith "-" then
        .error s!"error: unrecognized argument '{arg}'"
      else if opts.filePath.isNone then
        go tail { opts with filePath := some arg }
      else
        .error s!"error: unexpected positional argument '{arg}'"
  go args {}

def main (args : List String) : IO UInt32 := do
  match parseArgs args with
  | .error msg =>
    IO.eprintln msg
    return 2
  | .ok opts =>
    if opts.showHelp then
      IO.println usageText
      return 0
    if opts.showVer then
      IO.println "w-thomas-score 2.1.1rc1"
      return 0
    match opts.checkDocs with
    | some dir => return ← WThomas.DocCheck.checkDocs dir
    | none =>
      match opts.reader, opts.filePath with
      | some readerStr, some filePath =>
        match parseReader readerStr with
        | none =>
          IO.eprintln s!"error: invalid reader '{readerStr}'"
          return 2
        | some (reader, referents) =>
          let knownTerms ←
            match ← loadKnownTerms opts.knownTerms with
            | .ok kt => pure kt
            | .error msg =>
              IO.eprintln msg
              return 2
          let text ←
            if filePath == "-" then
              let stdin ← IO.getStdin
              stdin.readToEnd
            else
              try
                IO.FS.readFile filePath
              catch e =>
                IO.eprintln s!"error: {e}"
                return 2
          let reason := nonProse text
          let results :=
            if reader == .A || reason.isSome then []
            else
              let (allUnits, headings) := units text reader
              scoreBaseline text reader referents knownTerms ++ scoreSlop text reader allUnits headings
          if reader == .A then
            IO.println "SKIP  reader A (agent handoff): w-thomas does not apply; write a terse brief"
          else
            match reason with
            | some rsn =>
              IO.println s!"SKIP  {rsn}: not prose for a human reader; w-thomas does not apply"
            | none =>
              for r in results do
                IO.println (formatResult r)
          return (classifyExitCode reader reason results).toUInt32
      | _, _ =>
        IO.eprintln "usage: w-thomas-score --reader <reader> [--known-terms <path>] <file> | --check-docs <skill-dir>"
        return 2
