import WThomas.Core
import WThomas.Spec
import WThomas.Scan
import WThomas.Tokenizer

namespace WThomas.Baseline

open WThomas
open WThomas.Spec
open WThomas.ExactMath
open WThomas.Scan
open WThomas.Tokenizer

private def bridgeOpeners : List String := [
  "so", "but", "still", "honestly", "that said", "here's", "now", "well", "anyway",
  "good thing", "the point is", "i mean", "i think"
]

private def startsWithWordListCI (s : String) (pats : List String) : Bool :=
  let cs := s.toList.toArray
  pats.any fun p =>
    let ls := p.toList.toArray
    matchLitAt cs 0 ls true && hasWordBoundaryAfter cs ls.size

private def warmWords : List String := [
  "ngl", "honestly", "surprised", "good thing", "glad", "thanks", "great", "nice"
]

private def hasWarmth (s : String) : Bool :=
  !(findWordPats s warmWords true).isEmpty ||
  s.toList.any (fun c => c == '😄' || c == '🙂' || c == '😉')

private def startsWithToolSubject (s : String) : Bool :=
  let cs := s.toList.toArray
  if cs.size < 3 || cs[0]! != '`' then false
  else
    let rec findTick (i : Nat) : Bool :=
      if h : i < cs.size then
        if cs[i] == '`' then i > 1 else findTick (i + 1)
      else false
    termination_by cs.size - i
    findTick 1

private def hasGrocery (text : String) : Bool :=
  let verbs := ["read", "ran", "checked", "opened", "loaded", "searched", "looked at"]
  (splitLines text).any fun raw =>
    let ln := trimStr raw
    if ln.startsWith "-" || ln.startsWith "*" then
      let rest := trimStr (String.ofList (ln.toList.drop 1))
      let cs := rest.toList.toArray
      if matchLitAt cs 0 #['i', ' '] true then
        verbs.any fun v =>
          let vs := v.toList.toArray
          matchLitAt cs 2 vs true && hasWordBoundaryAfter cs (2 + vs.size)
      else false
    else false

private def hasRecovery (text : String) : Bool :=
  let pats := ["retry", "then run", "check the", "check that", "check your", "install",
               "rerun", "re-run", "fix by", "to recover"]
  !(findWordPats text pats true).isEmpty ||
  !(findSubstrPats text ["set "] true).isEmpty &&
    (let cs := text.toList.toArray
     let rec go (i : Nat) : Bool :=
       if h : i + 4 ≤ cs.size then
         if hasWordBoundaryBefore cs i && matchLitAt cs i #['s','e','t',' '] true then true
         else go (i + 1)
       else false
     termination_by cs.size - i
     go 0)

private def hasNoteLabel (text : String) : Bool :=
  (splitLines text).any fun ln =>
    let cs := ln.toList.toArray
    let n := cs.size
    let rec go (i : Nat) : Bool :=
      if h : i < n then
        if cs[i] == '#' then
          let rec skipWs (j : Nat) : Nat :=
            if hj : j < n then if isWs cs[j] then skipWs (j + 1) else j else j
          termination_by cs.size - j
          let j1 := skipWs (i + 1)
          if matchLitAt cs j1 #['N','o','t','e',' '] false then
            let rec scanW (k : Nat) : Nat :=
              if hk : k < n then if isWordChar cs[k] then scanW (k + 1) else k else k
            termination_by cs.size - k
            let k1 := scanW (j1 + 5)
            if k1 > j1 + 5 && k1 < n && cs[k1]! == ':' then true
            else go (i + 1)
          else go (i + 1)
        else go (i + 1)
      else false
    termination_by cs.size - i
    go 0

private def fillerWords : List String := [
  "utilize", "utilizes", "utilized", "utilizing", "utilization",
  "utilise", "utilises", "utilised", "utilising", "utilisation",
  "leverage", "leverages", "leveraged", "leveraging",
  "robust", "seamless", "seamlessly",
  "delve", "delves", "delved", "delving",
  "facilitate", "facilitates", "facilitated", "facilitating",
  "streamline", "streamlines", "streamlined", "streamlining",
  "empower", "empowers", "empowered", "empowering",
  "cutting-edge", "game-changer", "best-in-class",
  "synergy", "synergies", "plethora", "myriad",
  "commence", "commences", "commenced", "commencing",
  "pursuant", "aforementioned", "at this juncture", "herein", "henceforth"
]

private def hedgeWords : List String := [
  "might", "may", "could", "perhaps", "possibly", "probably", "likely", "somewhat",
  "arguably", "seemingly", "seem", "seems", "appear to", "appears to",
  "potentially", "conceivably", "presumably", "sort of", "kind of"
]

private def isNotButStop (c : Char) : Bool :=
  c == '.' || c == ';' || c == ':' || c == '!' || c == '?' || c == '\n'

/-- Count matches of the 3 `NOT_BUT` patterns in `flat`. -/
private def countNotBut (flat : String) : Nat :=
  let cs := flat.toList.toArray
  -- Pattern 1: \bnot\b[^.;:!?\n]{1,60}?\bbut\b
  let rec countP1 (i : Nat) (acc : Nat) : Nat :=
    if _ : i < cs.size ∧ i + 3 ≤ cs.size then
      if hasWordBoundaryBefore cs i && matchLitAt cs i #['n','o','t'] true && hasWordBoundaryAfter cs (i + 3) then
        let start := i + 3
        let limit := min cs.size (start + 60)
        let rec scanBut (j : Nat) : Option Nat :=
          if _ : j < cs.size ∧ j + 3 ≤ cs.size then
            if j > start && j ≤ limit && hasWordBoundaryBefore cs j && matchLitAt cs j #['b','u','t'] true && hasWordBoundaryAfter cs (j + 3) then
              some (j + 3)
            else if j < limit && !isNotButStop cs[j]! then
              scanBut (j + 1)
            else none
          else none
        termination_by cs.size - j
        match scanBut start with
        | some next => countP1 (max next (i + 1)) (acc + 1)
        | none => countP1 (i + 1) acc
      else countP1 (i + 1) acc
    else acc
  termination_by cs.size - i
  -- Pattern 2: \b(?:isn't|is not|aren't|are not|wasn't)\b[^.;:!?\n]{1,50}?[,;:]\s*(?:it's|it is|they're|this is)\b
  let p2Heads := ["isn't", "is not", "aren't", "are not", "wasn't"].map (·.toList.toArray)
  let p2Tails := ["it's", "it is", "they're", "this is"].map (·.toList.toArray)
  let rec countP2 (i : Nat) (acc : Nat) : Nat :=
    if _ : i < cs.size then
      let headMatch :=
        if hasWordBoundaryBefore cs i then
          p2Heads.findSome? fun h =>
            if matchLitAt cs i h true && hasWordBoundaryAfter cs (i + h.size) then some (i + h.size) else none
        else none
      match headMatch with
      | some start =>
        let limit := min cs.size (start + 50)
        let rec scanPunct (j : Nat) : Option Nat :=
          if _ : j < cs.size then
            if j > start && j ≤ limit && (cs[j]! == ',' || cs[j]! == ';' || cs[j]! == ':') then
              let rec skipWs (k : Nat) : Nat :=
                if _ : k < cs.size then if isWs cs[k]! then skipWs (k + 1) else k else k
              termination_by cs.size - k
              let k1 := skipWs (j + 1)
              match p2Tails.findSome? (fun t =>
                if matchLitAt cs k1 t true && hasWordBoundaryAfter cs (k1 + t.size) then some (k1 + t.size) else none) with
              | some next => some next
              | none => if j < limit && !isNotButStop cs[j]! then scanPunct (j + 1) else none
            else if j < limit && !isNotButStop cs[j]! then scanPunct (j + 1)
            else none
          else none
        termination_by cs.size - j
        match scanPunct start with
        | some next => countP2 (max next (i + 1)) (acc + 1)
        | none => countP2 (i + 1) acc
      | none => countP2 (i + 1) acc
    else acc
  termination_by cs.size - i
  -- Pattern 3: \b(?:it'?s|it is|this is|that'?s|that is) not\b[^.\n]{1,60}\.\s+(?:it'?s|it is|this is|that'?s|that is)\b
  let p3Heads := ["it's not", "its not", "it is not", "this is not", "that's not", "thats not", "that is not"].map (·.toList.toArray)
  let p3Tails := ["it's", "its", "it is", "this is", "that's", "thats", "that is"].map (·.toList.toArray)
  let rec countP3 (i : Nat) (acc : Nat) : Nat :=
    if _ : i < cs.size then
      let headMatch :=
        if hasWordBoundaryBefore cs i then
          p3Heads.findSome? fun h =>
            if matchLitAt cs i h true && hasWordBoundaryAfter cs (i + h.size) then some (i + h.size) else none
        else none
      match headMatch with
      | some start =>
        let limit := min cs.size (start + 60)
        let rec scanDot (j : Nat) : Option Nat :=
          if _ : j < cs.size then
            if j > start && j ≤ limit && cs[j]! == '.' && j + 1 < cs.size && isWs cs[j + 1]! then
              let rec skipWs (k : Nat) : Nat :=
                if _ : k < cs.size then if isWs cs[k]! then skipWs (k + 1) else k else k
              termination_by cs.size - k
              let k1 := skipWs (j + 1)
              match p3Tails.findSome? (fun t =>
                if matchLitAt cs k1 t true && hasWordBoundaryAfter cs (k1 + t.size) then some (k1 + t.size) else none) with
              | some next => some next
              | none => none
            else if j < limit && cs[j]! != '.' && cs[j]! != '\n' then scanDot (j + 1)
            else none
          else none
        termination_by cs.size - j
        match scanDot start with
        | some next => countP3 (max next (i + 1)) (acc + 1)
        | none => countP3 (i + 1) acc
      | none => countP3 (i + 1) acc
    else acc
  termination_by cs.size - i
  countP1 0 0 + countP2 0 0 + countP3 0 0

private def countAlphaApostropheWords (s : String) : Nat :=
  let cs := s.toList.toArray
  let n := cs.size
  let isA (c : Char) : Bool := isAsciiAlpha c || c == '\''
  let rec go (i : Nat) (inW : Bool) (acc : Nat) : Nat :=
    if hi : i < n then
      if isA cs[i] then
        go (i + 1) true (if inW then acc else acc + 1)
      else go (i + 1) false acc
    else acc
  termination_by cs.size - i
  go 0 false 0

private def isSloganHeading (h : String) : Bool :=
  let low := strToLower h
  let starts := ["less is more", "the power of", "the art of", "the magic of", "the beauty of",
                 "the joy of", "it's not ", "its not ", "it's all ", "its all "]
  if starts.any (fun p => low.startsWith p) then true
  else if low.startsWith "beyond" && (low.length == 6 || !isWordChar (low.toList[6]!)) then true
  else if low.startsWith "why " && containsSubstr low " matters" then true
  else if low.startsWith "not" && (low.length == 3 || !isWordChar (low.toList[3]!)) &&
          !(findWordPats low ["but"] true).isEmpty then true
  else if containsSubstr low ", not " then
    let parts := low.splitOn ", not "
    match parts with
    | _ :: rest :: _ => match rest.toList.head? with | some c => isWordChar c | none => false
    | _ => false
  else if h.endsWith "." || h.endsWith "!" then true
  else false

private def profanityWords : List String := [
  "fuck*", "shit*", "damn", "crap", "wtf", "hell", "suck", "sucks", "bullshit"
]

private def slangWords : List String := [
  "ngl", "lol", "lul", "lmao", "bro", "tbh", "lowkey", "wtf", "yeet", "gonna", "wanna",
  "kinda", "sorta", "sus", "fr fr", "skill issue", "cope", "hot take", "spicy take",
  "unhinged", "cursed"
]

private def shoutWords : List String := [
  "NEVER", "ALWAYS", "WRONG", "STOP", "DONT", "PLEASE", "REALLY", "HUGE", "EXTREMELY",
  "TERRIBLE", "AWFUL", "GARBAGE", "BROKEN", "NOTHING", "EVERYTHING", "EVERY", "ONLY",
  "INSANE", "LITERALLY"
]

private def rantWords : List String := [
  "garbage", "trash", "dumpster fire", "braindead", "idiotic", "stupid", "crappy",
  "shitshow", "sh*tshow", "clown", "clowns", "clownery"
]

private def blameWords : List String := [
  "forgot to", "careless", "carelessly", "lazy", "incompetent", "sloppy",
  "should have known", "didn't bother", "didnt bother", "dropped the ball", "cut corners"
]

private def optionWords : List String := [
  "configurable", "pluggable", "future-proof*", "for flexibility", "more flexib*", "extensible"
]

private def decisionWords : List String := [
  "decid*", "decision", "defer*", "until", "choose", "choice"
]

private def cliffOpeners : List String := [
  "background", "introduction", "history", "overview", "preamble", "table of contents"
]

private def hasQuoteInLine (ln : String) : Bool :=
  let cs := ln.toList.toArray
  let rec go (i : Nat) : Bool :=
    if _ : i < cs.size then
      if cs[i]! == '"' || cs[i]! == '“' then
        let rec scan (j : Nat) (cnt : Nat) : Bool :=
          if _ : j < cs.size then
            let c := cs[j]!
            if c == '"' || c == '”' then cnt >= 15
            else if c == '\n' then false
            else scan (j + 1) (cnt + 1)
          else false
        termination_by cs.size - j
        if scan (i + 1) 0 then true else go (i + 1)
      else go (i + 1)
    else false
  termination_by cs.size - i
  go 0

def hasSourceMark (s : String) : Bool :=
  let low := strToLower s
  if containsSubstr low "http://" || containsSubstr low "https://" then true
  else if !(findWordPats s ["via"] true).isEmpty then true
  else if containsSubstr low "source:" then true
  else
    let cs := low.toList.toArray
    let rec go (i : Nat) : Bool :=
      if _ : i < cs.size then
        if hasWordBoundaryBefore cs i &&
           ((matchLitAt cs i #['p','.'] false &&
             ((i + 2 < cs.size && isAsciiDigit cs[i + 2]!) || (i + 3 < cs.size && isWs cs[i + 2]! && isAsciiDigit cs[i + 3]!))) ||
            (matchLitAt cs i #['c','h','.'] false &&
             ((i + 3 < cs.size && isAsciiDigit cs[i + 3]!) || (i + 4 < cs.size && isWs cs[i + 3]! && isAsciiDigit cs[i + 4]!)))) then
          true
        else if cs[i]! == '[' && i + 1 < cs.size && isAsciiDigit cs[i + 1]! then
          let rec scanD (j : Nat) : Bool :=
            if _ : j < cs.size then
              if isAsciiDigit cs[j]! then scanD (j + 1)
              else cs[j]! == ']'
            else false
          termination_by cs.size - j
          if scanD (i + 1) then true else go (i + 1)
        else if cs[i]! == '(' then
          let rec scanNonDig (j : Nat) : Bool :=
            if _ : j < cs.size then
              if isAsciiDigit cs[j]! then
                j + 4 < cs.size && isAsciiDigit cs[j + 1]! && isAsciiDigit cs[j + 2]! &&
                isAsciiDigit cs[j + 3]! && cs[j + 4]! == ')'
              else scanNonDig (j + 1)
            else false
          termination_by cs.size - j
          if scanNonDig (i + 1) then true else go (i + 1)
        else go (i + 1)
      else false
    termination_by cs.size - i
    go 0

private def hasLocalPath (text : String) : Bool :=
  let prefixes := ["/home/", "/Users/", "/workspace/", "/mnt/data/"]
  let cs := text.toList.toArray
  let isBoundary (i : Nat) : Bool :=
    i == 0 || (let c := cs[i - 1]!; isWs c || c == '(' || c == '`' || c == '\'' || c == '"')
  let rec go (i : Nat) : Bool :=
    if _ : i < cs.size then
      if isBoundary i then
        let hitPfx := prefixes.any fun p => matchLitAt cs i p.toList.toArray false
        let hitWin := i + 8 < cs.size && isAsciiUpper cs[i]! && matchLitAt cs (i + 1) ":\\Users\\".toList.toArray false
        if hitPfx || hitWin then true else go (i + 1)
      else go (i + 1)
    else false
  termination_by cs.size - i
  go 0

private def findReferents (flat : String) : List String × Bool :=
  let cs := flat.toList.toArray
  let checkArr := "check ".toList.toArray
  let allowArr := "the allowlist".toList.toArray
  let isDefAfter (j : Nat) : Bool :=
    let rec skipWs (k : Nat) : Nat :=
      if _ : k < cs.size then if isWs cs[k]! then skipWs (k + 1) else k else k
    termination_by cs.size - k
    let k1 := skipWs j
    if k1 < cs.size then
      let c := cs[k1]!
      c == ':' || c == '(' || c == '=' ||
      (matchLitAt cs k1 #['i','s'] true && hasWordBoundaryAfter cs (k1 + 2))
    else false
  let rec go (i : Nat) (refs : List String) (hasDef : Bool) : List String × Bool :=
    if _ : i < cs.size then
      if hasWordBoundaryBefore cs i && matchLitAt cs i checkArr true then
        let j0 := i + 6
        if j0 < cs.size && isAsciiDigit cs[j0]! then
          let rec scanD (k : Nat) : Nat :=
            if _ : k < cs.size then if isAsciiDigit cs[k]! then scanD (k + 1) else k else k
          termination_by cs.size - k
          let j1 := scanD j0
          if hasWordBoundaryAfter cs j1 then
            let tok := strToLower (sliceStr cs i j1)
            go (max j1 (i + 1)) (tok :: refs) (hasDef || isDefAfter j1)
          else go (i + 1) refs hasDef
        else go (i + 1) refs hasDef
      else if hasWordBoundaryBefore cs i && matchLitAt cs i allowArr true && hasWordBoundaryAfter cs (i + allowArr.size) then
        let j1 := i + allowArr.size
        go (max j1 (i + 1)) ("the allowlist" :: refs) (hasDef || isDefAfter j1)
      else go (i + 1) refs hasDef
    else (dedupSorted refs, hasDef)
  termination_by cs.size - i
  go 0 [] false

private def clauseSubordinators : List String := [
  "because", "although", "though", "while", "whereas", "unless", "since",
  "which", "so that", "however", "therefore", "moreover"
]

/-- Count clause joiners on `prose s`: subordinators + `;` + `, and` / `, but` / `, so`. -/
private def countClauseJoiners (s : String) : Nat :=
  let p := prose s
  let subCount := (findWordPats p clauseSubordinators true).length
  let semiCount := countChar p ';'
  let cs := p.toList.toArray
  let coords := ["and", "but", "so"].map (·.toList.toArray)
  let rec scanComma (i : Nat) (acc : Nat) : Nat :=
    if _ : i < cs.size then
      if cs[i]! == ',' then
        let rec skipWs (k : Nat) : Nat :=
          if _ : k < cs.size then if isWs cs[k]! then skipWs (k + 1) else k else k
        termination_by cs.size - k
        let k1 := skipWs (i + 1)
        let matched := coords.any fun w =>
          matchLitAt cs k1 w true && hasWordBoundaryAfter cs (k1 + w.size)
        scanComma (i + 1) (if matched then acc + 1 else acc)
      else scanComma (i + 1) acc
    else acc
  termination_by cs.size - i
  subCount + semiCount + scanComma 0 0

/-- Run all baseline, register (§5), Hohpe (§6.1), diagram, referent, and source/privacy checks. -/
def scoreBaseline (text : String) (reader : Reader) (referents : Bool := true)
    (knownToTeam : List String := defaultKnownToTeam) : List CheckResult :=
  let (allUnits, headings) := units text reader
  let sents := allUnits.filter (fun s => (splitWords s).length >= 4)
  let n := sents.length
  let mk (name : String) (ok : Bool) (detail : String := "") (soft : Bool := false) : CheckResult :=
    ⟨verdictFromBool ok soft, name, detail⟩

  if reader == .E then
    let quotes := (splitLines text).filter fun ln =>
      hasQuoteInLine ln || (trimStr ln).startsWith ">"
    let unsourced := quotes.filter (fun q => !hasSourceMark q)
    [
      mk "E: quotes carry a source on the same line [heuristic]" unsourced.isEmpty s!"{unsourced.length} unsourced",
      mk "E: caveman register allowed; personal journal, never shared" true "no style checks"
    ]
  else Id.run do
    let flat := String.intercalate " " (allUnits.map prose)
    let small := n < 10
    let toolCount := (sents.filter startsWithToolSubject).length
    let longCount := (sents.filter (fun s => (splitWords s).length > 30)).length
    let clauseDenseCount := (sents.filter (fun s => isClauseDense (splitWords s).length (countClauseJoiners s))).length
    let emCount := countChar text '—'
    let filler := dedupSorted ((allUnits.foldl (fun acc s => acc ++ findWordPats (prose s) fillerWords true) []).map strToLower)
    let stacked := allUnits.filter (fun s => (findWordPats (prose s) hedgeWords true).length >= 2)
    let nb := countNotBut flat
    let words := countAlphaApostropheWords flat
    let (acr, acrAnchorOnly) := undefinedAcronyms allUnits knownToTeam

    let mut r : List CheckResult := [
      mk "tool as subject <= 1.5%" (rateLe toolCount n 3 200) s!"{fmtPct1 toolCount n} of {n}" small,
      mk "sentences over 30 words <= 10% (advisory: check clause density; keep a clear one-idea sentence) [AS13]"
         (rateLe longCount n 1 10) s!"{fmtPct1 longCount n} of {n}" true,
      mk "no clause-dense sentences (>30 words and >=3 clause joiners) [AS13]"
         (clauseDenseCount == 0) s!"{clauseDenseCount} sentence(s)" small,
      mk "no em dashes [AS8]" (emCount == 0) s!"{emCount} found" (reader == .B),
      mk "no 'see below'" (findWordPats text ["see below"] true).isEmpty "",
      mk "no filler words (utilize, leverage, robust...) outside code [AS22]" filler.isEmpty (String.intercalate ", " filler),
      mk "no stacked hedges (2+ per sentence) [AS9]" stacked.isEmpty s!"{stacked.length} sentence(s)",
      mk "'not X, but Y' at most once [AS1]" (nb <= 1) s!"{nb} found"
    ]

    if words >= 25 then
      let artCount := (findWordPats flat ["a", "an", "the"] true).length
      r := r ++ [mk "complete sentences: article rate >= 2.5% (caveman register is thomas-journal and agent-brief only) [AS14]"
                    (rateGe artCount words 1 40) (fmtPct1 artCount words) (reader == .B)]

    r := r ++ [mk "acronyms defined at first use, unless in references/known-to-reader.txt [heuristic]"
                  acr.isEmpty (String.intercalate ", " acr) (reader == .B || acrAnchorOnly)]

    if reader == .B || reader == .D then
      let bridgeMarked := (sents.filter (fun s => startsWithWordListCI s bridgeOpeners)).length
      let bridgeLow := rateLt bridgeMarked n 1 50
      let bridgeTailLow := binomialTailLowLt bridgeMarked n 37 1000 1 20
      let bridgeRes :=
        if n >= 150 && bridgeTailLow && bridgeLow then
          mk "bridge openers >= 2% (Thomas 3.7%)" false s!"{fmtPct1 bridgeMarked n} of {n}, binomial tail < 0.05"
        else if bridgeLow then
          mk "bridge openers >= 2% (Thomas 3.7%)" true s!"{fmtPct1 bridgeMarked n} of {n} (WARN: low, not improbable)" true
        else
          mk "bridge openers >= 2% (Thomas 3.7%)" true s!"{fmtPct1 bridgeMarked n} of {n}"
      let lens := sents.map (fun s => (splitWords s).length)
      let cvOk := cvAtLeastTwoFifths lens
      let slog := headings.filter isSloganHeading
      let bare := bareNumbers allUnits
      r := r ++ [
        bridgeRes,
        mk "rhythm: sentence-length CV >= 0.40 (Thomas 0.49)" cvOk (if cvOk then ">=0.40" else "<0.40") (reader == .B),
        mk "no grocery list of actions" (!hasGrocery text) "",
        mk "no slogan headings [AS28]" slog.isEmpty (String.intercalate "; " slog),
        mk "numbers carry a unit or noun [heuristic, soft]" bare.isEmpty (String.intercalate ", " bare) true
      ]

    if reader == .B then
      let warmMarked := (sents.filter hasWarmth).length
      let warmTailLow := binomialTailLowLt warmMarked n 17 1000 1 20
      let warmRes :=
        if n >= 150 && warmTailLow && warmMarked == 0 then
          mk "some warmth (Thomas 1.7%) [frequency, binomial]" false s!"{fmtPct1 warmMarked n}, tail < 0.05"
        else if warmMarked == 0 then
          mk "some warmth (Thomas 1.7%)" true s!"{fmtPct1 warmMarked n} (WARN: low, not improbable)" true
        else
          mk "some warmth (Thomas 1.7%)" true s!"{fmtPct1 warmMarked n}"
      r := r ++ [warmRes]

    if forbidsFormalViolations reader then
      let prof := dedupSorted ((findWordPats flat profanityWords true).map strToLower)
      let bangs := countChar flat '!'
      r := r ++ [
        mk "no profanity or rant words in code prose and team text [heuristic]" prof.isEmpty (String.intercalate ", " prof),
        mk "no exclamation marks in code prose and team text [heuristic]" (bangs == 0) s!"{bangs} found" (reader == .D)
      ]

    if reader == .C then
      r := r ++ [mk "no 'Note X:' labels" (!hasNoteLabel text) ""]
      if !(findWordPats text ["raise*", "error*", "exit*", "fail*"] true).isEmpty then
        r := r ++ [mk "errors carry a recovery step [soft]" (hasRecovery text) "" true]

    -- Register (§5)
    let informal := sents.filter fun s =>
      let p := prose s
      !(findWordPats p slangWords true).isEmpty ||
      !(findWordPats p shoutWords false).isEmpty ||
      !(findWordPats p profanityWords true).isEmpty
    if forbidsFormalViolations reader then
      let slang := dedupSorted ((findWordPats flat slangWords true).map strToLower)
      let shout := dedupSorted (findWordPats flat shoutWords false)
      r := r ++ [
        mk "register: no slang in code prose and team text (§5) [AS38]" slang.isEmpty (String.intercalate ", " slang),
        mk "register: no shouting caps in code prose and team text (§5)" shout.isEmpty (String.intercalate ", " shout)
      ]
    if reader == .B && n >= 3 then
      r := r ++ [mk "register: informal beats in at most 1 of 3 sentences (§5)" (rateLe informal.length n 1 3) s!"{informal.length} of {n}"]
    let rant := dedupSorted ((findWordPats flat rantWords true).map strToLower)
    r := r ++ [mk "attitude: no contempt for a system or team (H3) [AS38]" rant.isEmpty (String.intercalate ", " rant)]

    -- Hohpe moves (§6.1)
    let blame := dedupSorted ((findWordPats flat blameWords true).map strToLower)
    r := r ++ [mk "every system is perfect: forces, not blame (H3) [heuristic]" blame.isEmpty (String.intercalate ", " blame) (reader == .B)]
    if reader == .B || reader == .D then
      let bareOpts := allUnits.filter fun s =>
        let p := prose s
        !(findWordPats p optionWords true).isEmpty && (findWordPats p decisionWords true).isEmpty
      r := r ++ [mk "options name the decision they defer (H1, H2) [heuristic]" bareOpts.isEmpty s!"{bareOpts.length} sentence(s)" (reader == .B)]
      match sents with
      | first :: _ =>
        let flen := (splitWords first).length
        r := r ++ [mk "five-second test: opening sentence <= 30 words (H7) [soft]" (flen <= 30) s!"{flen} words" true]
      | [] => pure ()
    if reader == .D then
      match headings with
      | h0 :: _ =>
        r := r ++ [mk "pirate ship first: first heading is not background or history (H5)" (!startsWithWordListCI h0 cliffOpeners) h0]
      | [] => pure ()

    let (unlabelled, boxesOnly, biggest) := diagramIssues text
    if unlabelled > 0 || boxesOnly > 0 || biggest > 0 then
      r := r ++ [
        mk "drawing the line: every diagram line is labelled (H9)" (unlabelled == 0) s!"{unlabelled} unlabelled",
        mk "drawing the line: no boxes-only diagram (H9)" (boxesOnly == 0) s!"{boxesOnly} found",
        mk "emphasis over completeness: <= 9 boxes per diagram (H7, Miller) [soft]" (biggest <= 9) s!"{biggest} boxes" true
      ]

    -- Diagram-when rule
    let flatProse := prose flat
    if (!(findWordPats flatProse ["a diagram would", "diagram would help"] true).isEmpty) &&
       (extractMermaidBlocks text).isEmpty then
      r := r ++ [mk "said a diagram would help: draw it or say none is needed (H8) [heuristic]" false "no mermaid fence" true]

    -- Referent sensor
    if reader == .D && referents then
      let (refs, hasDef) := findReferents flat
      if !refs.isEmpty && !hasDef then
        r := r ++ [mk "cites a referent the reviewer lacks: define check/allowlist in place [heuristic]" false (String.intercalate ", " refs) true]

    -- Sources and privacy
    let unv := dedupSorted ((findSubstrPats text ["architects fold space", "operating at scope"] true).map strToLower)
    r := r ++ [mk "no unverified wording attributed to a source" unv.isEmpty (String.intercalate ", " unv)]
    if reader == .D then
      r := r ++ [mk "no local paths or private sources in public text (§4)" (!hasLocalPath text) ""]

    r

end WThomas.Baseline
