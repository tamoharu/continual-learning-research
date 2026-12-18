import Mathlib.Data.Real.Basic
import Mathlib.Data.Finset.Max
import Mathlib.Data.Fintype.Prod
import Mathlib.Tactic.Linarith

namespace ContinualLearning.LipschitzIntervals

variable {G : Type*}

structure Pseudo (d : G → G → ℝ) : Prop where
  nonneg : ∀ i j, 0 ≤ d i j
  diagonal : ∀ i, d i i = 0
  symm : ∀ i j, d i j = d j i
  triangle : ∀ i j k, d i k ≤ d i j + d j k

def bound (strict : Bool) (x y : ℝ) : Prop := x ≤ y ∧ (strict = true → x < y)

def pairs (a : G → ℝ) (b : G → Option ℝ) (lo hi : G → Bool)
    (d : G → G → ℝ) (L : ℝ) : Prop :=
  ∀ i j u, b j = some u → bound (lo i || hi j) (a i) (u + L * d i j)

def feasible (a : G → ℝ) (b : G → Option ℝ) (lo hi : G → Bool)
    (d : G → G → ℝ) (L : ℝ) : Prop :=
  ∃ f : G → ℝ, (∀ i, 0 ≤ f i) ∧ (∀ i, bound (lo i) (a i) (f i)) ∧
    (∀ j u, b j = some u → bound (hi j) (f j) u) ∧
    ∀ i j, |f i - f j| ≤ L * d i j

variable {a : G → ℝ} {b : G → Option ℝ} {lo hi : G → Bool} {d : G → G → ℝ} {L : ℝ}

theorem necessary (hf : feasible a b lo hi d L) : pairs a b lo hi d L := by
  obtain ⟨f, _, lower, upper, lip⟩ := hf
  intro i j u hu
  obtain ⟨hl, sl⟩ := lower i
  obtain ⟨hr, sr⟩ := upper j u hu
  have step := (abs_le.mp (lip i j)).2
  refine ⟨by linarith, ?_⟩
  intro strict
  rcases Bool.or_eq_true_iff.mp strict with h | h
  · linarith [sl h]
  · linarith [sr h]

variable [Fintype G] [Nonempty G]

/-- Reserve one third of each strict slack, using 1 for unconstrained pairs. -/
theorem margin (hp : pairs a b lo hi d L) :
    ∃ ε : ℝ, 0 < ε ∧ ∀ i j u, b j = some u →
      a i + (if lo i then ε else 0) ≤ u - (if hi j then ε else 0) + L * d i j := by
  let cap : G × G → ℝ := fun p =>
    if lo p.1 || hi p.2 then
      match b p.2 with
      | none => 1
      | some u => (u + L * d p.1 p.2 - a p.1) / 3
    else 1
  have pos : ∀ p, 0 < cap p := by
    rintro ⟨i,j⟩
    dsimp [cap]
    split
    · next strict =>
      cases hu : b j with
      | none => exact zero_lt_one
      | some u => exact div_pos (sub_pos.mpr ((hp i j u hu).2 strict)) (by norm_num)
    · exact zero_lt_one
  obtain ⟨p, _, least⟩ := Finset.univ.exists_min_image cap Finset.univ_nonempty
  refine ⟨cap p, pos p, ?_⟩
  intro i j u hu
  have le := least (i,j) (Finset.mem_univ _)
  have closed := (hp i j u hu).1
  have ep := pos p
  generalize ht : cap p = ε at *
  cases hl : lo i <;> cases hh : hi j <;>
    simp [cap, hl, hh, hu] at le ⊢ <;> linarith only [le, closed, ep]

/-- The maximizing index witnesses the upper bound even when it is open. -/
theorem envelope (hd : Pseudo d) (hL : 0 ≤ L) (A : G → ℝ) :
    ∃ f : G → ℝ, (∀ j, A j ≤ f j) ∧ (∀ j, ∃ i, f j = A i - L * d i j) ∧
      ∀ j k, |f j - f k| ≤ L * d j k := by
  have maximum (j : G) : ∃ i, ∀ t, A t - L * d t j ≤ A i - L * d i j := by
    obtain ⟨i, _, h⟩ := Finset.univ.exists_max_image
      (fun t => A t - L * d t j) Finset.univ_nonempty
    exact ⟨i, fun t => h t (Finset.mem_univ _)⟩
  let m := fun j => Classical.choose (maximum j)
  let f := fun j => A (m j) - L * d (m j) j
  have dominates (j t : G) : A t - L * d t j ≤ f j :=
    Classical.choose_spec (maximum j) t
  have step (j k : G) : f j - f k ≤ L * d j k := by
    have tri := mul_le_mul_of_nonneg_left (hd.triangle (m j) j k) hL
    have aux := dominates k (m j)
    change A (m j) - L * d (m j) j - f k ≤ _
    linarith only [tri, aux]
  refine ⟨f, fun j => ?_, fun j => ⟨m j, rfl⟩, fun j k => abs_le.mpr ⟨?_, step j k⟩⟩
  · simpa [hd.diagonal] using dominates j j
  · have rev := step k j
    rw [hd.symm k j] at rev
    linarith only [rev]

theorem compatible_iff (hd : Pseudo d) (hL : 0 ≤ L) (ha : ∀ i, 0 ≤ a i) :
    pairs a b lo hi d L ↔ feasible a b lo hi d L := by
  refine ⟨fun hp => ?_, necessary⟩
  obtain ⟨ε, pos, close⟩ := margin hp
  let A := fun i => a i + (if lo i then ε else 0)
  obtain ⟨f, low, hit, lip⟩ := envelope hd hL A
  have lower (i : G) : bound (lo i) (a i) (f i) := by
    have h := low i
    cases hflag : lo i <;> simp [A, bound, hflag] at h ⊢
    · exact h
    · exact ⟨by linarith, by linarith⟩
  refine ⟨f, fun i => (ha i).trans (lower i).1, lower, ?_, lip⟩
  intro j u hu
  obtain ⟨i, he⟩ := hit j
  have h : A i ≤ u - (if hi j then ε else 0) + L * d i j := close i j u hu
  cases hflag : hi j <;> simp [bound, hflag] at h ⊢
  · linarith
  · exact ⟨by linarith, by linarith⟩

#print axioms necessary
#print axioms margin
#print axioms envelope
#print axioms compatible_iff

end ContinualLearning.LipschitzIntervals
