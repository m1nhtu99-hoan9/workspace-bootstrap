namespace WThomas

inductive Reader where
  | A
  | B
  | C
  | D
  | E
  deriving Repr, DecidableEq, BEq, Inhabited

def Reader.toChar : Reader → Char
  | .A => 'A'
  | .B => 'B'
  | .C => 'C'
  | .D => 'D'
  | .E => 'E'

/-- Parse CLI `--reader` value into `(Reader, referents)`. -/
def parseReader (s : String) : Option (Reader × Bool) :=
  match s with
  | "agent-brief"      => some (.A, true)
  | "thomas-in-chat"   => some (.B, true)
  | "engineer-in-code" => some (.C, true)
  | "team-in-public"   => some (.D, true)
  | "team-by-choice"   => some (.D, false)
  | "thomas-journal"   => some (.E, true)
  | "A"                => some (.A, true)
  | "B"                => some (.B, true)
  | "C"                => some (.C, true)
  | "D"                => some (.D, true)
  | "E"                => some (.E, true)
  | _                  => none

inductive Verdict where
  | PASS
  | WARN
  | FAIL
  deriving Repr, DecidableEq, BEq, Inhabited

def Verdict.toString : Verdict → String
  | .PASS => "PASS"
  | .WARN => "WARN"
  | .FAIL => "FAIL"

def Verdict.rank : Verdict → Nat
  | .PASS => 0
  | .WARN => 1
  | .FAIL => 2

inductive ExitCode where
  | ok
  | fail
  | skipOrUsage
  deriving Repr, DecidableEq, BEq, Inhabited

def ExitCode.toUInt32 : ExitCode → UInt32
  | .ok          => 0
  | .fail        => 1
  | .skipOrUsage => 2

structure CheckResult where
  verdict : Verdict
  name    : String
  detail  : String
  deriving Repr, DecidableEq, BEq

def verdictFromBool (ok : Bool) (soft : Bool) : Verdict :=
  if ok then .PASS else if soft then .WARN else .FAIL

def demoteIfSoft (v : Verdict) (isSoft : Bool) : Verdict :=
  match v, isSoft with
  | .FAIL, true => .WARN
  | v, _        => v

def hasFailure (rs : List CheckResult) : Bool :=
  rs.any (fun r => r.verdict == .FAIL)

def resultsExitCode (rs : List CheckResult) : ExitCode :=
  if hasFailure rs then .fail else .ok

def classifyExitCode (reader : Reader) (nonProseReason : Option String) (rs : List CheckResult) : ExitCode :=
  match reader, nonProseReason with
  | .A, _      => .skipOrUsage
  | _, some _  => .skipOrUsage
  | _, none    => resultsExitCode rs

/-- Calibrated clause-joiner threshold K=3 for two-stage AS13 (0 false positives on all pass-expected cases.jsonl fixtures). -/
def clauseDensityThreshold : Nat := 3

def isClauseDense (words joiners : Nat) : Bool :=
  words > 30 && joiners >= clauseDensityThreshold

namespace ExactMath

/-- Exact binomial coefficient `C(n, k)` over `Nat` in `O(min(k, n-k))` time. -/
def chooseAux (n k i acc : Nat) : Nat :=
  match i with
  | 0     => acc
  | i' + 1 =>
    let step := k - i'
    let acc' := (acc * (n - step + 1)) / step
    chooseAux n k i' acc'

def choose (n k : Nat) : Nat :=
  if k > n then 0
  else
    let k' := min k (n - k)
    chooseAux n k' k' 1

/-- Single term `C(n, x) * pNum^x * (pDen - pNum)^(n - x)` of the exact binomial tail numerator. -/
def binomialTerm (n x pNum pDen : Nat) : Nat :=
  choose n x * (pNum ^ x) * ((pDen - pNum) ^ (n - x))

/-- Exact numerator of `P(X <= observed)` with denominator `pDen ^ trials`. -/
def binomialTailNumAux : Nat → Nat → Nat → Nat → Nat
  | 0, trials, pNum, pDen =>
    binomialTerm trials 0 pNum pDen
  | k + 1, trials, pNum, pDen =>
    binomialTailNumAux k trials pNum pDen + binomialTerm trials (k + 1) pNum pDen

def binomialTailNum (observed trials pNum pDen : Nat) : Nat :=
  if observed >= trials then
    pDen ^ trials
  else
    binomialTailNumAux observed trials pNum pDen

def binomialTailDen (trials pDen : Nat) : Nat :=
  pDen ^ trials

/-- Exact `P(X <= observed) < threshNum / threshDen` without floats. -/
def binomialTailLowLt (observed trials pNum pDen threshNum threshDen : Nat) : Bool :=
  if observed >= trials then
    threshDen < threshNum
  else
    binomialTailNumAux observed trials pNum pDen * threshDen < threshNum * binomialTailDen trials pDen

/-- Exact `num / den <= maxNum / maxDen` with `den = 0` returning `true` (matching `pct(n, 0) = 0.0`). -/
def rateLe (num den maxNum maxDen : Nat) : Bool :=
  den == 0 || num * maxDen <= maxNum * den

/-- Exact `num / den >= minNum / minDen` with `den = 0` returning `true`. -/
def rateGe (num den minNum minDen : Nat) : Bool :=
  den == 0 || num * minDen >= minNum * den

/-- Exact `num / den < maxNum / maxDen` with `den = 0` returning `0 < maxNum`. -/
def rateLt (num den maxNum maxDen : Nat) : Bool :=
  if den == 0 then 0 < maxNum else num * maxDen < maxNum * den

/-- Sum and sum-of-squares of a list of `Nat`. -/
def sumAndSq (xs : List Nat) : Nat × Nat :=
  xs.foldl (fun (s, q) x => (s + x, q + x * x)) (0, 0)

/-- Exact check for `pstdev(lens) / mean(lens) >= 0.40` (with `< 4` returning `true`, matching `cv = 0.5`). -/
def cvAtLeastTwoFifths (lens : List Nat) : Bool :=
  if lens.length < 4 then
    true
  else
    let (s, q) := sumAndSq lens
    25 * lens.length * q >= 29 * (s * s)

end ExactMath

-- ============================================================================
-- Core Invariants (machine-checked, zero sorry, zero custom axiom)
-- ============================================================================

theorem warn_never_fails (r : CheckResult) (rs : List CheckResult) (h : r.verdict = .WARN) :
    resultsExitCode (r :: rs) = resultsExitCode rs := by
  have hwf : (Verdict.WARN == Verdict.FAIL) = false := rfl
  simp [resultsExitCode, hasFailure, h, hwf]

theorem skip_soundness_reader_a (reason : Option String) (rs : List CheckResult) :
    classifyExitCode .A reason rs = .skipOrUsage := by
  rfl

theorem skip_soundness_non_prose (reader : Reader) (reason : String) (rs : List CheckResult) :
    classifyExitCode reader (some reason) rs = .skipOrUsage := by
  cases reader <;> rfl

theorem soft_demotion_never_fails (v : Verdict) :
    demoteIfSoft v true ≠ .FAIL := by
  cases v <;> decide

theorem soft_demotion_monotone (v : Verdict) (isSoft : Bool) :
    (demoteIfSoft v isSoft).rank ≤ v.rank := by
  cases v <;> cases isSoft <;> decide

theorem binomial_tail_monotone {k1 k2 n pNum pDen : Nat} (h : k1 ≤ k2) :
    ExactMath.binomialTailNumAux k1 n pNum pDen ≤ ExactMath.binomialTailNumAux k2 n pNum pDen := by
  induction h with
  | refl => exact Nat.le_refl _
  | @step m _ ih =>
    exact Nat.le_trans ih (Nat.le_add_right _ _)

theorem cv_exact_equiv (n s q : Nat) (hcs : s * s ≤ n * q) :
    25 * (n * q - s * s) ≥ 4 * (s * s) ↔ 25 * n * q ≥ 29 * (s * s) := by
  rw [Nat.mul_assoc]
  omega

theorem cvAtLeastTwoFifths_iff (lens : List Nat) (h4 : lens.length ≥ 4)
    (hcs : (ExactMath.sumAndSq lens).1 * (ExactMath.sumAndSq lens).1 ≤
           lens.length * (ExactMath.sumAndSq lens).2) :
    ExactMath.cvAtLeastTwoFifths lens = true ↔
      25 * (lens.length * (ExactMath.sumAndSq lens).2 -
            (ExactMath.sumAndSq lens).1 * (ExactMath.sumAndSq lens).1) ≥
      4 * ((ExactMath.sumAndSq lens).1 * (ExactMath.sumAndSq lens).1) := by
  have hnotlt : ¬ lens.length < 4 := by omega
  simp only [ExactMath.cvAtLeastTwoFifths, hnotlt, ↓reduceIte, decide_eq_true_eq]
  exact (cv_exact_equiv lens.length (ExactMath.sumAndSq lens).1 (ExactMath.sumAndSq lens).2 hcs).symm

theorem clause_dense_implies_long (words joiners : Nat) (h : isClauseDense words joiners = true) :
    words > 30 := by
  simp only [isClauseDense, Bool.and_eq_true, decide_eq_true_eq] at h
  exact h.1

end WThomas
