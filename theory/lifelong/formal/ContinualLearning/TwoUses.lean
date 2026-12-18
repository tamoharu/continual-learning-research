import Mathlib.Data.Real.Basic
import Mathlib.Data.Fintype.BigOperators
import Mathlib.Algebra.Order.BigOperators.Group.Finset
import Mathlib.Tactic.Linarith

namespace ContinualLearning.TwoUses
open Finset

abbrev X := Fin 8 × Fin 3
abbrev S := Fin 8

def R (E : X → S) (D : S → X) : ℕ := ∑ x, if (D (E x)).1 = x.1 then 1 else 0
def T (E : X → S) (D : S → X) : ℕ := ∑ x, if (D (E x)).2 = x.2 then 1 else 0

theorem counts (E : X → S) (D : S → X) :
    R E D ≤ 24 ∧ T E D ≤ 24 ∧ R E D + T E D ≤ 32 := by
  have size : (∑ _ : X, (1 : ℕ)) = 24 := by simp [X]
  have both : (∑ x : X, ∑ i : S, if x = D i then (1 : ℕ) else 0) = 8 := by
    rw [sum_comm]
    simp [S]
  unfold R T
  refine ⟨le_trans (sum_le_sum ?_) size.le, le_trans (sum_le_sum ?_) size.le, ?_⟩
  · intro x _
    split <;> decide
  · intro x _
    split <;> decide
  · rw [← sum_add_distrib]
    calc
      _ ≤ ∑ x : X, (1 + ∑ i : S, if x = D i then 1 else 0) := by
        apply sum_le_sum
        intro x _
        split <;> split <;> try omega
        next h1 h2 =>
          have eq : x = D (E x) := (Prod.ext h1 h2).symm
          have h := single_le_sum (f := fun i => if x = D i then (1 : ℕ) else 0)
            (fun _ _ => Nat.zero_le _) (mem_univ (E x))
          dsimp only at h
          rw [if_pos eq] at h
          exact Nat.add_le_add_left h _
      _ = 32 := by rw [sum_add_distrib, size, both]

theorem upper (E : X → S) (D : S → X) (w : ℝ) (hw : 0 ≤ w) (hw' : w ≤ 1) :
    w * R E D + (1-w) * T E D ≤ 8 + 16 * max w (1-w) := by
  obtain ⟨hr, ht, hb⟩ := counts E D
  have r : (R E D : ℝ) ≤ 24 := by exact_mod_cast hr
  have t : (T E D : ℝ) ≤ 24 := by exact_mod_cast ht
  have b : (R E D : ℝ) + T E D ≤ 32 := by exact_mod_cast hb
  rcases le_total w (1-w) with h | h
  · rw [max_eq_right h]
    linarith only [mul_le_mul_of_nonneg_left b hw,
      mul_le_mul_of_nonneg_left t (sub_nonneg.mpr h)]
  · rw [max_eq_left h]
    linarith only [mul_le_mul_of_nonneg_left b (sub_nonneg.mpr hw'),
      mul_le_mul_of_nonneg_left r (sub_nonneg.mpr h)]

def col (i : S) : Fin 3 := ⟨i.val % 3, Nat.mod_lt _ (by decide)⟩
def decode (i : S) : X := (i, col i)
def rowFirst (x : X) : S := x.1
def colFirst (x : X) : S :=
  if col x.1 = x.2 then x.1 else ⟨x.2.val, by omega⟩

theorem col_correct (i : S) (j : Fin 3) : col (colFirst (i,j)) = j := by
  simp only [colFirst]
  split
  · assumption
  · exact Fin.ext (Nat.mod_eq_of_lt j.isLt)

theorem row_correct_iff (i : S) (j : Fin 3) : colFirst (i,j) = i ↔ col i = j := by
  constructor
  · intro h
    rw [← h]
    exact col_correct i j
  · intro h
    simp [colFirst, h]

theorem totals :
    R rowFirst decode = 24 ∧ T rowFirst decode = 8 ∧
    R colFirst decode = 8 ∧ T colFirst decode = 24 := by
  simp [R, T, Fintype.sum_prod_type, decode, rowFirst, row_correct_iff, col_correct, X, @eq_comm (Fin 3) (col _)]

theorem shared : ∃ D : S → X, ∃ E₀ E₁ : X → S,
    R E₀ D = 24 ∧ T E₀ D = 8 ∧ R E₁ D = 8 ∧ T E₁ D = 24 :=
  ⟨decode, rowFirst, colFirst, totals⟩

theorem sharp (w : ℝ) : ∃ E : X → S,
    w * R E decode + (1-w) * T E decode = 8 + 16 * max w (1-w) := by
  obtain ⟨hr, ht, hr', ht'⟩ := totals
  rcases le_total w (1-w) with h | h
  · refine ⟨colFirst, ?_⟩
    rw [hr', ht', max_eq_right h]
    push_cast
    linarith
  · refine ⟨rowFirst, ?_⟩
    rw [hr, ht, max_eq_left h]
    push_cast
    linarith

#print axioms counts
#print axioms upper
#print axioms col_correct
#print axioms row_correct_iff
#print axioms totals
#print axioms shared
#print axioms sharp

end ContinualLearning.TwoUses
