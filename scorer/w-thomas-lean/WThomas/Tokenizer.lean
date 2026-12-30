import Lean.Data.Json.Parser
import WThomas.Core
import WThomas.Scan

namespace WThomas.Tokenizer

open WThomas.Scan

/-- Match git trailer line: `^(?:[A-Z][a-z]+(?:-[A-Za-z]+)+|Fixes|Closes|Refs): \S.*$` -/
def isGitTrailer (line : String) : Bool :=
  let cs := line.toList.toArray
  let n := cs.size
  let checkAfterColon (i : Nat) : Bool :=
    i + 2 < n && cs[i]! == ':' && cs[i + 1]! == ' ' && !isWs cs[i + 2]!
  -- Check Fixes / Closes / Refs
  if (matchLitAt cs 0 #['F','i','x','e','s'] false && checkAfterColon 5) ||
     (matchLitAt cs 0 #['C','l','o','s','e','s'] false && checkAfterColon 6) ||
     (matchLitAt cs 0 #['R','e','f','s'] false && checkAfterColon 4) then
    true
  else if n == 0 || !isAsciiUpper cs[0]! then
    false
  else
    -- [A-Z][a-z]+(?:-[A-Za-z]+)+
    let rec scanLower (i : Nat) : Nat :=
      if h : i < n then if isAsciiLower cs[i] then scanLower (i + 1) else i else i
    termination_by cs.size - i
    let i1 := scanLower 1
    if i1 == 1 then false
    else
      let rec scanHyphens (i : Nat) (cnt : Nat) : Option Nat :=
        if h : i < n then
          if cs[i] == '-' then
            let rec scanAlpha (j : Nat) : Nat :=
              if hj : j < n then if isAsciiAlpha cs[j] then scanAlpha (j + 1) else j else j
            termination_by cs.size - j
            let j1 := scanAlpha (i + 1)
            if j1 > i + 1 then scanHyphens j1 (cnt + 1) else none
          else if cnt >= 1 then some i else none
        else if cnt >= 1 then some i else none
      termination_by cs.size - i
      match scanHyphens i1 0 with
      | some idx => checkAfterColon idx
      | none => false

/-- Return a reason when the text is not prose for a human reader. -/
def nonProse (text : String) : Option String :=
  let stripped := trimStr text
  if stripped.isEmpty then
    some "empty input"
  else
    let first := stripped.toList.head?
    let isJson :=
      match first with
      | some '{' | some '[' =>
        match Lean.Json.parse stripped with
        | .ok _ => true
        | .error _ => false
      | _ => false
    if isJson then
      some "raw JSON"
    else
      let lines := (splitLines stripped).map trimStr |>.filter (fun l => !l.isEmpty)
      if !lines.isEmpty && lines.all isGitTrailer then
        some "git trailers"
      else
        none

def prose (s : String) : String :=
  stripInlineCode s

private def stripPrefixHashes (line : String) : Option (Nat × String) :=
  let cs := line.toList.toArray
  let n := cs.size
  let rec countH (i : Nat) : Nat :=
    if h : i < n then if cs[i] == '#' then countH (i + 1) else i else i
  termination_by cs.size - i
  let k := countH 0
  if k >= 1 && k <= 6 && k < n && isWs cs[k]! then
    let rec skipWs (j : Nat) : Nat :=
      if hj : j < n then if isWs cs[j] then skipWs (j + 1) else j else j
    termination_by cs.size - j
    some (k, sliceStr cs (skipWs k) n)
  else
    none

private def stripReaderCComment (line : String) : Option String :=
  let cs := line.toList.toArray
  let n := cs.size
  let stripped? : Option String :=
    if line.startsWith "#" then
      let rec skipH (i : Nat) : Nat :=
        if h : i < n then if cs[i] == '#' then skipH (i + 1) else i else i
      termination_by cs.size - i
      let j := skipH 0
      some (sliceStr cs j n)
    else if line.startsWith "//" then
      let rec skipS (i : Nat) : Nat :=
        if h : i < n then if cs[i] == '/' then skipS (i + 1) else i else i
      termination_by cs.size - i
      let j := skipS 0
      some (sliceStr cs j n)
    else if line.startsWith "\"\"\"" then
      some (sliceStr cs 3 n)
    else if line.startsWith "'''" then
      some (sliceStr cs 3 n)
    else
      none
  match stripped? with
  | none => none
  | some s =>
    let s1 := trimStr s
    let s2 :=
      if s1.endsWith "\"\"\"" then
        String.ofList (s1.toList.dropLast.dropLast.dropLast)
      else if s1.endsWith "'''" then
        String.ofList (s1.toList.dropLast.dropLast.dropLast)
      else s1
    some (trimStr s2)

private def stripBlockquote (line : String) : String :=
  if line.startsWith ">" then
    let cs := line.toList.toArray
    let n := cs.size
    let rec skipWs (i : Nat) : Nat :=
      if h : i < n then if isWs cs[i] then skipWs (i + 1) else i else i
    termination_by cs.size - i
    sliceStr cs (skipWs 1) n
  else line

private def matchListItem (line : String) : Option String :=
  let cs := line.toList.toArray
  let n := cs.size
  if n < 2 then none
  else
    let c0 := cs[0]!
    if (c0 == '-' || c0 == '*' || c0 == '+') && isWs cs[1]! then
      let rec skipWs (i : Nat) : Nat :=
        if h : i < n then if isWs cs[i] then skipWs (i + 1) else i else i
      termination_by cs.size - i
      some (sliceStr cs (skipWs 1) n)
    else if isAsciiDigit c0 then
      let rec scanD (i : Nat) : Nat :=
        if h : i < n then if isAsciiDigit cs[i] then scanD (i + 1) else i else i
      termination_by cs.size - i
      let i1 := scanD 0
      if i1 < n && (cs[i1]! == '.' || cs[i1]! == ')') && i1 + 1 < n && isWs cs[i1 + 1]! then
        let rec skipWs2 (i : Nat) : Nat :=
          if h : i < n then if isWs cs[i] then skipWs2 (i + 1) else i else i
        termination_by cs.size - i
        some (sliceStr cs (skipWs2 (i1 + 1)) n)
      else none
    else none

private def abbrevList : List (Array Char) :=
  ["e.g.", "i.e.", "etc.", "vs.", "ch.", "p.", "approx.", "cf."].map (fun s => s.toList.toArray)

/-- Replace `.` in known abbreviations with `․` (`\u2024`) so sentence splitting preserves them. -/
private def protectAbbrevs (s : String) : String :=
  let cs := s.toList.toArray
  let n := cs.size
  let rec tryAbbrev (i : Nat) : List (Array Char) → Option Nat
    | [] => none
    | ab :: rest =>
      if matchLitAt cs i ab true then some ab.size else tryAbbrev i rest
  let rec go (i : Nat) (acc : List Char) : String :=
    if hi : i < cs.size then
      if hasWordBoundaryBefore cs i then
        match tryAbbrev i abbrevList with
        | some len =>
          let replaced := ((cs.extract i (i + len)).toList).map (fun c => if c == '.' then '․' else c)
          go (max (i + len) (i + 1)) (replaced.reverse ++ acc)
        | none => go (i + 1) (cs[i] :: acc)
      else go (i + 1) (cs[i] :: acc)
    else String.ofList acc.reverse
  termination_by cs.size - i
  go 0 []

/-- Split protected paragraph on `(?<=[.!?])\s+` and restore `․` to `.`. -/
private def splitSentencesPara (para : String) : List String :=
  let prot := protectAbbrevs para
  let cs := prot.toList.toArray
  let rec go (i : Nat) (cur : List Char) (acc : List String) : List String :=
    if hi : i < cs.size then
      let c := cs[i]
      if isWs c && !cur.isEmpty && (cur.head! == '.' || cur.head! == '!' || cur.head! == '?') then
        let rec skipWs (j : Nat) : Nat :=
          if hj : j < cs.size then if isWs cs[j] then skipWs (j + 1) else j else j
        termination_by cs.size - j
        let s := trimStr (String.ofList (cur.reverse.map (fun ch => if ch == '․' then '.' else ch)))
        let acc' := if s.isEmpty then acc else s :: acc
        go (max (skipWs i) (i + 1)) [] acc'
      else
        go (i + 1) (c :: cur) acc
    else
      let s := trimStr (String.ofList (cur.reverse.map (fun ch => if ch == '․' then '.' else ch)))
      let acc' := if s.isEmpty then acc else s :: acc
      acc'.reverse
  termination_by cs.size - i
  go 0 [] []

/-- Split text into `(proseUnits, headings)`, matching `score.py:units`. -/
def units (text : String) (reader : Reader) : List String × List String :=
  let cleaned := stripCodeFences text
  let lines := splitLines cleaned
  let rec collect (ls : List String) (curPara : List String) (paras : List (List String)) (heads : List String)
      : List (List String) × List String :=
    match ls with
    | [] =>
      let paras' := if curPara.isEmpty then paras else curPara.reverse :: paras
      (paras'.reverse, heads.reverse)
    | raw :: rest =>
      let line := trimStr raw
      if line.isEmpty then
        let paras' := if curPara.isEmpty then paras else curPara.reverse :: paras
        collect rest [] paras' heads
      else if line.startsWith "|" then
        collect rest curPara paras heads
      else
        match (if reader == .C then stripReaderCComment line else none) with
        | some cmt =>
          if cmt.isEmpty then collect rest curPara paras heads
          else collect rest (cmt :: curPara) paras heads
        | none =>
          match stripPrefixHashes line with
          | some (_, h) =>
            let paras' := if curPara.isEmpty then paras else curPara.reverse :: paras
            collect rest [] paras' (trimStr h :: heads)
          | none =>
            let line2 := stripBlockquote line
            match matchListItem line2 with
            | some item =>
              let paras' := if curPara.isEmpty then paras else curPara.reverse :: paras
              collect rest [] ([item] :: paras') heads
            | none =>
              collect rest (line2 :: curPara) paras heads
  let (paras, heads) := collect lines [] [] []
  let out := paras.foldl (fun acc p =>
    let joined := String.intercalate " " p
    acc ++ splitSentencesPara joined) []
  (out, heads)

def knownAcronyms : List String := [
  "A", "I", "API", "URL", "URI", "HTTP", "HTTPS", "JSON", "YAML", "XML", "HTML", "CSS", "CSV", "PDF",
  "SQL", "CLI", "SDK", "SHA", "UI", "UX", "ID", "OK", "OS", "CPU", "GPU", "RAM", "CI", "CD", "PR",
  "README", "JAR", "JVM", "TLS", "SSH", "DNS", "TCP", "UDP", "IP", "UTC", "AWS", "GCP", "IO", "AI",
  "LLM", "US", "UK", "EU", "UTF", "ASCII", "GB", "MB", "KB", "TB", "PB", "TODO", "FAQ", "PNG", "SVG",
  "GET", "POST", "PUT", "PATCH", "DELETE", "HEAD", "REST", "CRUD", "MUST", "SHOULD", "MAY", "NOT",
  "AND", "OR", "THE", "RFC", "ADR", "SLO"
]

def defaultKnownToTeam : List String := [
  "SIT", "JWT"
]

/-- Extract URL anchor tokens `#(\w+)(?:-(\w+))*` from a string. -/
private def extractAnchors (s : String) : List String :=
  let cs := s.toList.toArray
  let n := cs.size
  let rec scanWord (j : Nat) : Nat :=
    if hj : j < n then if isWordChar cs[j] then scanWord (j + 1) else j else j
  termination_by cs.size - j
  let rec scanChain (j : Nat) (acc : List String) : Nat × List String :=
    if hj : j < cs.size then
      if cs[j] == '-' && j + 1 < cs.size && isWordChar cs[j + 1]! then
        let k := scanWord (j + 1)
        scanChain (max k (j + 1)) (sliceStr cs (j + 1) k :: acc)
      else (j, acc)
    else (j, acc)
  termination_by cs.size - j
  let rec go (i : Nat) (acc : List String) : List String :=
    if hi : i < cs.size then
      if cs[i] == '#' && i + 1 < cs.size && isWordChar cs[i + 1]! then
        let k := scanWord (i + 1)
        let first := sliceStr cs (i + 1) k
        let (k2, acc2) := scanChain k (first :: acc)
        go (max k2 (i + 1)) acc2
      else go (i + 1) acc
    else acc
  termination_by cs.size - i
  go 0 []

/-- Scan `\b[A-Z][A-Z0-9]{1,6}s?\b(?!-\d)` in `s`. -/
private def findAcronyms (s : String) : List String :=
  let cs := s.toList.toArray
  let rec scanUpperDig (j : Nat) (cnt : Nat) : Nat :=
    if hj : j < cs.size then
      if cnt < 6 && (isAsciiUpper cs[j] || isAsciiDigit cs[j]) then
        scanUpperDig (j + 1) (cnt + 1)
      else j
    else j
  termination_by cs.size - j
  let rec go (i : Nat) (acc : List String) : List String :=
    if hi : i < cs.size then
      if hasWordBoundaryBefore cs i && isAsciiUpper cs[i] then
        let j1 := scanUpperDig (i + 1) 0
        if j1 > i + 1 then
          let j2 := if j1 < cs.size && cs[j1]! == 's' then j1 + 1 else j1
          let negLook := j2 + 1 < cs.size && cs[j2]! == '-' && isAsciiDigit cs[j2 + 1]!
          if hasWordBoundaryAfter cs j2 && !negLook then
            go (max j2 (i + 1)) (sliceStr cs i j2 :: acc)
          else go (i + 1) acc
        else go (i + 1) acc
      else go (i + 1) acc
    else acc.reverse
  termination_by cs.size - i
  go 0 []

private def isAcronymDefinedIn (base : String) (p : String) : Bool :=
  if containsSubstr p s!"({base})" false || containsSubstr p s!"({base}s)" false then
    true
  else
    let cs := p.toList.toArray
    let bArr := base.toList.toArray
    let blen := bArr.size
    let defs := ["is", "means", "stands for", "the"].map (fun s => s.toList.toArray)
    let rec go (i : Nat) : Bool :=
      if _ : i < cs.size ∧ i + blen ≤ cs.size then
        if hasWordBoundaryBefore cs i && matchLitAt cs i bArr false then
          let j0 := i + blen
          let j1 := if j0 < cs.size && cs[j0]! == 's' then j0 + 1 else j0
          if hasWordBoundaryAfter cs j1 then
            -- check \s*\(
            let rec skipWs (k : Nat) : Nat :=
              if hk : k < cs.size then if isWs cs[k] then skipWs (k + 1) else k else k
            termination_by cs.size - k
            let k1 := skipWs j1
            if k1 < cs.size && cs[k1]! == '(' then true
            else
              -- check ,? (?:is|means|stands for|the)\b
              let j2 := if j1 < cs.size && cs[j1]! == ',' then j1 + 1 else j1
              if j2 < cs.size && cs[j2]! == ' ' then
                let j3 := j2 + 1
                let matched := defs.any fun d =>
                  matchLitAt cs j3 d false && hasWordBoundaryAfter cs (j3 + d.size)
                if matched then true else go (i + 1)
              else go (i + 1)
          else go (i + 1)
        else go (i + 1)
      else false
    termination_by cs.size - i
    go 0

def undefinedAcronyms (us : List String) (knownToTeam : List String := defaultKnownToTeam)
    : List String × Bool :=
  let (badRev, anchors) := us.foldl (fun (st : List String × List String × List String) s =>
    let (seen, bad, ancs) := st
    let p := prose s
    let ancs' := extractAnchors p ++ ancs
    let acrs := findAcronyms p
    let (seen', bad') := acrs.foldl (fun (sb : List String × List String) acr =>
      let (sn, bd) := sb
      let base :=
        if acr.endsWith "s" then
          let pref := String.ofList acr.toList.dropLast
          if pref.toList.all (fun c => !isAsciiLower c) && pref.toList.any isAsciiUpper then pref else acr
        else acr
      if knownAcronyms.contains base || knownToTeam.contains base || sn.contains base then
        (sn, bd)
      else
        let sn' := base :: sn
        if isAcronymDefinedIn base p then (sn', bd) else (sn', base :: bd)
    ) (seen, bad)
    (seen', bad', ancs')
  ) ([], [], []) |> fun (_, b, a) => (b, a)
  let bad := badRev.reverse
  let anchorOnly := !bad.isEmpty && bad.all (fun b => anchors.contains b)
  (bad, anchorOnly)

private def unitContext : List String := [
  "exit", "exits", "code", "codes", "version", "v", "step", "chapter", "ch", "rule", "line", "lines",
  "page", "p", "pr", "issue", "level", "tier", "phase", "option", "id", "item", "case", "part",
  "section", "top", "no", "number", "round"
]

private def notUnit : List String := ["and", "or", "to", "vs", "than", "but", "then"]

private def isBeforeNumForbidden (c : Char) : Bool :=
  isWordChar c || c == '$' || c == '#' || c == '§' || c == '.' || c == '/' || c == ':' || c == '-'

private def lastAlphaTokenBefore (cs : Array Char) (pos : Nat) : Option String :=
  let isTok (c : Char) : Bool := isAsciiAlpha c || c == '§' || c == '#'
  let rec go (i : Nat) (cur : List Char) (last : Option String) : Option String :=
    if hi : i < pos then
      let c := cs[i]!
      if isTok c then go (i + 1) (c :: cur) last
      else
        let last' := if cur.isEmpty then last else some (String.ofList cur.reverse)
        go (i + 1) [] last'
    else
      if cur.isEmpty then last else some (String.ofList cur.reverse)
  termination_by pos - i
  go 0 [] none

def bareNumbers (us : List String) : List String :=
  us.foldl (fun acc s =>
    let p := prose s
    let cs := p.toList.toArray
    let n := cs.size
    let rec scanNum (j : Nat) : Nat :=
      if hj : j < n then
        if isAsciiDigit cs[j] || cs[j] == ',' then scanNum (j + 1) else j
      else j
    termination_by cs.size - j
    let rec scanDigits (j : Nat) : Nat :=
      if hj : j < n then if isAsciiDigit cs[j] then scanDigits (j + 1) else j else j
    termination_by cs.size - j
    let rec go (i : Nat) (out : List String) : List String :=
      if hi : i < n then
        if isAsciiDigit cs[i] && (i == 0 || !isBeforeNumForbidden cs[i - 1]!) then
          let j1 := scanNum (i + 1)
          let j2 :=
            if j1 + 1 < n && cs[j1]! == '.' && isAsciiDigit cs[j1 + 1]! then
              scanDigits (j1 + 1)
            else j1
          let numRaw := sliceStr cs i j2
          let numClean := String.ofList (numRaw.toList.filter (· != ','))
          -- optional range (?:[–-]\d+(?:\.\d+)?)?
          let jEnd :=
            if j2 + 1 < n && (cs[j2]! == '–' || cs[j2]! == '-') && isAsciiDigit cs[j2 + 1]! then
              let k1 := scanDigits (j2 + 1)
              if k1 + 1 < n && cs[k1]! == '.' && isAsciiDigit cs[k1 + 1]! then
                scanDigits (k1 + 1)
              else k1
            else j2
          let fullMatch := sliceStr cs i jEnd
          -- check suffix unit: (%|×|x\b|[A-Za-z]|-[A-Za-z])
          let hasSuffixUnit :=
            if jEnd < n then
              let c := cs[jEnd]!
              c == '%' || c == '×' || isAsciiAlpha c ||
              (c == '-' && jEnd + 1 < n && isAsciiAlpha cs[jEnd + 1]!)
            else false
          -- check \s*: or 4-digit year 19xx/20xx
          let rec skipWs (k : Nat) : Nat :=
            if hk : k < n then if isWs cs[k] then skipWs (k + 1) else k else k
          termination_by cs.size - k
          let kWs := skipWs jEnd
          let isColonOrYear :=
            (kWs < n && cs[kWs]! == ':') ||
            (numClean.length == 4 && (numClean.startsWith "19" || numClean.startsWith "20"))
          -- check before token in UNIT_CONTEXT
          let hasBeforeCtx :=
            match lastAlphaTokenBefore cs i with
            | some tok => unitContext.contains (strToLower tok)
            | none => false
          -- check next word \s+([A-Za-z][\w/-]*)
          let hasNextUnit :=
            if kWs > jEnd && kWs < n && isAsciiAlpha cs[kWs]! then
              let rec scanNextW (k : Nat) : Nat :=
                if hk : k < n then
                  if isWordChar cs[k] || cs[k] == '/' || cs[k] == '-' then scanNextW (k + 1) else k
                else k
              termination_by cs.size - k
              let kEnd := scanNextW (kWs + 1)
              let w := strToLower (sliceStr cs kWs kEnd)
              !notUnit.contains w
            else false
          let isSingleDigit := numClean.length == 1
          let out' :=
            if hasSuffixUnit || isColonOrYear || hasBeforeCtx || hasNextUnit || isSingleDigit then
              out
            else fullMatch :: out
          go (max jEnd (i + 1)) out'
        else go (i + 1) out
      else out.reverse
    termination_by cs.size - i
    acc ++ go 0 []
  ) []

/-- Extract Mermaid code blocks `` ```mermaid\s*\n(.*?)``` ``. -/
def extractMermaidBlocks (text : String) : List String :=
  let cs := text.toList.toArray
  let pfx := "```mermaid".toList.toArray
  let close := #['`', '`', '`']
  let rec findClose (j : Nat) : Option Nat :=
    if _ : j + 2 < cs.size then
      if matchLitAt cs j close false then some j else findClose (j + 1)
    else none
  termination_by cs.size - j
  let rec go (i : Nat) (acc : List String) : List String :=
    if _ : i < cs.size then
      if matchLitAt cs i pfx false then
        let rec skipToNl (j : Nat) : Option Nat :=
          if hj : j < cs.size then
            if cs[j] == '\n' then some (j + 1)
            else if isWs cs[j] then skipToNl (j + 1)
            else none
          else none
        termination_by cs.size - j
        match skipToNl (i + pfx.size) with
        | some bodyStart =>
          match findClose bodyStart with
          | some bodyEnd => go (max (bodyEnd + 3) (i + 1)) (sliceStr cs bodyStart bodyEnd :: acc)
          | none => go (i + 1) acc
        | none => go (i + 1) acc
      else go (i + 1) acc
    else acc.reverse
  termination_by cs.size - i
  go 0 []

private def hasMermaidEdge (ln : String) : Bool :=
  containsSubstr ln "-->" || containsSubstr ln "---" || containsSubstr ln "-.->" || containsSubstr ln "==>"

private def hasLabelledEdge (ln : String) : Bool :=
  -- Check (-->|---|-.->|==>)\s*\|[^|]+\| or -- text --> or -. text .-> or == text ==>
  let arrows := ["-->", "---", "-.->", "==>"]
  let pipeLabel := arrows.any fun arr =>
    let parts := ln.splitOn arr
    match parts with
    | _ :: rest :: _ =>
      let t := trimStr rest
      if t.startsWith "|" then
        let after := (t.toList.drop 1)
        let idx := after.findIdx? (· == '|')
        match idx with
        | some k => k > 0
        | none => false
      else false
    | _ => false
  let inlineDash :=
    let parts := ln.splitOn "-- "
    match parts with
    | _ :: rest :: _ => containsSubstr rest "-->"
    | _ => false
  let inlineDot :=
    let parts := ln.splitOn "-. "
    match parts with
    | _ :: rest :: _ => containsSubstr rest ".->"
    | _ => false
  let inlineEq :=
    let parts := ln.splitOn "== "
    match parts with
    | _ :: rest :: _ => containsSubstr rest "==>"
    | _ => false
  pipeLabel || inlineDash || inlineDot || inlineEq

private def findMermaidNodes (ln : String) : List String :=
  let cs := ln.toList.toArray
  let n := cs.size
  let rec go (i : Nat) (acc : List String) : List String :=
    if hi : i < n then
      if hasWordBoundaryBefore cs i && isAsciiAlpha cs[i] then
        let rec scanW (j : Nat) : Nat :=
          if hj : j < n then if isWordChar cs[j] then scanW (j + 1) else j else j
        termination_by cs.size - j
        let j1 := scanW (i + 1)
        let rec skipWs (k : Nat) : Nat :=
          if hk : k < n then if isWs cs[k] then skipWs (k + 1) else k else k
        termination_by cs.size - k
        let k1 := skipWs j1
        if k1 < cs.size && (cs[k1]! == '[' || cs[k1]! == '(' || cs[k1]! == '{') then
          go (max k1 (i + 1)) (sliceStr cs i j1 :: acc)
        else go (max j1 (i + 1)) acc
      else go (i + 1) acc
    else acc
  termination_by cs.size - i
  go 0 []

private def stripBracketed (ln : String) : String :=
  let cs := ln.toList.toArray
  let rec findChar (j : Nat) (ch : Char) : Option Nat :=
    if hj : j < cs.size then if cs[j] == ch then some (j + 1) else findChar (j + 1) ch else none
  termination_by cs.size - j
  let rec go (i : Nat) (acc : List Char) : String :=
    if hi : i < cs.size then
      let c := cs[i]
      if c == '|' || c == '[' || c == '(' then
        let close := if c == '|' then '|' else if c == '[' then ']' else ')'
        match findChar (i + 1) close with
        | some next => go (max next (i + 1)) (' ' :: acc)
        | none => go (i + 1) (c :: acc)
      else go (i + 1) (c :: acc)
    else String.ofList acc.reverse
  termination_by cs.size - i
  go 0 []

private def findAlphaWords (s : String) : List String :=
  let cs := s.toList.toArray
  let rec go (i : Nat) (acc : List String) : List String :=
    if hi : i < cs.size then
      if isAsciiAlpha cs[i] then
        let rec scanW (j : Nat) : Nat :=
          if hj : j < cs.size then if isWordChar cs[j] then scanW (j + 1) else j else j
        termination_by cs.size - j
        let j1 := scanW (i + 1)
        go (max j1 (i + 1)) (sliceStr cs i j1 :: acc)
      else go (i + 1) acc
    else acc.reverse
  termination_by cs.size - i
  go 0 []

/-- Return `(unlabelledEdges, boxesOnlyDiagrams, largestNodeCount)` over Mermaid flowcharts. -/
def diagramIssues (text : String) : Nat × Nat × Nat :=
  let blocks := extractMermaidBlocks text
  blocks.foldl (fun (unlab, boxes, big) block =>
    let trimmed := trimStr block
    let lines := splitLines trimmed
    match lines with
    | [] => (unlab, boxes, big)
    | head :: body =>
      let hLow := strToLower (trimStr head)
      if !(hLow.startsWith "graph" || hLow.startsWith "flowchart") then
        (unlab, boxes, big)
      else
        let edges := body.filter hasMermaidEdge
        let initNodes := body.foldl (fun ns ln => ns ++ findMermaidNodes ln) []
        let allNodes := edges.foldl (fun ns ln =>
          let ends := findAlphaWords (stripBracketed ln)
          match ends with
          | [] => ns
          | first :: _ =>
            let last := ends.getLast!
            first :: last :: ns
        ) initNodes
        let nodeCount := (dedupSorted allNodes).length
        let big' := max big nodeCount
        let boxes' := if nodeCount > 0 && edges.isEmpty then boxes + 1 else boxes
        let unlab' := unlab + (edges.filter (fun ln => !hasLabelledEdge ln)).length
        (unlab', boxes', big')
  ) (0, 0, 0)

end WThomas.Tokenizer
