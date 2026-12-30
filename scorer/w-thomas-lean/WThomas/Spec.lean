import WThomas.Core

namespace WThomas.Spec

structure Diagram where
  mermaidSource : String
  deriving Repr, DecidableEq, BEq

structure WaiverReason where
  reason : String
  nonEmpty : reason ≠ ""

/-- Step 0 Reader Card with dependent diagram obligation for 3+ actors/steps. -/
structure ReaderCard where
  reader        : Reader
  surface       : String
  lifetime      : String
  actors        : Nat
  diagramChoice : actors ≥ 3 → Sum Diagram WaiverReason

/-- §5 Informality Gate: all four conditions must hold to leave Hohpe's floor. -/
structure InformalityGate where
  readerAlreadySpeaksThatWay : Prop
  carriesThePoint            : Prop
  eslParseable               : Prop
  removingLosesStance        : Prop

def InformalityGate.earnsPlace (g : InformalityGate) : Prop :=
  g.readerAlreadySpeaksThatWay ∧ g.carriesThePoint ∧ g.eslParseable ∧ g.removingLosesStance

/-- Ordered register levels from strictest (formal) to loosest (personal journal). -/
inductive RegisterLevel where
  | hohpeFormal
  | teamPublic
  | teamByChoice
  | thomasChat
  | journal
  deriving Repr, DecidableEq, BEq

def RegisterLevel.rank : RegisterLevel → Nat
  | .hohpeFormal  => 0
  | .teamPublic   => 1
  | .teamByChoice => 2
  | .thomasChat   => 3
  | .journal      => 4

def maxRegisterForReader : Reader → RegisterLevel
  | .C => .hohpeFormal
  | .D => .teamPublic
  | .B => .thomasChat
  | .E => .journal
  | .A => .journal

def registerAllows (r : Reader) (lvl : RegisterLevel) : Prop :=
  lvl.rank ≤ (maxRegisterForReader r).rank

/-- Executable register predicate wired into `WThomas.Baseline`: true for formal readers (`C`, `D`). -/
def forbidsFormalViolations (r : Reader) : Bool :=
  (maxRegisterForReader r).rank ≤ RegisterLevel.teamPublic.rank

theorem register_monotonicity {r1 r2 : Reader} {lvl : RegisterLevel}
    (hle : (maxRegisterForReader r1).rank ≤ (maxRegisterForReader r2).rank)
    (hallow : registerAllows r1 lvl) :
    registerAllows r2 lvl :=
  Nat.le_trans hallow hle

theorem forbidsFormalViolations_sound (r : Reader) :
    forbidsFormalViolations r = true ↔ ¬ registerAllows r .thomasChat := by
  cases r <;> simp [forbidsFormalViolations, registerAllows, maxRegisterForReader, RegisterLevel.rank]

/-- Partition of rules into decidable (executable) vs Prop-only (semantic/judgment). -/
inductive RuleKind where
  | decidable
  | semanticOracle
  | judgmentOnly
  deriving Repr, DecidableEq, BEq

structure RuleEntry where
  id        : String
  family    : String
  title     : String
  kind      : RuleKind
  docStatus : String := ""
  deriving Repr, DecidableEq, BEq

/-- Full registry of H1–H19, AS1–AS44, and L1–L8. -/
def hohpeRules : List RuleEntry := [
  ⟨"H1",  "Hohpe", "Architecture is selling options", .decidable, ""⟩,
  ⟨"H2",  "Hohpe", "Gregor's law", .decidable, ""⟩,
  ⟨"H3",  "Hohpe", "Every system is perfect", .decidable, ""⟩,
  ⟨"H4",  "Hohpe", "live among zombies", .judgmentOnly, ""⟩,
  ⟨"H5",  "Hohpe", "Show the kids the pirate ship", .decidable, ""⟩,
  ⟨"H6",  "Hohpe", "Build a ramp, not a cliff", .judgmentOnly, ""⟩,
  ⟨"H7",  "Hohpe", "Emphasis over completeness", .decidable, ""⟩,
  ⟨"H8",  "Hohpe", "Diagram-driven design", .decidable, ""⟩,
  ⟨"H9",  "Hohpe", "Drawing the line", .decidable, ""⟩,
  ⟨"H10", "Hohpe", "Never send a human to do a machine's job", .judgmentOnly, ""⟩,
  ⟨"H11", "Hohpe", "coffee shop doesn't use two-phase commit", .judgmentOnly, ""⟩,
  ⟨"H12", "Hohpe", "Black markets are not efficient", .judgmentOnly, ""⟩,
  ⟨"H13", "Hohpe", "Who likes standing in line?", .judgmentOnly, ""⟩,
  ⟨"H14", "Hohpe", "Economies of speed", .judgmentOnly, ""⟩,
  ⟨"H15", "Hohpe", "Folding a complex space into one dimension", .decidable, ""⟩,
  ⟨"H16", "Hohpe", "Writing for busy people", .judgmentOnly, ""⟩,
  ⟨"H17", "Hohpe", "Architects live in the first derivative", .judgmentOnly, ""⟩,
  ⟨"H18", "Hohpe", "Sketching bank robbers", .judgmentOnly, ""⟩,
  ⟨"H19", "Hohpe", "Dissecting IT slogans", .judgmentOnly, ""⟩
]

def antiSlopRules : List RuleEntry := [
  ⟨"AS1",  "AntiSlop", "Not X but Y", .decidable, "FAIL"⟩,
  ⟨"AS2",  "AntiSlop", "One-line closers and dramatic fragments", .decidable, "FAIL"⟩,
  ⟨"AS3",  "AntiSlop", "Sayings that sound deep", .decidable, "FAIL"⟩,
  ⟨"AS4",  "AntiSlop", "Staged run-ups", .decidable, "FAIL"⟩,
  ⟨"AS5",  "AntiSlop", "Arguing with no one", .decidable, "FAIL"⟩,
  ⟨"AS6",  "AntiSlop", "Forced triads", .decidable, "WARN"⟩,
  ⟨"AS7",  "AntiSlop", "Repeated sentence openings", .decidable, "WARN"⟩,
  ⟨"AS8",  "AntiSlop", "Dashes as connectors", .decidable, "FAIL"⟩,
  ⟨"AS9",  "AntiSlop", "Stacked qualifiers", .decidable, "FAIL"⟩,
  ⟨"AS10", "AntiSlop", "Hyphenated pairs after the noun", .decidable, "WARN"⟩,
  ⟨"AS11", "AntiSlop", "Passive voice hides the actor", .decidable, "WARN"⟩,
  ⟨"AS12", "AntiSlop", "Adverb props", .decidable, "WARN"⟩,
  ⟨"AS13", "AntiSlop", "Dense sentences", .decidable, "FAIL"⟩,
  ⟨"AS14", "AntiSlop", "Over-compression", .decidable, "FAIL"⟩,
  ⟨"AS15", "AntiSlop", "Stock AI words", .decidable, "FAIL"⟩,
  ⟨"AS16", "AntiSlop", "Inflated significance and send-offs", .decidable, "FAIL"⟩,
  ⟨"AS17", "AntiSlop", "Vague association", .decidable, "WARN"⟩,
  ⟨"AS18", "AntiSlop", "Shallow -ing riders", .decidable, "FAIL"⟩,
  ⟨"AS19", "AntiSlop", "Sales language", .decidable, "FAIL"⟩,
  ⟨"AS20", "AntiSlop", "Borrowed authority", .decidable, "FAIL"⟩,
  ⟨"AS21", "AntiSlop", "Avoiding is and has", .decidable, "FAIL"⟩,
  ⟨"AS22", "AntiSlop", "Filler phrases and fancy words", .decidable, "FAIL"⟩,
  ⟨"AS23", "AntiSlop", "Abstract metaphor nouns and mannered prose", .decidable, "FAIL"⟩,
  ⟨"AS24", "AntiSlop", "Feeling instead of mechanism", .judgmentOnly, "Read"⟩,
  ⟨"AS25", "AntiSlop", "Synonym cycling", .judgmentOnly, "Read"⟩,
  ⟨"AS26", "AntiSlop", "False ranges", .decidable, "WARN"⟩,
  ⟨"AS27", "AntiSlop", "Bold as decoration and bold-label lists", .decidable, "FAIL"⟩,
  ⟨"AS28", "AntiSlop", "Decorative headings", .decidable, "FAIL"⟩,
  ⟨"AS29", "AntiSlop", "Curly quotes", .decidable, "WARN"⟩,
  ⟨"AS30", "AntiSlop", "Heading structure", .decidable, "WARN"⟩,
  ⟨"AS31", "AntiSlop", "Chatbot residue and flattery", .decidable, "FAIL"⟩,
  ⟨"AS32", "AntiSlop", "Knowledge-limit disclaimers and guesses", .decidable, "FAIL"⟩,
  ⟨"AS33", "AntiSlop", "Heading echoed by a one-line opener", .decidable, "FAIL"⟩,
  ⟨"AS34", "AntiSlop", "Writing about the document", .decidable, "FAIL"⟩,
  ⟨"AS35", "AntiSlop", "Model markup leftovers and placeholders", .decidable, "FAIL"⟩,
  ⟨"AS36", "AntiSlop", "Re-explaining what the reader knows", .decidable, "Read"⟩,
  ⟨"AS37", "AntiSlop", "Teaser headings and openers", .decidable, "FAIL"⟩,
  ⟨"AS38", "AntiSlop", "Streamer slang and contempt", .decidable, "FAIL"⟩,
  ⟨"AS39", "AntiSlop", "Status without evidence", .decidable, "FAIL"⟩,
  ⟨"AS40", "AntiSlop", "Pointers and waits the reader cannot follow", .semanticOracle, "Read"⟩,
  ⟨"AS41", "AntiSlop", "Raw identifiers where a logical name serves", .decidable, "FAIL"⟩,
  ⟨"AS42", "AntiSlop", "A pointer word where the name belongs", .decidable, "WARN"⟩,
  ⟨"AS43", "AntiSlop", "Letter labels where a name serves", .decidable, "FAIL"⟩,
  ⟨"AS44", "AntiSlop", "A nickname for a system component", .decidable, "WARN"⟩,
  ⟨"AS45", "AntiSlop", "Private writing-framework mnemonics in team text", .decidable, "FAIL"⟩
]

def longFormRules : List RuleEntry := [
  ⟨"L1", "LongForm", "Thesis scoped to one artefact", .judgmentOnly, ""⟩,
  ⟨"L2", "LongForm", "State the other side before you argue", .judgmentOnly, ""⟩,
  ⟨"L3", "LongForm", "Declared question list", .judgmentOnly, ""⟩,
  ⟨"L4", "LongForm", "One experiment per step, one metric throughout", .judgmentOnly, ""⟩,
  ⟨"L5", "LongForm", "Naive next to improved, before the numbers", .judgmentOnly, ""⟩,
  ⟨"L6", "LongForm", "Report the number that hurts your claim", .judgmentOnly, ""⟩,
  ⟨"L7", "LongForm", "Thesis as a refrain, verdict at the end", .judgmentOnly, ""⟩,
  ⟨"L8", "LongForm", "Humour between claims, never inside them", .judgmentOnly, ""⟩
]

def ruleRegistry : List RuleEntry := hohpeRules ++ antiSlopRules ++ longFormRules

def ruleExists (rid : String) : Bool :=
  ruleRegistry.any (fun r => r.id == rid)

/-- §7 "Where his voice wins" 17-row override table. -/
structure VoiceWinsRow where
  rowId        : Nat
  slopRule     : String
  ruleId       : Option String
  underWThomas : String
  deriving Repr, DecidableEq, BEq

def voiceWinsTable : List VoiceWinsRow := [
  ⟨1,  "Staged openers: Honestly, So, I mean", some "AS4",  "carries stance in the same sentence stays"⟩,
  ⟨2,  "Not X but Y",                          some "AS1",  "corrects a belief the reader holds stays"⟩,
  ⟨3,  "Abstract metaphors and aphorisms",     some "AS23", "Hohpe metaphor that maps the mechanism stays"⟩,
  ⟨4,  "No name-dropping, borrowed authority", some "AS20", "named law, move or author stays"⟩,
  ⟨5,  "Informal register",                    none,        "earned thomas-in-chat beat"⟩,
  ⟨6,  "Flattery and chatbot residue",         some "AS31", "reports a real reaction stays"⟩,
  ⟨7,  "Remove first-person opinions",         none,        "owned stance stays in thomas-in-chat"⟩,
  ⟨8,  "Dashes and colons",                    some "AS8",  "en dash in a number range"⟩,
  ⟨9,  "One-line closers and fragments",       some "AS2",  "short line that adds a fact is pacing"⟩,
  ⟨10, "Rule of three",                        some "AS6",  "three real items stay"⟩,
  ⟨11, "Bold labels",                          some "AS27", "bold lead-in that names the item"⟩,
  ⟨12, "Title case",                           some "AS28", "quoted book or chapter title keeps its own case"⟩,
  ⟨13, "AI vocabulary",                        some "AS15", "term of art stays when defined at first use"⟩,
  ⟨14, "Over-compression",                     some "AS14", "dropped articles and arrows only for agent-brief"⟩,
  ⟨15, "STE one idea per sentence",            some "AS13", "vary length on purpose"⟩,
  ⟨16, "Cut what could appear in another project's docs", some "AS24", "concrete, specific examples stay"⟩,
  ⟨17, "Writing about the document",           some "AS34", "history lives in a changelog only"⟩
]

/-- Every VoiceWins row that names a rule ID points to a valid entry in `ruleRegistry`,
    and the table has exactly 17 rows with unique row IDs. -/
def voiceWinsConsistentBool : Bool :=
  voiceWinsTable.length == 17 &&
  (voiceWinsTable.map (·.rowId)).eraseDups.length == 17 &&
  voiceWinsTable.all (fun row =>
    match row.ruleId with
    | none => true
    | some rid => ruleExists rid)

theorem voice_wins_consistent : voiceWinsConsistentBool = true := by
  decide

/-- Explicit Prop-level classification of the two semantic-only eval pins. -/
inductive SemanticOnlyCase where
  | fxVpnNoisePara       -- Grice's Quantity: paragraph noise / redundant closer
  | fxChatRetroWorkers   -- Grice's Quality: first-person attribution
  deriving Repr, DecidableEq, BEq

def SemanticOnlyCase.caseId : SemanticOnlyCase → String
  | .fxVpnNoisePara     => "fx-vpn-noise-para"
  | .fxChatRetroWorkers => "fx-chat-retro-workers"

def SemanticOnlyCase.kind : SemanticOnlyCase → RuleKind
  | .fxVpnNoisePara     => .semanticOracle
  | .fxChatRetroWorkers => .semanticOracle

structure Draft where
  text : String
  deriving Repr, DecidableEq, BEq

/-- Abstract semantic oracle predicate (non-decidable Prop layer). -/
structure SemanticOracle where
  griceQuantityHolds : ReaderCard → Draft → Prop
  griceQualityHolds  : ReaderCard → Draft → Prop

/-- Top-level specification: a draft satisfies the Craft Bar for a reader card when
    the decidable scorer passes (or skips for Reader A) and the semantic oracle holds. -/
def SatisfiesCraftBar (scoreFn : Reader → Draft → List CheckResult)
    (oracle : SemanticOracle) (card : ReaderCard) (draft : Draft) : Prop :=
  (card.reader = .A ∨ resultsExitCode (scoreFn card.reader draft) = .ok) ∧
  oracle.griceQuantityHolds card draft ∧
  oracle.griceQualityHolds card draft

end WThomas.Spec
