import Mathlib.Data.Fintype.BigOperators
import Mathlib.Data.Fintype.Prod
import Mathlib.Data.Fintype.Sets
import Mathlib.Algebra.BigOperators.Ring.Finset

namespace ContinualLearning.PairedAccuracy
open Finset

-- time=false is before correction. copy=false is the first of the two examples.
def gold (time : Bool) : Fin 3 := if time then 1 else 0
def base : Fin 3 := 2
def updated (bit copy time : Bool) : Fin 3 :=
  if copy ^^ (bit && time) then 1 else 0

theorem construction :
    (updated true false false, updated true false true) = (0,1) ∧
    (updated true true false, updated true true true) = (1,0) ∧
    (updated false false false, updated false false true) = (0,0) ∧
    (updated false true false, updated false true true) = (1,1) ∧
    (base, gold false, gold true) = (2,0,1) := by decide

def category (bit copy time : Bool) : Bool × Bool :=
  (base == gold time, updated bit copy time == gold time)

def chooseAnswer (bit copy time useUpdate : Bool) : Fin 3 :=
  if useUpdate then updated bit copy time else base

def hit (bit copy before after : Bool) : ℕ :=
  if chooseAnswer bit copy false before = gold false ∧
     chooseAnswer bit copy true after = gold true then 1 else 0

theorem local_hist (b t : Bool) (c : Bool × Bool) :
    (∑ k : Bool, if category b k t = c then (1:ℕ) else 0) =
      if c.1 then 0 else 1 := by
  rw [Fintype.sum_bool]
  obtain ⟨u,v⟩ := c
  cases b <;> cases t <;> cases u <;> cases v <;> decide

theorem local_hits (b u v : Bool) :
    (∑ k : Bool, hit b k u v) = if u && v && b then 1 else 0 := by
  rw [Fintype.sum_bool]
  cases b <;> cases u <;> cases v <;> decide

abbrev Edge (I : Type*) [LinearOrder I] := {p : I × I // p.1 ≤ p.2}
variable {I : Type*} [LinearOrder I] [Fintype I]

def groupAt (p : Edge I) (time : Bool) := if time then p.val.2 else p.val.1

def hist (B : Edge I → Bool) (time : Bool) (i : I) (c : Bool × Bool) : ℕ :=
  ∑ p, if groupAt p time = i then
    ∑ k : Bool, if category (B p) k time = c then 1 else 0
  else 0

theorem invariant (B C : Edge I → Bool) (time : Bool) (i : I) (c : Bool × Bool) :
    hist B time i c = hist C time i c := by
  simp only [hist, local_hist]

def score (B : Edge I → Bool) (S : Finset I) : ℕ :=
  ∑ p, ∑ k : Bool, hit (B p) k (decide (p.val.1 ∈ S)) (decide (p.val.2 ∈ S))

def inside (S : Finset I) : Finset (Edge I) :=
  univ.filter fun p => p.val.1 ∈ S ∧ p.val.2 ∈ S

theorem score_sum (B : Edge I → Bool) (S : Finset I) :
    score B S = ∑ p ∈ inside S, if B p then 1 else 0 := by
  unfold score inside
  rw [sum_filter]
  apply sum_congr rfl
  intro p _
  rw [local_hits]
  simp [ite_and]

theorem score_count (B : Edge I → Bool) (S : Finset I) :
    score B S = ((inside S).filter fun p => B p = true).card := by
  simp only [score_sum, sum_boole, Nat.cast_id]

theorem recover {B C : Edge I → Bool} {S : Finset I} (eq : score B S = score C S)
    (p : Edge I) (hp : p ∈ inside S)
    (rest : ∀ q ∈ inside S, q ≠ p → B q = C q) : B p = C p := by
  rw [score_sum, score_sum, ← add_sum_erase _ _ hp, ← add_sum_erase _ _ hp] at eq
  have same : (∑ q ∈ (inside S).erase p, if B q then (1:ℕ) else 0) =
      ∑ q ∈ (inside S).erase p, if C q then 1 else 0 := by
    apply sum_congr rfl
    intro q hq
    obtain ⟨ne, mem⟩ := mem_erase.mp hq
    rw [rest q mem ne]
  rw [same] at eq
  have h := Nat.add_right_cancel eq
  cases hb : B p <;> cases hc : C p <;> simp [hb, hc] at h ⊢

theorem identify (B C : Edge I → Bool)
    (same : ∀ S : Finset I, S.card ≤ 2 → score B S = score C S) : B = C := by
  have diag (i : I) : B ⟨(i,i),le_rfl⟩ = C ⟨(i,i),le_rfl⟩ := by
    apply recover (same {i} (by simp)) _ (by simp [inside])
    intro q hq ne
    simp [inside] at hq
    exact (ne (Subtype.ext (Prod.ext hq.1 hq.2))).elim
  funext p
  obtain ⟨⟨i,j⟩, hij⟩ := p
  have card : #{i,j} ≤ 2 := (card_insert_le i {j}).trans (by simp)
  apply recover (same {i,j} card) _ (by simp [inside])
  rintro ⟨⟨u,v⟩, huv⟩ hq ne
  change i ≤ j at hij
  change u ≤ v at huv
  simp [inside] at hq
  rcases hq with ⟨rfl | rfl, rfl | rfl⟩
  · exact diag _
  · exact (ne rfl).elim
  · have e := le_antisymm huv hij
    subst_vars
    exact diag _
  · exact diag _

#print axioms construction
#print axioms local_hist
#print axioms local_hits
#print axioms invariant
#print axioms score_sum
#print axioms score_count
#print axioms recover
#print axioms identify

end ContinualLearning.PairedAccuracy
