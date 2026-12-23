import Mathlib.Analysis.SpecialFunctions.Log.Basic
import Mathlib.Data.Fintype.BigOperators
import Mathlib.Tactic.Linarith
import Mathlib.Tactic.Ring

/-! Algebra for the prediction / adaptation separation. The finite risk identity
uses a permutation of the unsigned scores' sample space. The continuous
rotation argument and integration in the manuscript are separate. -/
namespace Separation

variable {Ω : Type} [Fintype Ω]

/-- Conditional sign symmetry. A predictor's mass p on the positive sign
gives expected accuracy 1/2, including deterministic and tied predictions. -/
theorem first (p : ℝ) : (p + (1-p)) / 2 = 1/2 := by ring

/-- Conditional expectation of a randomized guess over a sign-paired law. -/
theorem paired_first (w h : Ω → ℝ) (flip : Equiv.Perm Ω)
    (mass : ∑ i, w i = 1) (pres : ∀ i, w (flip i) = w i)
    (anti : ∀ i, h (flip i) = 1 - h i) :
    ∑ i, w i * h i = 1/2 := by
  have key := Equiv.sum_comp flip (fun i => w i * h i)
  simp only [pres, anti, mul_sub, mul_one, Finset.sum_sub_distrib, mass] at key
  linarith

noncomputable def loss (z : ℝ) := Real.log (1 + Real.exp (-z))
noncomputable def central (z : ℝ) := (loss z + loss (-z)) / 2

theorem log_odds (z : ℝ) : loss (-z) = loss z + z := by
  unfold loss
  rw [neg_neg, show 1 + Real.exp z = (1 + Real.exp (-z)) * Real.exp z by
        rw [add_mul, one_mul, ← Real.exp_add, neg_add_cancel, Real.exp_zero, add_comm]]
  rw [Real.log_mul (by positivity) (Real.exp_pos z).ne', Real.log_exp]

theorem signed_loss (s z : ℝ) (hs : s = 1 ∨ s = -1) :
    loss (s*z) = central z - s*z/2 := by
  unfold central
  rcases hs with h | h
  · rw [h, one_mul, log_odds]; ring
  · rw [h, neg_one_mul, log_odds]; ring

noncomputable def risk (p s k : Ω → ℝ) := ∑ i, p i * loss (s i*k i)
noncomputable def corr (p s k : Ω → ℝ) := ∑ i, p i * (s i*k i)

theorem split (p s k : Ω → ℝ) (hs : ∀ i, s i = 1 ∨ s i = -1) :
    risk p s k = (∑ i, p i * central (k i)) - corr p s k / 2 := by
  unfold risk corr
  simp only [signed_loss _ _ (hs _), mul_sub,
    Finset.sum_sub_distrib, div_eq_mul_inv, Finset.sum_mul, mul_assoc]

/-- Reassign unsigned scores k to samples without moving the outcomes s.
    Only the signed first moment survives the comparison. -/
theorem exchange (p s k l : Ω → ℝ) (hs : ∀ i, s i = 1 ∨ s i = -1)
    (r : Equiv.Perm Ω) (pres : ∀ i, p (r i) = p i) (reindex : ∀ i, l i = k (r i)) :
    risk p s l - risk p s k = (corr p s k - corr p s l)/2 := by
  have key := Equiv.sum_comp r (fun i => p i * central (k i))
  simp only [pres, ← reindex] at key
  rw [split p s l hs, split p s k hs, key]
  ring

/-- Product sampling under a bilinear kernel. The p_i include the observation
    probabilities, X_i includes the signed sensor. -/
theorem moment {E : Type} [AddCommGroup E] [Module ℝ E]
    (B : E →ₗ[ℝ] E →ₗ[ℝ] ℝ) (p : Ω → ℝ) (X : Ω → E)
    (v : E) (c : ℝ) (h : ∑ i, p i • X i = c • v) :
    ∑ i, ∑ j, p i * p j * B (X i) (X j) = c^2 * B v v := by
  have identity :
      B (∑ i, p i • X i) (∑ j, p j • X j) =
        ∑ i, ∑ j, p i * p j * B (X i) (X j) := by
    simp only [map_sum, map_smul, LinearMap.sum_apply, LinearMap.smul_apply,
      smul_eq_mul, Finset.mul_sum, mul_assoc]
    rw [Finset.sum_comm]
    apply Finset.sum_congr rfl
    intro i _
    apply Finset.sum_congr rfl
    intro j _
    ring
  rw [← identity, h]
  simp only [map_smul, LinearMap.smul_apply, smul_eq_mul]
  ring

/-- Angular corollary. A,B are directional energies, C is the cross term.
The hypotheses give the two risk contrasts from exchange and the moment
factorization, with cos and sin represented by a and b. -/
theorem angle (β c a b A B C plus minus : ℝ) (unit : a^2+b^2 = 1)
    (hp : plus = (β*c^2*A - β*c^2*(a^2*A+b^2*B+a*b*C))/2)
    (hm : minus = (β*c^2*A - β*c^2*(a^2*A+b^2*B-a*b*C))/2) :
    (plus + minus)/2 = β*c^2*b^2*(A-B)/2 := by
  rw [hp, hm, show a^2 = 1 - b^2 by linarith]
  ring


/- An explicit two-axis witness. Both coordinates are sampled independently
   and uniformly, and polarity is redrawn once per episode. -/
def sn (b : Bool) : ℝ := if b then -1 else 1

def entry (h i j : Bool) : ℝ := if i = j then 1 else sn h

def label (h polarity i : Bool) : ℝ := sn polarity * (if i then sn h else 1)

def product (h donor polarity i j : Bool) : ℝ :=
  label h polarity i * label h polarity j * entry donor i j

noncomputable def twoRisk (h donor polarity : Bool) (β : ℝ) : ℝ :=
  (loss (β * product h donor polarity false false) +
   loss (β * product h donor polarity false true) +
   loss (β * product h donor polarity true false) +
   loss (β * product h donor polarity true true)) / 4

theorem charpoly (h : Bool) (x : ℝ) :
    (x - entry h false false) * (x - entry h true true) -
      entry h false true * entry h true false = x * (x - 2) := by
  cases h <;> simp [entry, sn] <;> ring

theorem signs (h p i j : Bool) :
    product h h p i j = 1 ∧ product h (!h) p i j = (if i = j then 1 else -1) := by
  cases h <;> cases p <;> cases i <;> cases j <;> simp [product, label, entry, sn]

theorem two_axis_gap (h p : Bool) (β : ℝ) :
    twoRisk h (!h) p β - twoRisk h h p β = β/2 := by
  unfold twoRisk
  simp only [(signs h p _ _).1, (signs h p _ _).2, if_true, Bool.false_eq_true,
    Bool.true_eq_false, if_false, mul_one, mul_neg_one, log_odds]
  ring

theorem strict_separation (h p : Bool) (β : ℝ) (pos : 0 < β) :
    twoRisk h h p β < twoRisk h (!h) p β := by
  linarith [two_axis_gap h p β]

end Separation
#print axioms Separation.charpoly
#print axioms Separation.signs
#print axioms Separation.two_axis_gap
#print axioms Separation.strict_separation
#print axioms Separation.first
#print axioms Separation.paired_first
#print axioms Separation.log_odds
#print axioms Separation.signed_loss
#print axioms Separation.split
#print axioms Separation.exchange
#print axioms Separation.moment
#print axioms Separation.angle
