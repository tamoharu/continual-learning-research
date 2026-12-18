import Mathlib.Data.Real.Sqrt
import Mathlib.Tactic.Linarith
import Mathlib.Tactic.Ring

namespace ContinualLearning.OverrideTree

noncomputable section
open scoped Classical
variable {ι : Type} [Fintype ι]

def energy (a : ι → ℝ) : ℝ := ∑ i, a i ^ 2

def weight (a b : ι → ℝ) : ℝ :=
  (energy a + energy b -
    Real.sqrt ((energy a + energy b)^2 - 4 * (∑ i, a i * b i)^2)) / 2

/-- Cauchy–Schwarz on the smaller and larger squares, keeping the signed product. -/
theorem pair (a b : ι → ℝ) :
    weight a b ≤ ∑ i, min (a i ^ 2) (b i ^ 2) := by
  let f := fun i => min (a i ^ 2) (b i ^ 2)
  let g := fun i => max (a i ^ 2) (b i ^ 2)
  have cs := Finset.sum_sq_le_sum_mul_sum_of_sq_le_mul
    (r := fun i => a i * b i) (f := f) (g := g) Finset.univ
    (fun i _ => le_min (sq_nonneg _) (sq_nonneg _))
    (fun i _ => le_max_of_le_left (sq_nonneg _)) (by
      intro i _
      dsimp [f, g]
      rcases le_total (a i ^ 2) (b i ^ 2) with h | h
      · rw [min_eq_left h, max_eq_right h, mul_pow]
      · rw [min_eq_right h, max_eq_left h, mul_pow, mul_comm])
  have e : energy a + energy b = (∑ i, f i) + ∑ i, g i := by
    unfold energy
    rw [← Finset.sum_add_distrib, ← Finset.sum_add_distrib]
    exact Finset.sum_congr rfl fun i _ => (min_add_max _ _).symm
  unfold weight
  rw [e]
  have h : (∑ i, g i) - (∑ i, f i) ≤
      Real.sqrt (((∑ i, f i) + ∑ i, g i)^2 - 4 * (∑ i, a i * b i)^2) := by
    apply Real.le_sqrt_of_sq_le
    linarith only [cs]
  change _ ≤ ∑ i, f i
  linarith only [h]

#print axioms pair

variable {V : Type} {vs : List V} {es : List (V × V)}

/-- A fresh vertex attaches to one earlier vertex. Scores need not be distinct. -/
inductive Tree : List V → List (V × V) → Prop where
  | root (x : V) : Tree [x] []
  | leaf {xs edges x p} (prev : Tree xs edges) (fresh : x ∉ xs) (parent : p ∈ xs) :
      Tree (x :: xs) ((x,p) :: edges)

variable (s : V → ι → ℝ)

def cost (xs : List V) (edges : List (V × V)) (i : ι) : ℝ :=
  (xs.map fun x => s x i ^ 2).sum -
    (edges.map fun e => min (s e.1 i ^ 2) (s e.2 i ^ 2)).sum

omit [Fintype ι] in
theorem cost_leaf (x p : V) (i : ι) :
    cost s (x :: vs) ((x,p) :: es) i =
      cost s vs es i + s x i ^ 2 - min (s x i ^ 2) (s p i ^ 2) := by
  simp only [cost, List.map_cons, List.sum_cons]
  ring

omit [Fintype ι] in
theorem row (t : Tree vs es) (i : ι) :
    0 ≤ cost s vs es i ∧ ∀ x ∈ vs, s x i ^ 2 ≤ cost s vs es i := by
  induction t with
  | root x => simp [cost, sq_nonneg]
  | @leaf xs edges x p _ _ hp ih =>
    rw [cost_leaf]
    have grow : cost s xs edges i ≤
        cost s xs edges i + s x i ^ 2 - min (s x i ^ 2) (s p i ^ 2) := by
      linarith only [min_le_left (s x i ^ 2) (s p i ^ 2)]
    refine ⟨ih.1.trans grow, ?_⟩
    intro y hy
    rcases List.mem_cons.mp hy with rfl | h
    · linarith only [ih.2 p hp, min_le_right (s y i ^ 2) (s p i ^ 2)]
    · exact (ih.2 y h).trans grow

theorem total (t : Tree vs es) :
    (∑ i, cost s vs es i) ≤
      (vs.map fun x => energy (s x)).sum - (es.map fun e => weight (s e.1) (s e.2)).sum := by
  induction t with
  | root x => simp [cost, energy]
  | @leaf xs edges x p _ _ _ ih =>
    simp only [cost_leaf, Finset.sum_sub_distrib, Finset.sum_add_distrib,
      List.map_cons, List.sum_cons]
    have h := pair (s x) (s p)
    unfold energy
    unfold energy at ih
    linarith only [ih, h]

theorem fired (t : Tree vs es) :
    (∑ i, if ∃ x ∈ vs, 1 ≤ |s x i| then (1 : ℝ) else 0) ≤
      (vs.map fun x => energy (s x)).sum - (es.map fun e => weight (s e.1) (s e.2)).sum := by
  refine le_trans (Finset.sum_le_sum ?_) (total s t)
  intro i _
  split
  · next h =>
      obtain ⟨x, hx, h⟩ := h
      apply le_trans _ ((row s t i).2 x hx)
      simpa using pow_le_pow_left₀ (by norm_num : (0 : ℝ) ≤ 1) h 2
  · exact (row s t i).1

#print axioms cost_leaf
#print axioms row
#print axioms total
#print axioms fired

end
end ContinualLearning.OverrideTree
