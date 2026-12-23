import Std

/- Finite comparisons in units of counts. No assumptions of independence, no
   probability claims. An affordable checkpoint is a completed round.
   s = unassisted-evaluation passes of the assisted policy; r = RL passes. -/
namespace Audit

/-- Full third round takes precedence over the second. The fallback can be
    round 1 or the base, but neither is selected in the certified interval. -/
def lastRound (c₁ c₂ c₃ budget : Nat) : Nat :=
  if c₃ ≤ budget then 3 else if c₂ ≤ budget then 2 else if c₁ ≤ budget then 1 else 0

/-- With n initial candidates per round, up to n repairs across rounds 1–2,
    and at least one repair overall, the cap 3n separates the two procedures.
    This characterizes the whole interval, not just a particular cap. -/
theorem schedule (n a d e b : Nat) (h : a+d ≤ n) :
    (lastRound n (2*n) (3*n) b = 3 ∧
     lastRound (n+a) (2*n+a+d) (3*n+a+d+e) b = 2) ↔
      3*n ≤ b ∧ b < 3*n+a+d+e := by
  unfold lastRound
  repeat' first | omega | split

/-- Signed counts avoid truncated subtraction. All denominators must agree. -/
theorem decomposition (s₂ s₃ r₁ r₄ : Int) :
    s₃ - r₁ = (r₄ - r₁) + (s₃ - s₂) + (s₂ - r₄) := by
  omega

/-- Outperformance at equal rounds and non-outperformance under the cap
    can coexist precisely when the last increment covers a positive lead. -/
theorem reversal (s₂ s₃ r₄ : Int) :
    (s₃ > r₄ ∧ s₂ ≤ r₄) ↔ (0 < s₃ - r₄ ∧ s₃ - r₄ ≤ s₃ - s₂) := by
  omega

/-- Exact joint range for two missing aggregate counts, with no imputation. -/
theorem attainable (n u : Nat) :
    (∃ x y : Nat, x ≤ n ∧ y ≤ n ∧ x+y = u) ↔ u ≤ 2*n := by
  constructor
  · rintro ⟨x,y,hx,hy,rfl⟩
    omega
  · intro hu
    exact ⟨min n u, u - min n u, by omega, by omega, by omega⟩

/-- Application to the 8x comparison. Cross-multiply the nonnegative counts
    before comparing percentages. This is only the mean part of the rule. -/
theorem missingThreshold (x y : Nat) :
    (100 * 864 ≥ 100 * (236 + x + y) + 4 * 2880 ↔ x+y ≤ 512) ∧
    (864 > 236 + x + y ↔ x+y < 628) ∧
    (864 = 236 + x + y ↔ x+y = 628) := by
  omega

/-- Per-cell scores for a choice of a whole policy. These are scores on
    the reporting block. No restriction is put on how the choice was made. -/
structure Choice where
  first : Nat
  second : Nat
  third : Nat
  selected : Nat
  valid : selected = first ∨ selected = second ∨ selected = third

def upper (c : Choice) : Nat := max c.first (max c.second c.third)

/-- Hindsight upper bound on any per-cell selector. With two arms duplicate
    either score. A selector reaching the maximum cellwise attains the bound. -/
theorem envelope (rows : List Choice) :
    (rows.map Choice.selected).sum ≤ (rows.map upper).sum := by
  induction rows with
  | nil => simp
  | cons c tail ih =>
    simp only [List.map_cons, List.sum_cons]
    have hx := c.valid
    unfold upper at *
    omega

theorem exactEnvelope (rows : List Choice) (h : ∀ c ∈ rows, c.selected = upper c) :
    (rows.map Choice.selected).sum = (rows.map upper).sum := by
  have he : rows.map Choice.selected = rows.map upper := List.map_congr_left h
  rw [he]

/-- Numeric premises linked to counts.json by check.py. -/
theorem observed :
    (864 - 283 : Int) = (632 - 283) + (864 - 628) + (628 - 632) ∧
    (864 - 628 : Int) = (400 - 397) + (216 - 216) + (248 - 15) ∧
    (864 - 632 : Int) = (400 - 415) + (216 - 179) + (248 - 38) := by
  decide

#print axioms schedule
#print axioms decomposition
#print axioms reversal
#print axioms attainable
#print axioms missingThreshold
#print axioms envelope
#print axioms exactEnvelope
#print axioms observed
end Audit
