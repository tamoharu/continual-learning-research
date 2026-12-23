import ContinualLearning.Memory
import ContinualLearning.Types
import ContinualLearning.Unseen

/-! The optimization at q = 0 and the exact finite gain, including finite
shared randomness. No convergence or giant component hypotheses. -/
namespace ContinualLearning.ER
noncomputable section
open Prediction
open scoped Classical

variable {n : ℕ} {a b : ℝ} {G : Type} [Group G] [Fintype G]

theorem singleStateUpper {Ω Ξ S : Type} [Fintype Ω] [Fintype Ξ] [Subsingleton S]
    {A : Ω → Net n} {μ : Ω → ℝ} {B : Ξ → Net n} {ν : Ξ → ℝ}
    (first : Law A μ a) (second : Law B ν b) (hn : 1 < n)
    (enc : Write S G n) (dec : Read S G n) :
    success A μ B ν enc dec ≤ level (Fintype.card G) (links B ν) := by
  have hcard : 1 < (Fintype.card (Fin n) : ℝ) := by
    rw [Fintype.card_fin]
    exact_mod_cast hn
  have bound (c d : Net n) :
      test enc dec c d ≤ level (Fintype.card G) (pairMean (linked d)) := by
    apply (edgeOptimal (G := G) d hcard).2
    intro i j u v agree
    have same : transcript d u = transcript d v := by
      unfold transcript
      congr 1
      funext k l
      split
      · exact agree k l ‹_›
      · rfl
    simp only [same, Subsingleton.elim (enc (transcript c u)) (enc (transcript c v))]
  calc
    _ ≤ avg B ν (fun d => avg A μ (fun _ =>
          level (Fintype.card G) (pairMean (linked d)))) := by
        unfold success avg
        apply Finset.sum_le_sum
        intro y _
        apply mul_le_mul_of_nonneg_left _ (second.nonnegative y)
        apply Finset.sum_le_sum
        intro x _
        exact mul_le_mul_of_nonneg_left (bound _ _) (first.nonnegative x)
    _ = level (Fintype.card G) (links B ν) := by
        unfold links level avg
        simp only [← Finset.sum_mul, first.total, one_mul]
        simp only [mul_add, Finset.sum_add_distrib, ← Finset.sum_mul, second.total, one_mul]
        rw [Finset.mul_sum]
        congr 1
        apply Finset.sum_congr rfl
        intro y _
        ring

def coinLinks (p : ℝ) (n : ℕ) : ℝ :=
  links (coinGraph (V := Fin n)) (coinWeight p)

theorem zeroGreatest (G : Type) [Group G] [Fintype G] (hn : 1 < n)
    (ha : sparse a n ∈ Set.Icc (0:ℝ) 1) (hb : sparse b n ∈ Set.Icc (0:ℝ) 1) :
    IsGreatest (attainable G a b n 0)
      (level (Fintype.card G) (coinLinks (sparse b n) n)) := by
  have f := coinLaw (V := Fin n) ha.1 ha.2
  have s := coinLaw (V := Fin n) hb.1 hb.2
  obtain ⟨enc,dec,eq⟩ := emptyLower f s hn G
  constructor
  · rw [coinLinks, ← eq]
    exact deterministic (by simp) enc dec
  · intro x hx
    apply mix_bound hx
    intro S inst h e d
    haveI : Subsingleton S := Fintype.card_le_one_iff_subsingleton.mp (by simpa using h)
    exact singleStateUpper f s hn e d

abbrev Coins (n : ℕ) := Sym2 (Fin n) → Bool

def unionLinks (p r : ℝ) (n : ℕ) : ℝ :=
  links (fun w : Coins n × Coins n => coinGraph w.1 ⊔ coinGraph w.2)
    (fun w => coinWeight p w.1 * coinWeight r w.2)

theorem allGreatest (G : Type) [Group G] [Fintype G] (hn : 1 < n)
    (ha : sparse a n ∈ Set.Icc (0:ℝ) 1) (hb : sparse b n ∈ Set.Icc (0:ℝ) 1) :
    IsGreatest (⋃ q, attainable G a b n q)
      (level (Fintype.card G) (unionLinks (sparse a n) (sparse b n) n)) := by
  have f := coinLaw (V := Fin n) ha.1 ha.2
  have s := coinLaw (V := Fin n) hb.1 hb.2
  obtain ⟨enc,dec,eq⟩ := completeLower f s hn G
  constructor
  · rw [unionLinks, ← eq]
    exact Set.mem_iUnion.mpr ⟨bits G n,
      deterministic (Nat.le_pow_clog (by decide : 1 < 2) _) enc dec⟩
  · intro x hx
    obtain ⟨q,hx⟩ := Set.mem_iUnion.mp hx
    exact mix_bound hx fun _ e d => completeUpper f s hn e d

theorem exactFiniteGain (G : Type) [Group G] [Fintype G] (hn : 1 < n)
    (ha : sparse a n ∈ Set.Icc (0:ℝ) 1) (hb : sparse b n ∈ Set.Icc (0:ℝ) 1) :
    unrestricted G a b n - optimum G a b n 0 =
      (1 - 1 / (Fintype.card G:ℝ)) *
      (unionLinks (sparse a n) (sparse b n) n - coinLinks (sparse b n) n) := by
  rw [unrestricted, optimum, (allGreatest G hn ha hb).csSup_eq,
    (zeroGreatest G hn ha hb).csSup_eq]
  unfold level
  ring

end
end ContinualLearning.ER
