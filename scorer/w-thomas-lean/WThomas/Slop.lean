import WThomas.Core
import WThomas.Scan
import WThomas.Tokenizer
import WThomas.Baseline

namespace WThomas.Slop

open WThomas
open WThomas.Scan
open WThomas.Tokenizer
open WThomas.Baseline

private def isEmojiChar (c : Char) : Bool :=
  let v := c.toNat
  (0x1F300 ≤ v && v ≤ 0x1FAFF) || (0x2600 ≤ v && v ≤ 0x27BF)

private def minorWords : List String := [
  "a", "an", "and", "as", "at", "but", "by", "for", "from", "in", "into",
  "of", "on", "or", "per", "the", "to", "via", "vs", "with"
]

-- ============================================================================
-- Custom detector functions (12 fn rules from score.py)
-- ============================================================================

/-- `_dotted`: `\b[a-z]{2,8}\. [a-z]{2,8}\. [a-z]{2,8}\.` -/
private def detectDotted (raw : String) : List String :=
  let cs := raw.toList.toArray
  let scanWord (i : Nat) : Option Nat :=
    let rec sw (j : Nat) (cnt : Nat) : Option Nat :=
      if _ : j < cs.size then
        if isAsciiLower cs[j]! then
          if cnt < 8 then sw (j + 1) (cnt + 1) else none
        else if cnt >= 2 then some j else none
      else if cnt >= 2 then some j else none
    termination_by cs.size - j
    sw i 0
  let rec go (i : Nat) (acc : List String) : List String :=
    if _ : i < cs.size then
      if hasWordBoundaryBefore cs i && isAsciiLower cs[i]! then
        match scanWord i with
        | some j1 =>
          if j1 + 1 < cs.size && cs[j1]! == '.' && cs[j1 + 1]! == ' ' then
            match scanWord (j1 + 2) with
            | some j2 =>
              if j2 + 1 < cs.size && cs[j2]! == '.' && cs[j2 + 1]! == ' ' then
                match scanWord (j2 + 2) with
                | some j3 =>
                  if j3 < cs.size && cs[j3]! == '.' then
                    go (max (j3 + 1) (i + 1)) (sliceStr cs i (j3 + 1) :: acc)
                  else go (i + 1) acc
                | none => go (i + 1) acc
              else go (i + 1) acc
            | none => go (i + 1) acc
          else go (i + 1) acc
        | none => go (i + 1) acc
      else go (i + 1) acc
    else acc.reverse
  termination_by cs.size - i
  go 0 []

/-- `_triads`: `\b\w+, \w+,? and \w+\b` across prose units; returns hits if >= 2. -/
private def detectTriads (us : List String) : List String :=
  let found := us.foldl (fun acc u =>
    let p := prose u
    let cs := p.toList.toArray
    let scanW (i : Nat) : Nat :=
      let rec sw (j : Nat) : Nat :=
        if _ : j < cs.size then if isWordChar cs[j]! then sw (j + 1) else j else j
      termination_by cs.size - j
      sw i
    let rec go (i : Nat) (out : List String) : List String :=
      if _ : i < cs.size then
        if hasWordBoundaryBefore cs i && isWordChar cs[i]! then
          let j1 := scanW i
          if j1 + 1 < cs.size && cs[j1]! == ',' && cs[j1 + 1]! == ' ' && j1 + 2 < cs.size && isWordChar cs[j1 + 2]! then
            let j2 := scanW (j1 + 2)
            let j2c := if j2 < cs.size && cs[j2]! == ',' then j2 + 1 else j2
            if matchLitAt cs j2c " and ".toList.toArray false && j2c + 5 < cs.size && isWordChar cs[j2c + 5]! then
              let j3 := scanW (j2c + 5)
              if hasWordBoundaryAfter cs j3 then
                go (max j3 (i + 1)) (sliceStr cs i j3 :: out)
              else go (i + 1) out
            else go (i + 1) out
          else go (i + 1) out
        else go (i + 1) out
      else out.reverse
    termination_by cs.size - i
    acc ++ go 0 []
  ) []
  if found.length >= 2 then found else []

/-- `_repeated_openers`: 3 consecutive sentences (>= 4 words) starting with the same word (not "so" or "-"). -/
private def detectRepeatedOpeners (us : List String) : List String :=
  let firsts := us.filterMap fun u =>
    let ws := splitWords u
    if ws.length >= 4 then ws.head?.map strToLower else none
  let rec go : List String → List String → List String
    | a :: b :: c :: rest, acc =>
      let acc' := if a == b && b == c && a != "so" && a != "-" then a :: acc else acc
      go (b :: c :: rest) acc'
    | _, acc => acc.reverse
  go firsts []

/-- `_inline_headers`: `(?m)^\s*([-*+]\s+)?\*\*([^*\n]{1,40}):\*\*(.*)$` -/
private def detectInlineHeaders (raw : String) : List String :=
  let rows : List (Bool × String × String) := (splitLines raw).filterMap fun ln =>
    let t := trimStr ln
    let (isBullet, rest0) :=
      if t.length >= 2 && (t.startsWith "-" || t.startsWith "*" || t.startsWith "+") then
        let cs := t.toList.toArray
        if isWs cs[1]! then (true, trimStr (String.ofList (t.toList.drop 1))) else (false, t)
      else (false, t)
    if rest0.startsWith "**" then
      let cs := rest0.toList.toArray
      let rec findEnd (j : Nat) (cnt : Nat) : Option Nat :=
        if _ : j + 2 < cs.size then
          if cs[j]! == ':' && cs[j + 1]! == '*' && cs[j + 2]! == '*' then
            if cnt >= 1 && cnt ≤ 40 then some j else none
          else if cs[j]! == '*' || cs[j]! == '\n' then none
          else findEnd (j + 1) (cnt + 1)
        else none
      termination_by cs.size - j
      match findEnd 2 0 with
      | some jEnd =>
        let label := sliceStr cs 2 jEnd
        let after := sliceStr cs (jEnd + 3) cs.size
        some (isBullet, label, after)
      | none => none
    else none
  let alpha4Words (s : String) : List String :=
    let cs := s.toList.toArray
    let rec go (i : Nat) (acc : List String) : List String :=
      if _ : i < cs.size then
        if isAsciiAlpha cs[i]! then
          let rec scanA (j : Nat) : Nat :=
            if _ : j < cs.size then if isAsciiAlpha cs[j]! then scanA (j + 1) else j else j
          termination_by cs.size - j
          let j1 := scanA (i + 1)
          let acc' := if j1 - i >= 4 then strToLower (sliceStr cs i j1) :: acc else acc
          go (max j1 (i + 1)) acc'
        else go (i + 1) acc
      else acc
    termination_by cs.size - i
    go 0 []
  let restating := rows.filterMap fun (_, label, rest) =>
    let rLow := strToLower rest
    if (alpha4Words label).any (fun w => containsSubstr rLow w false) then some label else none
  let bullets := rows.filterMap fun (isB, label, _) => if isB then some label else none
  if restating.length >= 2 then restating
  else if bullets.length >= 3 then bullets
  else []

/-- `_title_case` on headings. -/
private def detectTitleCase (heads : List String) : List String :=
  heads.filter fun h =>
    let hasQuote := h.toList.any (fun c => c == '"' || c == '\'' || c == '`' || c == '*' || c == '_' || c == '“')
    if hasQuote then false
    else
      let cs := h.toList.toArray
      let rec scanWords (i : Nat) (acc : List String) : List String :=
        if _ : i < cs.size then
          if isAsciiAlpha cs[i]! then
            let rec scanW (j : Nat) : Nat :=
              if _ : j < cs.size then
                let c := cs[j]!
                if isWordChar c || c == '\'' || c == '-' then scanW (j + 1) else j
              else j
            termination_by cs.size - j
            let j1 := scanW (i + 1)
            scanWords (max j1 (i + 1)) (sliceStr cs i j1 :: acc)
          else scanWords (i + 1) acc
        else acc.reverse
      termination_by cs.size - i
      let words := scanWords 0 []
      let major := (words.drop 1).filter fun w =>
        !minorWords.contains (strToLower w) &&
        !(w.toList.all (fun c => !isAsciiLower c) && w.toList.any isAsciiUpper)
      major.length >= 2 && major.all (fun w => match w.toList.head? with | some c => isAsciiUpper c | none => false)

/-- `_emoji_formatting` -/
private def detectEmojiFormatting (raw : String) (heads : List String) : List String :=
  let starts := (splitLines raw).filterMap fun ln =>
    let t := trimStr ln
    let cs := t.toList.toArray
    let rec skipPrefix (i : Nat) : Nat :=
      if _ : i < cs.size then
        if cs[i]! == '#' then skipPrefix (i + 1)
        else i
      else i
    termination_by cs.size - i
    let i0 :=
      if t.startsWith "#" then
        let j := skipPrefix 0
        let rec skipW (k : Nat) : Nat :=
          if _ : k < cs.size then if isWs cs[k]! then skipW (k + 1) else k else k
        termination_by cs.size - k
        skipW j
      else if t.length >= 2 && (t.startsWith "-" || t.startsWith "*" || t.startsWith "+") && isWs cs[1]! then
        let rec skipW2 (k : Nat) : Nat :=
          if _ : k < cs.size then if isWs cs[k]! then skipW2 (k + 1) else k else k
        termination_by cs.size - k
        skipW2 1
      else 0
    if i0 < cs.size && isEmojiChar cs[i0]! then some (String.singleton cs[i0]!) else none
  let inHeads := heads.filter (fun h => h.toList.any isEmojiChar)
  starts ++ inHeads

/-- `_heading_skips` -/
private def detectHeadingSkips (raw : String) : List String :=
  let cleaned := stripCodeFences raw
  let levels := (splitLines cleaned).filterMap fun ln =>
    let cs := ln.toList.toArray
    let rec countH (i : Nat) : Nat :=
      if _ : i < cs.size then if cs[i]! == '#' then countH (i + 1) else i else i
    termination_by cs.size - i
    let k := countH 0
    if k >= 1 && k <= 6 && k < cs.size && isWs cs[k]! then some k else none
  let rec go : List Nat → List String → List String
    | a :: b :: rest, acc =>
      let acc' := if b > a + 1 then s!"h{a}->h{b}" :: acc else acc
      go (b :: rest) acc'
    | _, acc => acc.reverse
  go levels []

/-- `_heading_echo` -/
private def detectHeadingEcho (raw : String) : List String :=
  let cleaned := stripCodeFences raw
  -- split on blank lines (\n\s*\n)
  let lines := splitLines cleaned
  let rec collectBlocks (ls : List String) (cur : List String) (acc : List String) : List String :=
    match ls with
    | [] =>
      let acc' := if cur.isEmpty then acc else (trimStr (String.intercalate "\n" cur.reverse)) :: acc
      acc'.reverse
    | ln :: rest =>
      if (trimStr ln).isEmpty then
        let acc' := if cur.isEmpty then acc else (trimStr (String.intercalate "\n" cur.reverse)) :: acc
        collectBlocks rest [] acc'
      else collectBlocks rest (ln :: cur) acc
  let blocks := (collectBlocks lines [] []).filter (fun b => !b.isEmpty)
  let rec go : List String → List String → List String
    | a :: b :: c :: rest, acc =>
      let isHit := a.startsWith "#" && !b.contains '\n' &&
                   !b.startsWith "#" && !b.startsWith "-" && !b.startsWith "*" && !b.startsWith "|" &&
                   (splitWords b).length <= 4
      let acc' := if isHit then b :: acc else acc
      go (b :: c :: rest) acc'
    | _, acc => acc.reverse
  go blocks []

/-- `_borrowed_authority` -/
private def detectBorrowedAuthority (us : List String) : List String :=
  let pats := [
    "experts believe", "experts argue", "experts say", "experts agree",
    "industry reports", "observers have", "some critics",
    "studies show", "studies suggest", "research shows", "research suggests",
    "it is widely believed", "it is widely accepted"
  ]
  us.foldl (fun acc u =>
    if hasSourceMark u then acc else acc ++ findWordPats (prose u) pats true) []

/-- `_passive`: `\b(?:is|are|was|were|been|be)\s+\w+ed\s+by\b` -/
private def detectPassive (us : List String) : List String :=
  let flat := String.intercalate " " (us.map prose)
  let cs := flat.toList.toArray
  let auxs := ["is", "are", "was", "were", "been", "be"].map (·.toList.toArray)
  let rec go (i : Nat) (acc : List String) : List String :=
    if _ : i < cs.size then
      if hasWordBoundaryBefore cs i then
        match auxs.findSome? (fun a => if matchLitAt cs i a true && hasWordBoundaryAfter cs (i + a.size) then some (i + a.size) else none) with
        | some j0 =>
          let rec skipWs (k : Nat) : Nat :=
            if _ : k < cs.size then if isWs cs[k]! then skipWs (k + 1) else k else k
          termination_by cs.size - k
          let k1 := skipWs j0
          if k1 > j0 && k1 < cs.size && isWordChar cs[k1]! then
            let rec scanW (k : Nat) : Nat :=
              if _ : k < cs.size then if isWordChar cs[k]! then scanW (k + 1) else k else k
            termination_by cs.size - k
            let k2 := scanW k1
            let w := strToLower (sliceStr cs k1 k2)
            if w.length >= 3 && w.endsWith "ed" then
              let k3 := skipWs k2
              if k3 > k2 && matchLitAt cs k3 #['b','y'] true && hasWordBoundaryAfter cs (k3 + 2) then
                go (max (k3 + 2) (i + 1)) (sliceStr cs i (k3 + 2) :: acc)
              else go (i + 1) acc
            else go (i + 1) acc
          else go (i + 1) acc
        | none => go (i + 1) acc
      else go (i + 1) acc
    else acc.reverse
  termination_by cs.size - i
  let found := go 0 []
  if found.length >= 2 then found else []

/-- `_teaser` -/
private def detectTeaser (us : List String) (heads : List String) : List String :=
  let pats := [
    "you won't believe", "this changes everything", "here's why", "wait for it", "plot twist",
    "nobody tells", "nobody talks about", "the secret", "the trick", "the one thing",
    "the real reason", "the culprit", "is dead", "are dead", "mind-blowing", "mindblowing",
    "the numbers that", "the reason that", "the answer that", "the problem that", "the fix that"
  ]
  let lines := heads ++ us.take 1
  lines.foldl (fun acc line =>
    if line.toList.any isAsciiDigit then acc
    else acc ++ findWordPats line pats true) []

/-- `_unbacked_status` -/
private def detectUnbackedStatus (us : List String) : List String :=
  let statusPats := [
    "verified", "proven", "confirmed", "guaranteed", "root cause", "fully tested",
    "works now", "is fixed", "is finished", "are finished"
  ]
  let hasEvidence (u : String) : Bool :=
    let wordEv := [
      "ran", "run", "output", "observed", "log", "logs", "screenshot",
      "not verified", "not run", "not checked", "not yet verified", "not yet run", "not yet checked"
    ]
    if !(findWordPats u wordEv true).isEmpty then true
    else
      -- check `[^`]*\s[^`]*`
      let cs := u.toList.toArray
      let rec hasCodeWithSpace (i : Nat) : Bool :=
        if _ : i < cs.size then
          if cs[i]! == '`' then
            let rec scanTick (j : Nat) (seenWs : Bool) : Option (Nat × Bool) :=
              if _ : j < cs.size then
                if cs[j]! == '`' then some (j + 1, seenWs)
                else scanTick (j + 1) (seenWs || isWs cs[j]!)
              else none
            termination_by cs.size - j
            match scanTick (i + 1) false with
            | some (_, true) => true
            | some (next, false) => hasCodeWithSpace (max next (i + 1))
            | none => false
          else hasCodeWithSpace (i + 1)
        else false
      termination_by cs.size - i
      if hasCodeWithSpace 0 then true
      else
        -- check \bexit (?:code )?\d or \d+ (?:passed|failed|tests?|of \d+)
        let low := strToLower u
        let lcs := low.toList.toArray
        let rec scanNumEv (i : Nat) : Bool :=
          if _ : i < lcs.size then
            if hasWordBoundaryBefore lcs i && matchLitAt lcs i "exit ".toList.toArray false then
              let j := if matchLitAt lcs (i + 5) "code ".toList.toArray false then i + 10 else i + 5
              if j < lcs.size && isAsciiDigit lcs[j]! then true else scanNumEv (i + 1)
            else if isAsciiDigit lcs[i]! then
              let rec scanD (j : Nat) : Nat :=
                if _ : j < lcs.size then if isAsciiDigit lcs[j]! then scanD (j + 1) else j else j
              termination_by lcs.size - j
              let j1 := scanD i
              if j1 < lcs.size && lcs[j1]! == ' ' then
                let j2 := j1 + 1
                let tailOk :=
                  ["passed", "failed", "test", "tests"].any (fun w =>
                    let wa := w.toList.toArray
                    matchLitAt lcs j2 wa false && hasWordBoundaryAfter lcs (j2 + wa.size)) ||
                  (matchLitAt lcs j2 "of ".toList.toArray false && j2 + 3 < lcs.size && isAsciiDigit lcs[j2 + 3]!)
                if tailOk then true else scanNumEv (max j1 (i + 1))
              else scanNumEv (max j1 (i + 1))
            else scanNumEv (i + 1)
          else false
        termination_by lcs.size - i
        scanNumEv 0
  us.foldl (fun acc u =>
    if hasEvidence u then acc else acc ++ findWordPats u statusPats true) []

-- ============================================================================
-- Pattern-based specialized detectors (for non-simple regexes in SLOP_RULES)
-- ============================================================================

/-- AS1: `\b(?:this|that|it) (?:does not|doesn't) mean\b[^.]*\.\s+(?:it|this|that) means\b|,\s+no \w+ing\.` -/
private def detectAS1 (flat : String) : List String :=
  let cs := flat.toList.toArray
  let heads := ["this does not mean", "this doesn't mean", "that does not mean", "that doesn't mean",
                "it does not mean", "it doesn't mean"].map (·.toList.toArray)
  let tails := ["it means", "this means", "that means"].map (·.toList.toArray)
  let rec go (i : Nat) (acc : List String) : List String :=
    if _ : i < cs.size then
      -- Branch 1
      let b1 :=
        if hasWordBoundaryBefore cs i then
          heads.findSome? fun h =>
            if matchLitAt cs i h true && hasWordBoundaryAfter cs (i + h.size) then some (i + h.size) else none
        else none
      match b1 with
      | some j0 =>
        let rec findDot (j : Nat) : Option Nat :=
          if _ : j < cs.size then
            if cs[j]! == '.' then some j else findDot (j + 1)
          else none
        termination_by cs.size - j
        match findDot j0 with
        | some jDot =>
          let rec skipWs (k : Nat) : Nat :=
            if _ : k < cs.size then if isWs cs[k]! then skipWs (k + 1) else k else k
          termination_by cs.size - k
          let k1 := skipWs (jDot + 1)
          if k1 > jDot + 1 then
            match tails.findSome? (fun t => if matchLitAt cs k1 t true && hasWordBoundaryAfter cs (k1 + t.size) then some (k1 + t.size) else none) with
            | some jEnd => go (max jEnd (i + 1)) (sliceStr cs i jEnd :: acc)
            | none => go (i + 1) acc
          else go (i + 1) acc
        | none => go (i + 1) acc
      | none =>
        -- Branch 2: ,\s+no \w+ing\.
        if cs[i]! == ',' then
          let rec skipWs2 (k : Nat) : Nat :=
            if _ : k < cs.size then if isWs cs[k]! then skipWs2 (k + 1) else k else k
          termination_by cs.size - k
          let k1 := skipWs2 (i + 1)
          if k1 > i + 1 && matchLitAt cs k1 #['n','o',' '] true then
            let k2 := k1 + 3
            let rec scanW (k : Nat) : Nat :=
              if _ : k < cs.size then if isWordChar cs[k]! then scanW (k + 1) else k else k
            termination_by cs.size - k
            let k3 := scanW k2
            let w := strToLower (sliceStr cs k2 k3)
            if w.length >= 4 && w.endsWith "ing" && k3 < cs.size && cs[k3]! == '.' then
              go (max (k3 + 1) (i + 1)) (sliceStr cs i (k3 + 1) :: acc)
            else go (i + 1) acc
          else go (i + 1) acc
        else go (i + 1) acc
    else acc.reverse
  termination_by cs.size - i
  go 0 []

/-- AS4 extra branch: `(?:^|[.!?]\s+)(?:Honestly\?|Look[,.]\s)` -/
private def detectAS4 (flat : String) : List String :=
  let phrases := [
    "let's dive in", "let's dive into", "let's explore", "let's break this down", "let's break it down",
    "here's what you need to know", "without further ado", "here's the thing", "the thing is,",
    "let's be honest", "real talk", "now let's look at"
  ]
  let h1 := findWordPats flat phrases true
  -- Check sentence-start Honestly? / Look, / Look.
  let cs := flat.toList.toArray
  let isSentStart (i : Nat) : Bool :=
    if i == 0 then true
    else
      let rec backWs (j : Nat) : Option Nat :=
        match j with
        | 0 => none
        | j' + 1 => if isWs cs[j']! then backWs j' else some j'
      match backWs i with
      | some p => p < i - 0 && isWs cs[i - 1]! && (cs[p]! == '.' || cs[p]! == '!' || cs[p]! == '?')
      | none => false
  let rec go (i : Nat) (acc : List String) : List String :=
    if _ : i < cs.size then
      if isSentStart i then
        if matchLitAt cs i "Honestly?".toList.toArray false then
          go (max (i + 9) (i + 1)) ("Honestly?" :: acc)
        else if matchLitAt cs i "Look".toList.toArray false && i + 5 < cs.size &&
                (cs[i + 4]! == ',' || cs[i + 4]! == '.') && isWs cs[i + 5]! then
          go (max (i + 6) (i + 1)) (sliceStr cs i (i + 6) :: acc)
        else go (i + 1) acc
      else go (i + 1) acc
    else acc.reverse
  termination_by cs.size - i
  h1 ++ go 0 []

/-- AS10: `\b(?:is|are|was|were|be|been)\s+(?:high-quality|well-\w+|long-term|short-term|real-time|up-to-date)\b` -/
private def detectAS10 (flat : String) : List String :=
  let auxs := ["is", "are", "was", "were", "be", "been"]
  let adjs := ["high-quality", "well-*", "long-term", "short-term", "real-time", "up-to-date"]
  let pats := auxs.foldl (fun acc a => acc ++ adjs.map (fun adj => s!"{a} {adj}")) []
  findWordPats flat pats true

/-- AS14: `→|(?<![-=<])(?:->|=>)(?!>)` -/
private def detectAS14 (flat : String) : List String :=
  let cs := flat.toList.toArray
  let rec go (i : Nat) (acc : List String) : List String :=
    if _ : i < cs.size then
      if cs[i]! == '→' then go (i + 1) ("→" :: acc)
      else if i + 1 < cs.size && ((cs[i]! == '-' && cs[i + 1]! == '>') || (cs[i]! == '=' && cs[i + 1]! == '>')) then
        let prevBad := i > 0 && (let p := cs[i - 1]!; p == '-' || p == '=' || p == '<')
        let nextBad := i + 2 < cs.size && cs[i + 2]! == '>'
        if !prevBad && !nextBad then
          go (max (i + 2) (i + 1)) (sliceStr cs i (i + 2) :: acc)
        else go (i + 1) acc
      else go (i + 1) acc
    else acc.reverse
  termination_by cs.size - i
  go 0 []

/-- AS18: `,\s+(?:highlighting|underscoring|emphasi[sz]ing|ensuring|reflecting|symboli[sz]ing|contributing to|cultivating|fostering|encompassing|showcasing)\b` -/
private def detectAS18 (flat : String) : List String :=
  let words := [
    "highlighting", "underscoring", "emphasizing", "emphasising", "ensuring", "reflecting",
    "symbolizing", "symbolising", "contributing to", "cultivating", "fostering", "encompassing", "showcasing"
  ].map (·.toList.toArray)
  let cs := flat.toList.toArray
  let rec go (i : Nat) (acc : List String) : List String :=
    if _ : i < cs.size then
      if cs[i]! == ',' then
        let rec skipWs (k : Nat) : Nat :=
          if _ : k < cs.size then if isWs cs[k]! then skipWs (k + 1) else k else k
        termination_by cs.size - k
        let k1 := skipWs (i + 1)
        if k1 > i + 1 then
          match words.findSome? (fun w => if matchLitAt cs k1 w true && hasWordBoundaryAfter cs (k1 + w.size) then some (k1 + w.size) else none) with
          | some jEnd => go (max jEnd (i + 1)) (sliceStr cs i jEnd :: acc)
          | none => go (i + 1) acc
        else go (i + 1) acc
      else go (i + 1) acc
    else acc.reverse
  termination_by cs.size - i
  go 0 []

/-- AS35: model markup or placeholders (raw scope). -/
private def detectAS35 (raw : String) : List String :=
  let lits := [
    "contentReference[", "oaicite", "oai_citation", "grok_card", "attributableIndex",
    "[Your Name]", "[Company Name]"
  ]
  let h1 := findSubstrPats raw lits false
  let cs := raw.toList.toArray
  let rec go (i : Nat) (acc : List String) : List String :=
    if _ : i < cs.size then
      -- turn0search\d
      if matchLitAt cs i "turn0search".toList.toArray false && i + 11 < cs.size && isAsciiDigit cs[i + 11]! then
        go (max (i + 12) (i + 1)) (sliceStr cs i (i + 12) :: acc)
      -- \[cite: ?\d+\]
      else if matchLitAt cs i "[cite:".toList.toArray false then
        let k0 := if i + 6 < cs.size && cs[i + 6]! == ' ' then i + 7 else i + 6
        let rec scanD (k : Nat) : Nat :=
          if _ : k < cs.size then if isAsciiDigit cs[k]! then scanD (k + 1) else k else k
        termination_by cs.size - k
        let k1 := scanD k0
        if k1 > k0 && k1 < cs.size && cs[k1]! == ']' then
          go (max (k1 + 1) (i + 1)) (sliceStr cs i (k1 + 1) :: acc)
        else go (i + 1) acc
      -- \[span_\d+\]
      else if matchLitAt cs i "[span_".toList.toArray false then
        let rec scanD2 (k : Nat) : Nat :=
          if _ : k < cs.size then if isAsciiDigit cs[k]! then scanD2 (k + 1) else k else k
        termination_by cs.size - k
        let k1 := scanD2 (i + 6)
        if k1 > i + 6 && k1 < cs.size && cs[k1]! == ']' then
          go (max (k1 + 1) (i + 1)) (sliceStr cs i (k1 + 1) :: acc)
        else go (i + 1) acc
      -- \[Insert [^\]]+\]
      else if matchLitAt cs i "[Insert ".toList.toArray false then
        let rec findR (k : Nat) : Option Nat :=
          if _ : k < cs.size then if cs[k]! == ']' then some k else findR (k + 1) else none
        termination_by cs.size - k
        match findR (i + 8) with
        | some k1 => if k1 > i + 8 then go (max (k1 + 1) (i + 1)) (sliceStr cs i (k1 + 1) :: acc) else go (i + 1) acc
        | none => go (i + 1) acc
      -- INSERT_[A-Z_]+
      else if matchLitAt cs i "INSERT_".toList.toArray false then
        let rec scanU (k : Nat) : Nat :=
          if _ : k < cs.size then if isAsciiUpper cs[k]! || cs[k]! == '_' then scanU (k + 1) else k else k
        termination_by cs.size - k
        let k1 := scanU (i + 7)
        if k1 > i + 7 then go (max k1 (i + 1)) (sliceStr cs i k1 :: acc)
        else go (i + 1) acc
      else go (i + 1) acc
    else acc.reverse
  termination_by cs.size - i
  h1 ++ go 0 []

/-- AS41: IPv4 / CIDR, IPv6, MAC addresses (raw scope). -/
private def detectAS41 (raw : String) : List String :=
  let cs := raw.toList.toArray
  let scanDigitsMax (i : Nat) (maxD : Nat) : Nat :=
    let rec sd (j : Nat) (cnt : Nat) : Nat :=
      if _ : j < cs.size then
        if cnt < maxD && isAsciiDigit cs[j]! then sd (j + 1) (cnt + 1) else j
      else j
    termination_by cs.size - j
    sd i 0
  let scanHexMax (i : Nat) (maxH : Nat) : Nat :=
    let rec sh (j : Nat) (cnt : Nat) : Nat :=
      if _ : j < cs.size then
        if cnt < maxH && isAsciiHex cs[j]! then sh (j + 1) (cnt + 1) else j
      else j
    termination_by cs.size - j
    sh i 0
  let rec go (i : Nat) (acc : List String) : List String :=
    if _ : i < cs.size then
      -- 1. IPv4: \b(?:\d{1,3}\.){3}\d{1,3}(?:/\d{1,2})?\b
      let tryIpv4 : Option Nat :=
        if hasWordBoundaryBefore cs i && isAsciiDigit cs[i]! then
          let j1 := scanDigitsMax i 3
          if j1 < cs.size && cs[j1]! == '.' && j1 + 1 < cs.size && isAsciiDigit cs[j1 + 1]! then
            let j2 := scanDigitsMax (j1 + 1) 3
            if j2 < cs.size && cs[j2]! == '.' && j2 + 1 < cs.size && isAsciiDigit cs[j2 + 1]! then
              let j3 := scanDigitsMax (j2 + 1) 3
              if j3 < cs.size && cs[j3]! == '.' && j3 + 1 < cs.size && isAsciiDigit cs[j3 + 1]! then
                let j4 := scanDigitsMax (j3 + 1) 3
                let j5 :=
                  if j4 + 1 < cs.size && cs[j4]! == '/' && isAsciiDigit cs[j4 + 1]! then
                    scanDigitsMax (j4 + 1) 2
                  else j4
                if hasWordBoundaryAfter cs j5 then some j5 else none
              else none
            else none
          else none
        else none
      match tryIpv4 with
      | some jEnd => go (max jEnd (i + 1)) (sliceStr cs i jEnd :: acc)
      | none =>
        -- 2. MAC: \b(?:[0-9A-Fa-f]{2}:){5}[0-9A-Fa-f]{2}\b
        let tryMac : Option Nat :=
          if hasWordBoundaryBefore cs i && i + 17 ≤ cs.size then
            let ok :=
              isAsciiHex cs[i]! && isAsciiHex cs[i+1]! && cs[i+2]! == ':' &&
              isAsciiHex cs[i+3]! && isAsciiHex cs[i+4]! && cs[i+5]! == ':' &&
              isAsciiHex cs[i+6]! && isAsciiHex cs[i+7]! && cs[i+8]! == ':' &&
              isAsciiHex cs[i+9]! && isAsciiHex cs[i+10]! && cs[i+11]! == ':' &&
              isAsciiHex cs[i+12]! && isAsciiHex cs[i+13]! && cs[i+14]! == ':' &&
              isAsciiHex cs[i+15]! && isAsciiHex cs[i+16]! &&
              hasWordBoundaryAfter cs (i + 17)
            if ok then some (i + 17) else none
          else none
        match tryMac with
        | some jEnd => go (max jEnd (i + 1)) (sliceStr cs i jEnd :: acc)
        | none =>
          -- 3. IPv6 compressed: (?<![\w:])[0-9A-Fa-f]{0,4}::(?:[0-9A-Fa-f]{1,4}|/\d{1,3})
          let prevOk := i == 0 || (!isWordChar cs[i - 1]! && cs[i - 1]! != ':')
          let jHex := scanHexMax i 4
          if prevOk && jHex + 1 < cs.size && cs[jHex]! == ':' && cs[jHex + 1]! == ':' then
            let k0 := jHex + 2
            let jEnd? :=
              if k0 < cs.size && isAsciiHex cs[k0]! then some (scanHexMax k0 4)
              else if k0 + 1 < cs.size && cs[k0]! == '/' && isAsciiDigit cs[k0 + 1]! then some (scanDigitsMax (k0 + 1) 3)
              else none
            match jEnd? with
            | some jEnd => go (max jEnd (i + 1)) (sliceStr cs i jEnd :: acc)
            | none => go (i + 1) acc
          else
            -- 4. IPv6 full: \b(?:[0-9A-Fa-f]{1,4}:){4,7}[0-9A-Fa-f]{1,4}\b
            if hasWordBoundaryBefore cs i && isAsciiHex cs[i]! then
              let rec scanV6 (j : Nat) (colons : Nat) : Option Nat :=
                if _ : j < cs.size then
                  let jh := scanHexMax j 4
                  if jh > j then
                    if jh < cs.size && cs[jh]! == ':' && colons < 7 then
                      scanV6 (jh + 1) (colons + 1)
                    else if colons >= 4 && hasWordBoundaryAfter cs jh then some jh
                    else none
                  else none
                else none
              termination_by cs.size - j
              match scanV6 i 0 with
              | some jEnd => go (max jEnd (i + 1)) (sliceStr cs i jEnd :: acc)
              | none => go (i + 1) acc
            else go (i + 1) acc
    else acc.reverse
  termination_by cs.size - i
  go 0 []

/-- AS42: `(?:^|[.!?]\s+)(?:This|That|These|Those|It|Its|They|Them|Their)\b` -/
private def detectAS42 (flat : String) : List String :=
  let words := ["This", "That", "These", "Those", "It", "Its", "They", "Them", "Their"].map (·.toList.toArray)
  let cs := flat.toList.toArray
  let isSentStart (i : Nat) : Bool :=
    if i == 0 then true
    else
      let rec backWs (j : Nat) : Option Nat :=
        match j with
        | 0 => none
        | j' + 1 => if isWs cs[j']! then backWs j' else some j'
      match backWs i with
      | some p => isWs cs[i - 1]! && (cs[p]! == '.' || cs[p]! == '!' || cs[p]! == '?')
      | none => false
  let rec go (i : Nat) (acc : List String) : List String :=
    if _ : i < cs.size then
      if isSentStart i then
        match words.findSome? (fun w => if matchLitAt cs i w false && hasWordBoundaryAfter cs (i + w.size) then some (i + w.size) else none) with
        | some jEnd => go (max jEnd (i + 1)) (sliceStr cs i jEnd :: acc)
        | none => go (i + 1) acc
      else go (i + 1) acc
    else acc.reverse
  termination_by cs.size - i
  go 0 []

/-- AS43: `\b(?:Option|Part|Finding|Case|Variant|Plan|Track|Choice)\s+[A-H]\b(?![\w-])` -/
private def detectAS43 (flat : String) : List String :=
  let heads := ["Option", "Part", "Finding", "Case", "Variant", "Plan", "Track", "Choice"].map (·.toList.toArray)
  let cs := flat.toList.toArray
  let rec go (i : Nat) (acc : List String) : List String :=
    if _ : i < cs.size then
      if hasWordBoundaryBefore cs i then
        match heads.findSome? (fun h => if matchLitAt cs i h false && hasWordBoundaryAfter cs (i + h.size) then some (i + h.size) else none) with
        | some j0 =>
          let rec skipWs (k : Nat) : Nat :=
            if _ : k < cs.size then if isWs cs[k]! then skipWs (k + 1) else k else k
          termination_by cs.size - k
          let k1 := skipWs j0
          if k1 > j0 && k1 < cs.size && 'A' ≤ cs[k1]! && cs[k1]! ≤ 'H' then
            let k2 := k1 + 1
            let nextOk := k2 >= cs.size || (!isWordChar cs[k2]! && cs[k2]! != '-')
            if nextOk then go (max k2 (i + 1)) (sliceStr cs i k2 :: acc)
            else go (i + 1) acc
          else go (i + 1) acc
        | none => go (i + 1) acc
      else go (i + 1) acc
    else acc.reverse
  termination_by cs.size - i
  go 0 []

/-- AS45: private writing-framework mnemonics in team text (`raw` scope, `reader == .D`). -/
private def detectAS45 (raw : String) : List String :=
  let phrases := [
    "elevator floor", "architect elevator", "hohpe's elevator", "hohpe elevator", "hohpe floor"
  ]
  let h1 := findWordPats raw phrases true
  let cs := raw.toList.toArray
  let floorColon := "floor:".toList.toArray
  let rec go (i : Nat) (acc : List String) : List String :=
    if _ : i < cs.size then
      if hasWordBoundaryBefore cs i && matchLitAt cs i floorColon true then
        go (max (i + 6) (i + 1)) (sliceStr cs i (i + 6) :: acc)
      else go (i + 1) acc
    else acc.reverse
  termination_by cs.size - i
  h1 ++ go 0 []

-- ============================================================================
-- Rule runner (41 rules matching score.py SLOP_RULES + AS45)
-- ============================================================================

private structure SlopRuleSpec where
  id          : String
  name        : String
  status      : Verdict
  readers     : List Reader
  minHits     : Nat := 1
  warnBelow   : Bool := false
  softReaders : List Reader := []
  run         : String → String → List String → List String → List String

private def bcd : List Reader := [.B, .C, .D]
private def bd : List Reader := [.B, .D]
private def cd : List Reader := [.C, .D]
private def bcde : List Reader := [.B, .C, .D, .E]

private def slopRules : List SlopRuleSpec := [
  -- A. Staging instead of stating
  ⟨"AS1", "no split or clipped contrast", .FAIL, bcd, 1, false, [],
    fun _ flat _ _ => detectAS1 flat⟩,
  ⟨"AS2", "no one-line closers", .FAIL, bcd, 1, false, [],
    fun _ flat _ _ => findWordPats flat [
      "that is the real win", "that's the real win", "that distinction matters", "read that again",
      "let that sink in", "the message was clear", "this shows the importance of", "and that changes everything"
    ] true⟩,
  ⟨"AS2", "no dotted emphasis", .FAIL, bcd, 1, false, [],
    fun raw _ _ _ => detectDotted raw⟩,
  ⟨"AS3", "no sayings that sound deep", .FAIL, bcd, 1, false, [],
    fun _ flat _ _ =>
      findWordPats flat [
        "the real question is", "at its core", "what really matters", "the heart of the matter",
        "the deeper issue", "is the language of", "is the currency of"
      ] true ++
      findSubstrPats flat ["fundamentally,", "in reality,"] true⟩,
  ⟨"AS4", "no staged run-ups", .FAIL, bcd, 1, false, [],
    fun _ flat _ _ => detectAS4 flat⟩,
  ⟨"AS5", "no arguing with no one", .FAIL, bcd, 1, false, [],
    fun _ flat _ _ =>
      findWordPats flat [
        "i'm not saying", "im not saying", "i am not saying", "don't get me wrong",
        "this is not to say", "one might be tempted", "a tempting approach would be",
        "you might think", "it would be easy to just", "some might say"
      ] true ++
      findSubstrPats flat ["to be clear,"] true⟩,
  -- B. Rhythm by rule
  ⟨"AS6", "few forced triads [soft]", .WARN, bd, 1, false, [],
    fun _ _ us _ => detectTriads us⟩,
  ⟨"AS7", "no three openings in a row [soft]", .WARN, bcd, 1, false, [],
    fun _ _ us _ => detectRepeatedOpeners us⟩,
  ⟨"AS8", "no spaced en dashes or double hyphens", .FAIL, bcd, 1, false, [],
    fun _ flat _ _ => findSubstrPats flat [" -- ", " – "] false⟩,
  ⟨"AS10", "no hyphen after the noun [soft]", .WARN, bcd, 1, false, [],
    fun _ flat _ _ => detectAS10 flat⟩,
  ⟨"AS11", "name the actor, not 'is done by' [soft]", .WARN, bcd, 1, false, [],
    fun _ _ us _ => detectPassive us⟩,
  ⟨"AS12", "measured delta, not adverb props [soft]", .WARN, bcd, 2, false, [],
    fun _ flat _ _ => findWordPats flat [
      "significantly", "dramatically", "greatly", "incredibly", "extremely",
      "truly", "highly", "seamlessly", "vastly", "tremendously"
    ] true⟩,
  ⟨"AS14", "spell out arrows for human readers", .FAIL, bcd, 1, false, [],
    fun _ flat _ _ => detectAS14 flat⟩,
  -- C. Inflation and borrowed authority
  ⟨"AS15", "no stock AI words", .FAIL, bcd, 1, false, [],
    fun _ flat _ _ => findWordPats flat [
      "delv*", "tapestry", "testament", "showcas*", "underscor*", "pivotal", "vibrant",
      "garner*", "bolster*", "meticulous*", "intricate", "intricacies", "interplay", "enduring", "deep dive"
    ] true⟩,
  ⟨"AS15", "few soft AI words (additionally, crucial, enhance...)", .FAIL, bcd, 2, true, [],
    fun _ flat _ _ => findWordPats flat [
      "additionally", "crucial", "enhanc*", "landscape", "highlight", "highlights",
      "highlighted", "highlighting", "valuable", "quietly"
    ] true⟩,
  ⟨"AS16", "no inflated significance or send-off", .FAIL, bcd, 1, false, [],
    fun _ flat _ _ => findWordPats flat [
      "stands as a testament", "a pivotal moment", "a crucial moment", "a key moment",
      "play a key role", "play a crucial role", "play a vital role", "play a pivotal role",
      "plays a key role", "plays a crucial role", "plays a vital role", "plays a pivotal role",
      "play an key role", "play an crucial role", "play an vital role", "play an pivotal role",
      "plays an key role", "plays an crucial role", "plays an vital role", "plays an pivotal role",
      "marking a pivotal", "marking a key", "marking a significant",
      "reflects a broader", "enduring legacy", "lasting legacy", "setting the stage for",
      "evolving landscape", "indelible mark", "the future looks bright",
      "exciting times ahead", "exciting times lie ahead", "a step in the right direction",
      "continues to thrive", "in today's fast-paced"
    ] true⟩,
  ⟨"AS17", "name the relationship [soft]", .WARN, bcd, 1, false, [],
    fun _ flat _ _ => findWordPats flat ["associated with", "in connection with", "linked to", "tied to"] true⟩,
  ⟨"AS18", "no -ing riders", .FAIL, bcd, 1, false, [],
    fun _ flat _ _ => detectAS18 flat⟩,
  ⟨"AS19", "no sales language", .FAIL, bcd, 1, false, [],
    fun _ flat _ _ => findWordPats flat [
      "nestled", "in the heart of", "breathtaking", "must-visit", "stunning", "renowned",
      "groundbreaking", "diverse array", "world-class", "state-of-the-art",
      "rich history", "rich heritage", "rich culture", "rich cultural", "commitment to"
    ] true⟩,
  ⟨"AS20", "no unnamed authority", .FAIL, bcd, 1, false, [],
    fun _ _ us _ => detectBorrowedAuthority us⟩,
  ⟨"AS21", "say is and has", .FAIL, bcd, 1, false, [],
    fun _ flat _ _ => findWordPats flat ["serves as", "stands as", "functions as", "boasts"] true⟩,
  ⟨"AS22", "no filler phrases", .FAIL, bcd, 1, false, [],
    fun _ flat _ _ => findWordPats flat [
      "in order to", "due to the fact that", "it is important to note", "it's worth noting",
      "its worth noting", "it is worth noting", "it should be noted", "needless to say",
      "at the end of the day", "numerous", "in the event that"
    ] true⟩,
  ⟨"AS23", "no stacked metaphor nouns", .FAIL, bcd, 2, true, [],
    fun _ flat _ _ => findWordPats flat [
      "substrate", "bedrock", "north star", "flywheel", "nexus", "locus", "vantage point",
      "paradigm", "modality", "endgame", "gold-plating", "linchpin", "cornerstone"
    ] true⟩,
  ⟨"AS26", "no false ranges [soft]", .WARN, bcd, 1, false, [],
    fun _ flat _ _ => findWordPats flat ["ranging from", "everything in between"] true⟩,
  -- D. Formatting by rule
  ⟨"AS27", "no bold-label lists", .FAIL, bcd, 1, false, [.B],
    fun raw _ _ _ => detectInlineHeaders raw⟩,
  ⟨"AS28", "sentence-case headings", .FAIL, bcd, 1, false, [],
    fun _ _ _ heads => detectTitleCase heads⟩,
  ⟨"AS28", "no emoji as formatting", .FAIL, bcd, 1, false, [],
    fun raw _ _ heads => detectEmojiFormatting raw heads⟩,
  ⟨"AS29", "straight quotes [soft]", .WARN, bcd, 1, false, [],
    fun raw _ _ _ => findSubstrPats raw ["“", "”"] false⟩,
  ⟨"AS30", "no skipped heading levels [soft]", .WARN, bcd, 1, false, [],
    fun raw _ _ _ => detectHeadingSkips raw⟩,
  -- E. Leftovers from the chat and the draft
  ⟨"AS31", "no chatbot residue or flattery", .FAIL, bcd, 1, false, [],
    fun raw _ _ _ => findSubstrPats raw [
      "i hope this helps", "of course!", "certainly!", "great question",
      "you're absolutely right", "youre absolutely right", "you are absolutely right",
      "would you like me to", "should i continue",
      "let me know if you have", "let me know if you need", "let me know if you want", "let me know if you would",
      "i'd be happy to", "id be happy to", "happy to help", "found the smoking gun",
      "here is a overview", "here is an overview", "here is a summary", "here is an summary",
      "here is a breakdown", "here is an breakdown"
    ] true⟩,
  ⟨"AS32", "no knowledge-limit disclaimers", .FAIL, bcd, 1, false, [],
    fun _ flat _ _ => findSubstrPats flat [
      "as of my last", "up to my last", "my training cutoff", "my training cut-off",
      "my knowledge cutoff", "my knowledge cut-off",
      "while specific details are limited", "while specific details are scarce",
      "based on available information", "based on the available information",
      "not widely documented", "not extensively documented", "not publicly documented",
      "it is believed that", "maintains a low profile", "not publicly available"
    ] true⟩,
  ⟨"AS33", "no heading echoed by a one-line opener", .FAIL, bcd, 1, false, [],
    fun raw _ _ _ => detectHeadingEcho raw⟩,
  ⟨"AS34", "write about the subject, not the document", .FAIL, bcd, 1, false, [],
    fun _ flat _ _ => findSubstrPats flat [
      "was added to replace", "the previous approach", "the previous version", "the previous implementation",
      "flagged rather than guessed", "the table below", "the list below", "the diagram below", "the section below",
      "this section is organized", "this section is organised", "this section covers",
      "this section describes", "this section explains",
      "in this document we will", "in this document, we will", "in this document i will", "in this document, i will",
      "in this post we will", "in this post, we will", "in this post i will", "in this post, i will",
      "in this article we will", "in this article, we will", "in this article i will", "in this article, i will",
      "in this section we will", "in this section, we will", "in this section i will", "in this section, i will",
      "this document will"
    ] true⟩,
  ⟨"AS35", "no model markup or placeholders", .FAIL, bcde, 1, false, [],
    fun raw _ _ _ => detectAS35 raw⟩,
  -- G. Borrowed surface and overreach
  ⟨"AS37", "no teaser headings or openers (D: allowed in a chosen read if the first screen pays it)", .FAIL, bcd, 1, false, [.D],
    fun _ _ us heads => detectTeaser us heads⟩,
  ⟨"AS39", "no status without evidence [heuristic]", .WARN, bcd, 1, false, [],
    fun _ _ us _ => detectUnbackedStatus us⟩,
  -- F. Writing for the wrong reader
  ⟨"AS41", "logical names, not raw network identifiers (engineer-in-code, team readers)", .FAIL, cd, 1, false, [],
    fun raw _ _ _ => detectAS41 raw⟩,
  ⟨"AS42", "repeat the name, not a pointer word, at a sentence start [soft]", .WARN, bcd, 1, false, [],
    fun _ flat _ _ => detectAS42 flat⟩,
  ⟨"AS43", "mnemonic names, not letter labels", .FAIL, bcd, 1, false, [],
    fun _ flat _ _ => detectAS43 flat⟩,
  ⟨"AS44", "real component names, not nicknames [soft]", .WARN, cd, 1, false, [],
    fun _ flat _ _ => findWordPats flat ["the ledger", "the host", "the backend", "the upstream"] true⟩,
  ⟨"AS45", "no private writing-framework mnemonics in team text (elevator floor)", .FAIL, [.D], 1, false, [],
    fun raw _ _ _ => detectAS45 raw⟩
]

def scoreSlop (text : String) (reader : Reader) (us : List String) (heads : List String) : List CheckResult :=
  let flat := String.intercalate " " (us.map prose)
  slopRules.filterMap fun rule =>
    if !rule.readers.contains reader then none
    else
      let found := rule.run text flat us heads
      let distinct := dedupSorted (found.map (fun f => strToLower (trimStr f)))
      let count := if rule.minHits > 1 then distinct.length else found.length
      let status : Verdict :=
        if count >= rule.minHits then
          demoteIfSoft rule.status (rule.softReaders.contains reader)
        else if !found.isEmpty && rule.warnBelow then
          .WARN
        else
          .PASS
      some ⟨status, s!"{rule.name} [{rule.id}]", String.intercalate ", " (distinct.take 5)⟩

end WThomas.Slop
