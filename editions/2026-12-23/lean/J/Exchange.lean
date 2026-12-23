import Mathlib.Data.Real.Basic
import Mathlib.Algebra.BigOperators.Ring.Finset
import Mathlib.Tactic.Linarith
import Mathlib.Tactic.Ring
import Mathlib.Tactic.NormNum

/- Finite paired readouts. The index can concatenate both destinations and all queries.
   Midpoint readouts must be attainable only for a deployment interpretation. -/
namespace Exchange

variable {ι : Type*}

def loss (s : Finset ι) (w y x : ι → ℝ) : ℝ :=
  ∑ i ∈ s, w i * (x i - y i)^2

noncomputable def mid (a b : ι → ℝ) : ι → ℝ := fun i => (a i + b i) / 2

theorem perturbation (s : Finset ι) (w y a b : ι → ℝ) :
    loss s w y b - loss s w y a =
    ∑ i ∈ s, w i * (2 * (a i - y i) * (b i - a i) + (b i - a i)^2) := by
  unfold loss
  rw [← Finset.sum_sub_distrib]
  apply Finset.sum_congr rfl
  intro i _
  ring

theorem midpoint_identity (s : Finset ι) (w y a b : ι → ℝ) :
    4 * (loss s w y (mid a b) - loss s w y a) =
    2 * (loss s w y b - loss s w y a) - loss s w a b := by
  unfold loss mid
  rw [← Finset.sum_sub_distrib, Finset.mul_sum, ← Finset.sum_sub_distrib,
      Finset.mul_sum, ← Finset.sum_sub_distrib]
  apply Finset.sum_congr rfl
  intro i _
  ring

theorem fixed_decomposition (s : Finset ι) (w y a b c : ι → ℝ) :
    loss s w y c - loss s w y a =
      (loss s w y b - loss s w y a) / 2 - loss s w a b / 4 +
      (loss s w y c - loss s w y (mid a b)) := by
  linarith only [midpoint_identity s w y a b]

theorem midpoint_test (s : Finset ι) (w y a b : ι → ℝ) :
    loss s w y a < loss s w y (mid a b) ↔
    loss s w a b < 2 * (loss s w y b - loss s w y a) := by
  constructor <;> intro h <;> linarith only [midpoint_identity s w y a b, h]

theorem required_swap (s : Finset ι) (w y a b c : ι → ℝ) (margin : ℝ)
    (hc : loss s w y c ≤ loss s w y (mid a b))
    (h : margin ≤ loss s w y c - loss s w y a) :
    2 * margin + loss s w a b / 2 ≤ loss s w y b - loss s w y a := by
  linarith only [hc, h, midpoint_identity s w y a b]

theorem blind (s : Finset ι) (w y a b : ι → ℝ)
    (h : ∀ i ∈ s, a i = b i) :
    loss s w y b - loss s w y a = 0 := by
  apply sub_eq_zero.mpr
  apply Finset.sum_congr rfl
  intro i hi
  rw [h i hi]

-- Two destinations with unit features, common gain applied at each.
noncomputable def pair (x z : ℝ) : ℝ := ((x - 4)^2 + (z - 6)^2) / 2

theorem swap_not_sufficient :
    pair 8 2 - pair 2 8 = 12 ∧ pair 5 5 - pair 2 8 = -3 := by
  norm_num [pair]

theorem beating_a_baseline_not_sufficient :
    pair 1 1 - pair 5 5 = 16 ∧ pair 5 5 - pair 5 5 = 0 := by
  norm_num [pair]

end Exchange

#print axioms Exchange.perturbation
#print axioms Exchange.midpoint_identity
#print axioms Exchange.fixed_decomposition
#print axioms Exchange.midpoint_test
#print axioms Exchange.required_swap
#print axioms Exchange.blind
#print axioms Exchange.swap_not_sufficient
#print axioms Exchange.beating_a_baseline_not_sufficient
