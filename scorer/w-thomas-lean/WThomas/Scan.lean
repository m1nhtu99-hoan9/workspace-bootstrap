namespace WThomas.Scan

def isAsciiUpper (c : Char) : Bool := 'A' ≤ c && c ≤ 'Z'
def isAsciiLower (c : Char) : Bool := 'a' ≤ c && c ≤ 'z'
def isAsciiAlpha (c : Char) : Bool := isAsciiUpper c || isAsciiLower c
def isAsciiDigit (c : Char) : Bool := '0' ≤ c && c ≤ '9'
def isAsciiHex (c : Char) : Bool := isAsciiDigit c || ('a' ≤ c && c ≤ 'f') || ('A' ≤ c && c ≤ 'F')
def isUnicodeWordChar (c : Char) : Bool :=
  let v := c.toNat
  (0x00C0 ≤ v && v ≤ 0x024F && v != 0x00D7 && v != 0x00F7) ||
  (0x0370 ≤ v && v ≤ 0x052F) ||
  (0x1E00 ≤ v && v ≤ 0x1FFF) ||
  v == 0x212A || v == 0x212B || v == 0x2126

def isWordChar (c : Char) : Bool :=
  c.isAlphanum || c == '_' || isUnicodeWordChar c

def isWs (c : Char) : Bool :=
  let v := c.toNat
  c == ' ' || c == '\t' || c == '\n' || c == '\r' || c == '\x0b' || c == '\x0c' ||
  v == 0x00A0 || v == 0x1680 || (0x2000 ≤ v && v ≤ 0x200A) ||
  v == 0x2028 || v == 0x2029 || v == 0x202F || v == 0x205F || v == 0x3000 || v == 0xFEFF

def toLowerAscii (c : Char) : Char :=
  if isAsciiUpper c then Char.ofNat (c.toNat + 32) else c

def strToLower (s : String) : String :=
  String.ofList (s.toList.map toLowerAscii)

def trimStr (s : String) : String :=
  s.trimAscii.toString

def splitLines (s : String) : List String :=
  s.splitOn "\n"

/-- Split on any ASCII whitespace, matching Python `str.split()`. -/
def splitWords (s : String) : List String :=
  let cs := s.toList.toArray
  let n := cs.size
  let rec go (i : Nat) (cur : List Char) (acc : List String) : List String :=
    if h : i < n then
      let c := cs[i]
      if isWs c then
        if cur.isEmpty then go (i + 1) [] acc
        else go (i + 1) [] (String.ofList cur.reverse :: acc)
      else
        go (i + 1) (c :: cur) acc
    else
      let acc' := if cur.isEmpty then acc else String.ofList cur.reverse :: acc
      acc'.reverse
  termination_by cs.size - i
  go 0 [] []

def sliceStr (cs : Array Char) (start stop : Nat) : String :=
  String.ofList ((cs.extract start stop).toList)

/-- Match literal string `lit` at index `i` in `cs` (case-sensitive or case-insensitive). -/
def matchLitAt (cs : Array Char) (i : Nat) (lit : Array Char) (ci : Bool) : Bool :=
  if i + lit.size > cs.size then false
  else
    let rec go (k : Nat) : Bool :=
      if hk : k < lit.size then
        let a := cs[i + k]!
        let b := lit[k]
        let eq := if ci then toLowerAscii a == toLowerAscii b else a == b
        if eq then go (k + 1) else false
      else true
    termination_by lit.size - k
    go 0

def hasWordBoundaryBefore (cs : Array Char) (i : Nat) : Bool :=
  i == 0 || !isWordChar cs[i - 1]!

def hasWordBoundaryAfter (cs : Array Char) (j : Nat) : Bool :=
  j >= cs.size || !isWordChar cs[j]!

/-- Strip triple-backtick code fences (non-greedy `.*?`), matching `re.sub(r"```.*?```", "", text, flags=re.S)`. -/
def stripCodeFences (s : String) : String :=
  let cs := s.toList.toArray
  let tick3 := #['`', '`', '`']
  let rec findClose (j : Nat) : Option Nat :=
    if _ : j + 2 < cs.size then
      if cs[j]! == '`' && cs[j + 1]! == '`' && cs[j + 2]! == '`' then some (j + 3)
      else findClose (j + 1)
    else none
  termination_by cs.size - j
  let rec go (i : Nat) (acc : List Char) : String :=
    if hi : i < cs.size then
      if matchLitAt cs i tick3 false then
        match findClose (i + 3) with
        | some next => if next > i then go next acc else go (i + 1) acc
        | none => go (i + 1) (cs[i] :: acc)
      else
        go (i + 1) (cs[i] :: acc)
    else String.ofList acc.reverse
  termination_by cs.size - i
  go 0 []

/-- Replace inline code spans `` `...` `` with a single space, matching `re.sub(r"`[^`]*`", " ", s)`. -/
def stripInlineCode (s : String) : String :=
  let cs := s.toList.toArray
  let rec findTick (j : Nat) : Option Nat :=
    if hj : j < cs.size then
      if cs[j] == '`' then some (j + 1) else findTick (j + 1)
    else none
  termination_by cs.size - j
  let rec go (i : Nat) (acc : List Char) : String :=
    if hi : i < cs.size then
      if cs[i] == '`' then
        match findTick (i + 1) with
        | some next => if next > i then go next (' ' :: acc) else go (i + 1) (' ' :: acc)
        | none => go (i + 1) ('`' :: acc)
      else
        go (i + 1) (cs[i] :: acc)
    else String.ofList acc.reverse
  termination_by cs.size - i
  go 0 []

/-- Count occurrences of a character in a string. -/
def countChar (s : String) (ch : Char) : Nat :=
  s.toList.foldl (fun acc c => if c == ch then acc + 1 else acc) 0

/-- Check if `s` contains `sub` (case-insensitive if `ci = true`). -/
def containsSubstr (s sub : String) (ci : Bool := false) : Bool :=
  let cs := s.toList.toArray
  let ls := sub.toList.toArray
  if ls.size = 0 then true
  else if ls.size > cs.size then false
  else
    let rec go (i : Nat) : Bool :=
      if _ : i < cs.size ∧ i + ls.size ≤ cs.size then
        if matchLitAt cs i ls ci then true
        else go (i + 1)
      else false
    termination_by cs.size - i
    go 0

/-- Deduplicate and sort a list of strings (lexicographically). -/
def dedupSorted (xs : List String) : List String :=
  let sorted := xs.toArray.qsort (· < ·) |>.toList
  let rec dedup : List String → List String
    | [] => []
    | [x] => [x]
    | x :: y :: rest => if x == y then dedup (y :: rest) else x :: dedup (y :: rest)
  dedup sorted

/-- Format `100 * num / den` to 1 decimal place using pure `Nat` arithmetic (no `Float`). -/
def fmtPct1 (num den : Nat) : String :=
  if den == 0 then "0.0%"
  else
    let tenths := (num * 1000 + den / 2) / den
    s!"{tenths / 10}.{tenths % 10}%"

/-- Scan all matches of a list of whole-word (or prefix-word with trailing `*`) patterns (case-insensitive if `ci`).
    Each pattern in `pats` can end with `*` to mean `\w*` (match remaining word chars). -/
def findWordPats (s : String) (pats : List String) (ci : Bool := true) : List String :=
  let cs := s.toList.toArray
  let n := cs.size
  let compiled := pats.map fun p =>
    if p.endsWith "*" then
      let base := String.ofList (p.toList.dropLast)
      (base.toList.toArray, true)
    else
      (p.toList.toArray, false)
  let rec scanWordEnd (j : Nat) : Nat :=
    if hj : j < n then
      if isWordChar cs[j] then scanWordEnd (j + 1) else j
    else j
  termination_by cs.size - j
  let rec tryPats (i : Nat) : List (Array Char × Bool) → Option Nat
    | [] => none
    | (lit, isWild) :: rest =>
      if matchLitAt cs i lit ci then
        let j0 := i + lit.size
        let j1 := if isWild then scanWordEnd j0 else j0
        if hasWordBoundaryAfter cs j1 then some j1
        else tryPats i rest
      else tryPats i rest
  let rec go (i : Nat) (acc : List String) : List String :=
    if hi : i < cs.size then
      if hasWordBoundaryBefore cs i then
        match tryPats i compiled with
        | some j =>
          if j > i then go j (sliceStr cs i j :: acc)
          else go (i + 1) acc
        | none => go (i + 1) acc
      else go (i + 1) acc
    else acc.reverse
  termination_by cs.size - i
  go 0 []

/-- Scan all matches of exact substring literals (no word boundary check). -/
def findSubstrPats (s : String) (pats : List String) (ci : Bool := true) : List String :=
  let cs := s.toList.toArray
  let compiled := pats.map (fun p => p.toList.toArray)
  let rec tryPats (i : Nat) : List (Array Char) → Option Nat
    | [] => none
    | lit :: rest =>
      if lit.size > 0 && matchLitAt cs i lit ci then some (i + lit.size)
      else tryPats i rest
  let rec go (i : Nat) (acc : List String) : List String :=
    if _ : i < cs.size then
      match tryPats i compiled with
      | some j =>
        if j > i then go j (sliceStr cs i j :: acc)
        else go (i + 1) acc
      | none => go (i + 1) acc
    else acc.reverse
  termination_by cs.size - i
  go 0 []

end WThomas.Scan
