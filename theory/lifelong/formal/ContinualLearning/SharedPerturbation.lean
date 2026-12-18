import Mathlib.Data.Real.Basic
import Mathlib.Data.Finset.Lattice.Fold
import Mathlib.Data.Fintype.Basic
import Mathlib.Tactic.Linarith

namespace ContinualLearning.SharedPerturbation

noncomputable section
open Finset
variable {I : Type*} [Fintype I] [Nonempty I]

def peak (Y : I → ℝ) : ℝ := univ.sup' univ_nonempty Y

def box (δ : ℝ) (e : I → ℝ) : Prop := ∀ i, |e i| ≤ δ

def gap (Y Z e : I → ℝ) : ℝ :=
  peak (fun i => Y i + e i) - peak (fun i => Z i + e i)

def candidate (Y Z : I → ℝ) (δ : ℝ) (i : I) : ℝ :=
  max (Y i - Z i) (peak Y - Z i - 2 * δ)

def worst (Y Z : I → ℝ) (δ : ℝ) : ℝ :=
  univ.inf' univ_nonempty (candidate Y Z δ)

theorem le_peak (Y : I → ℝ) (i : I) : Y i ≤ peak Y :=
  le_sup' Y (mem_univ i)

theorem peak_at (Y : I → ℝ) : ∃ i, peak Y = Y i := by
  obtain ⟨i, _, hi⟩ := exists_mem_eq_sup' univ_nonempty Y
  exact ⟨i, hi⟩

variable (Y Z : I → ℝ) {δ scale : ℝ}

theorem lower {e : I → ℝ} (he : box δ e) : worst Y Z δ ≤ gap Y Z e := by
  obtain ⟨i, hi⟩ := peak_at (fun k => Z k + e k)
  obtain ⟨j, hj⟩ := peak_at Y
  unfold gap
  rw [hi]
  refine le_trans (inf'_le (candidate Y Z δ) (mem_univ i)) ?_
  unfold candidate
  apply max_le
  · linarith only [le_peak (fun k => Y k + e k) i]
  · linarith only [hj, le_peak (fun k => Y k + e k) j,
      (abs_le.mp (he i)).2, (abs_le.mp (he j)).1]

/-- Raising the selected coordinate and lowering the others suffices.
The selected coordinate need not be an argmax of either unperturbed score. -/
theorem attained (hδ : 0 ≤ δ) : ∃ e, box δ e ∧ gap Y Z e = worst Y Z δ := by
  classical
  obtain ⟨i, _, hi⟩ := exists_mem_eq_inf' univ_nonempty (candidate Y Z δ)
  let e : I → ℝ := fun k => if k = i then δ else -δ
  have inside : box δ e := by
    intro k
    unfold e
    split <;> simp [abs_of_nonneg hδ]
  refine ⟨e, inside, le_antisymm ?_ (lower Y Z inside)⟩
  obtain ⟨j, hj⟩ := peak_at (fun k => Y k + e k)
  have hz : Z i + δ ≤ peak (fun k => Z k + e k) := by
    simpa only [e, if_pos rfl] using le_peak (fun k => Z k + e k) i
  unfold gap worst
  rw [hj, hi]
  unfold candidate
  by_cases h : j = i
  · apply le_max_of_le_left
    rw [h, show e i = δ by simp [e]]
    linarith only [hz]
  · apply le_max_of_le_right
    rw [show e j = -δ by simp [e, h]]
    linarith only [hz, le_peak Y j]

theorem weak_iff (hδ : 0 ≤ δ) (hscale : 0 ≤ scale) (h : ℝ) :
    (∀ e, box δ e → h ≤ scale * gap Y Z e) ↔ h ≤ scale * worst Y Z δ := by
  constructor
  · intro all
    obtain ⟨e, he, eq⟩ := attained Y Z hδ
    rw [← eq]
    exact all e he
  · exact fun hw _ he => hw.trans (mul_le_mul_of_nonneg_left (lower Y Z he) hscale)

theorem strict_iff (hδ : 0 ≤ δ) (hscale : 0 ≤ scale) (h : ℝ) :
    (∀ e, box δ e → h < scale * gap Y Z e) ↔ h < scale * worst Y Z δ := by
  constructor
  · intro all
    obtain ⟨e, he, eq⟩ := attained Y Z hδ
    rw [← eq]
    exact all e he
  · exact fun hw _ he => hw.trans_le (mul_le_mul_of_nonneg_left (lower Y Z he) hscale)

#print axioms le_peak
#print axioms peak_at
#print axioms lower
#print axioms attained
#print axioms weak_iff
#print axioms strict_iff

end
end ContinualLearning.SharedPerturbation
