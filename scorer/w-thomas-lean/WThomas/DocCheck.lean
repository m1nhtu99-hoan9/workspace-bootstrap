import WThomas.Spec
import WThomas.Scan

namespace WThomas.DocCheck

open WThomas.Spec
open WThomas.Scan

private def findLineStartingWith (lines : List String) (pfx : String) : Option String :=
  lines.find? (fun ln => ln.startsWith pfx)

/-- Extract the `- **Check:**` line belonging to the section starting with `headingPrefix`. -/
private def findSectionCheckLine (lines : List String) (headingPrefix : String) : Option (String × Option String) :=
  let rec go (inSec : Bool) (heading : String) : List String → Option (String × Option String)
    | [] => if inSec then some (heading, none) else none
    | ln :: rest =>
      if !inSec then
        if ln.startsWith headingPrefix then
          go true ln rest
        else
          go false "" rest
      else
        if ln.startsWith "### " || ln.startsWith "## " then
          some (heading, none)
        else if ln.startsWith "- **Check:**" then
          some (heading, some ln)
        else
          go true heading rest
  go false "" lines

private def extractVoiceWinsRows (skillMd : String) : List String :=
  let lines := skillMd.splitOn "\n"
  let rec go (inSection : Bool) (headerSkipped : Nat) (acc : List String) : List String → List String
    | [] => acc.reverse
    | ln :: rest =>
      if !inSection then
        if ln.startsWith "### Where his voice wins" then
          go true 0 acc rest
        else
          go false 0 acc rest
      else
        if ln.startsWith "## " || ln.startsWith "### " then
          acc.reverse
        else if ln.startsWith "|" then
          if headerSkipped < 2 then
            go true (headerSkipped + 1) acc rest
          else
            go true headerSkipped (ln :: acc) rest
        else
          go true headerSkipped acc rest
  go false 0 [] lines

def checkDocs (skillDir : System.FilePath) : IO UInt32 := do
  let skillPath := skillDir / "SKILL.md"
  let antiSlopPath := skillDir / "references" / "anti-slop.md"
  let skillMd ← IO.FS.readFile skillPath
  let antiSlopMd ← IO.FS.readFile antiSlopPath
  let skillLines := skillMd.splitOn "\n"
  let antiSlopLines := antiSlopMd.splitOn "\n"
  let mut errors : List String := []

  -- 1. Hohpe rules: verify ID and semantic title in SKILL.md table row
  for r in hohpeRules do
    match findLineStartingWith skillLines s!"| {r.id} |" with
    | none =>
      errors := errors ++ [s!"missing Hohpe rule {r.id} in SKILL.md"]
    | some row =>
      if !containsSubstr row r.title true then
        errors := errors ++ [s!"Hohpe rule {r.id} title mismatch in SKILL.md (expected '{r.title}')"]

  -- 2. AntiSlop rules: verify ID, exact title, and documented Check status in references/anti-slop.md
  for r in antiSlopRules do
    match findSectionCheckLine antiSlopLines s!"### {r.id} " with
    | none =>
      errors := errors ++ [s!"missing AntiSlop rule {r.id} in references/anti-slop.md"]
    | some (heading, checkLine?) =>
      if !containsSubstr heading r.title true then
        errors := errors ++ [s!"AntiSlop rule {r.id} title mismatch in references/anti-slop.md (expected '{r.title}')"]
      match checkLine? with
      | none =>
        errors := errors ++ [s!"AntiSlop rule {r.id} missing '- **Check:**' line in references/anti-slop.md"]
      | some chk =>
        if !r.docStatus.isEmpty && !containsSubstr chk r.docStatus false then
          errors := errors ++ [s!"AntiSlop rule {r.id} status mismatch in references/anti-slop.md (expected '{r.docStatus}')"]

  -- 3. VoiceWins table: verify 17 rows and semantic override text for each row
  let vwRows := extractVoiceWinsRows skillMd
  if vwRows.length != voiceWinsTable.length then
    errors := errors ++ [s!"Where his voice wins table has {vwRows.length} rows, expected {voiceWinsTable.length}"]
  else
    for (specRow, docRow) in voiceWinsTable.zip vwRows do
      if !containsSubstr docRow specRow.underWThomas true then
        errors := errors ++ [s!"VoiceWins row {specRow.rowId} override mismatch in SKILL.md (expected '{specRow.underWThomas}')"]

  if errors.isEmpty then
    IO.println s!"OK  --check-docs: {hohpeRules.length} Hohpe rules, {antiSlopRules.length} AntiSlop rules, {vwRows.length} VoiceWins rows verified (titles, statuses, overrides)."
    return 0
  else
    for e in errors do
      IO.eprintln s!"FAIL  {e}"
    return 1

end WThomas.DocCheck
