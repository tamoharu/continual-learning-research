import Mathlib.Tactic.FieldSimp
import Mathlib.Data.Rat.Cast.Order
import Mathlib.Tactic.Linarith
import Mathlib.Data.Fintype.BigOperators
import Mathlib.Data.Fintype.Pi
import Mathlib.Algebra.BigOperators.Fin
import Mathlib.Algebra.Order.BigOperators.Group.Finset
import Mathlib.Tactic.FinCases
import Mathlib.Tactic.NormNum

namespace ContinualLearning.StreamingBits
open Finset
abbrev Word (n : ℕ) := Fin n → Bool
variable {n : ℕ} {S : Type} [Fintype S]

def dist (x y : Word n) : ℕ := ∑ i, if x i = y i then 0 else 1
def cost (E : Word n → S) (D : S → Word n) := ∑ x, dist x (D (E x))

theorem counting (E : Word n → S) (D : S → Word n) :
    Fintype.card (Word n) ≤ cost E D + Fintype.card S ∧
    (cost E D + Fintype.card S = Fintype.card (Word n) →
      ∀ x, dist x (D (E x)) ≤ 1) := by
  let f := fun x => dist x (D (E x)) + ∑ s, if x = D s then 1 else 0
  have tot : ∑ x, f x = cost E D + Fintype.card S := by
    unfold f
    rw [sum_add_distrib, sum_comm (f := fun x s => if x = D s then (1:ℕ) else 0)]
    simp [cost]
  have one : ∀ x, 1 ≤ f x := by
    intro x
    by_cases h : x = D (E x)
    · have hh := single_le_sum (f := fun s => if x = D s then (1:ℕ) else 0)
        (fun _ _ => Nat.zero_le _) (mem_univ (E x))
      dsimp only at hh
      rw [if_pos h] at hh
      exact hh.trans (Nat.le_add_left _ _)
    · obtain ⟨i, hi⟩ := Function.ne_iff.mp h
      have hh := single_le_sum (f := fun j => if x j = D (E x) j then (0:ℕ) else 1)
        (fun _ _ => Nat.zero_le _) (mem_univ i)
      dsimp only at hh
      rw [if_neg hi] at hh
      exact hh.trans (Nat.le_add_right _ _)
  rw [← tot]
  constructor
  · simpa using sum_le_sum (s := univ) (fun x _ => one x)
  · intro he x
    by_contra! h
    have lt : (∑ _ : Word n, (1:ℕ)) < ∑ y, f y :=
      sum_lt_sum (fun y _ => one y) ⟨x, mem_univ _, h.trans_le (Nat.le_add_right _ _)⟩
    simp [he] at lt

def tri (a b c : Bool) : Word 3 := fun i => if i = 0 then a else if i = 1 then b else c

theorem batch (E : Word 3 → Bool) (D : Bool → Word 3) :
    6 ≤ cost E D ∧ (cost E D = 6 → ∀ x, dist x (D (E x)) ≤ 1) := by
  have h := counting E D
  simp [Word] at h
  exact ⟨by omega, fun he => h.2 (by omega)⟩

def diff (a b c d e f : Bool) : ℕ :=
  (if a = d then 0 else 1) + (if b = e then 0 else 1) + (if c = f then 0 else 1)

theorem coords (x y : Word 3) :
    dist x y = diff (x 0) (x 1) (x 2) (y 0) (y 1) (y 2) := Fin.sum_univ_three _

set_option maxHeartbeats 800000 in
theorem opposite_bits : ∀ a b c d e f : Bool,
    (∀ i j k : Bool, diff i j k a b c ≤ 1 ∨ diff i j k d e f ≤ 1) →
      d = !a ∧ e = !b ∧ f = !c := by decide

theorem equality (E : Word 3 → Bool) (D : Bool → Word 3) (he : cost E D = 6) :
    (∀ i, D true i = !(D false i)) ∧
    ∀ x, dist x (D (E x)) < dist x (D (!(E x))) := by
  have cover := (batch E D).2 he
  have opp := opposite_bits (D false 0) (D false 1) (D false 2)
    (D true 0) (D true 1) (D true 2) (by
      intro i j k
      have h := cover (tri i j k)
      rw [coords] at h
      cases hE : E (tri i j k) <;> rw [hE] at h
      · exact Or.inl h
      · exact Or.inr h)
  have flip : ∀ i, D true i = !(D false i) := by
    intro i
    fin_cases i
    · exact opp.1
    · exact opp.2.1
    · exact opp.2.2
  refine ⟨flip, fun x => ?_⟩
  have sum : dist x (D (E x)) + dist x (D (!(E x))) = 3 := by
    unfold dist
    rw [← sum_add_distrib]
    calc
      _ = ∑ _ : Fin 3, (1:ℕ) := by
        apply sum_congr rfl
        intro i _
        cases E x <;> simp only [Bool.not_true, Bool.not_false, flip] <;>
          cases x i <;> cases D false i <;> decide
      _ = 3 := by simp
  have := cover x
  omega

def stream (h g : Bool × Bool → Bool) (x : Word 3) := g (h (x 0, x 1), x 2)

theorem stream_lower (h g : Bool × Bool → Bool) (D : Bool → Word 3) :
    7 ≤ cost (stream h g) D := by
  by_contra! hlt
  have hb := (batch (stream h g) D).1
  have he : cost (stream h g) D = 6 := by omega
  have flip := (equality _ _ he).1
  let a := D false 0
  let b := D false 1
  let c := D false 2
  have forced (i j k : Bool) : diff i j k
      (if g (h (i,j),k) then !a else a)
      (if g (h (i,j),k) then !b else b)
      (if g (h (i,j),k) then !c else c) ≤ 1 := by
    have t := (batch _ _).2 he (tri i j k)
    rw [coords] at t
    change diff i j k (D (g (h (i,j),k)) 0) (D (g (h (i,j),k)) 1)
      (D (g (h (i,j),k)) 2) ≤ 1 at t
    cases e : g (h (i,j),k) <;> rw [e] at t
    · exact t
    · rw [flip, flip, flip] at t
      exact t
  have bot : g (h (a,b),!c) = false := by
    have t := forced a b (!c)
    cases e : g (h (a,b),!c) <;> simp [e, diff] at t ⊢
  have mid1 : g (h (a,!b),!c) = true := by
    have t := forced a (!b) (!c)
    cases e : g (h (a,!b),!c) <;> simp [e, diff] at t ⊢
  have mid0 : g (h (a,!b),c) = false := by
    have t := forced a (!b) c
    cases e : g (h (a,!b),c) <;> simp [e, diff] at t ⊢
  have top : ∀ k, g (h (!a,!b),k) = true := by
    intro k
    have t := forced (!a) (!b) k
    cases e : g (h (!a,!b),k) <;> simp [e, diff] at t ⊢
    omega
  have three : ∀ p q r : Bool, p = q ∨ p = r ∨ q = r := by decide
  rcases three (h (a,b)) (h (a,!b)) (h (!a,!b)) with e | e | e
  · rw [e, mid1] at bot
    cases bot
  · rw [e, top] at bot
    cases bot
  · rw [e, top] at mid0
    cases mid0

def cube : (Bool × Bool × Bool) ≃ Word 3 where
  toFun p := tri p.1 p.2.1 p.2.2
  invFun x := (x 0,x 1,x 2)
  left_inv _ := rfl
  right_inv x := by funext i; fin_cases i <;> rfl

def maj (x : Word 3) := (x 0 && x 1) || ((x 0 || x 1) && x 2)
def repeatBit (b : Bool) : Word 3 := fun _ => b
def step (p : Bool × Bool) := !p.1 && p.2
def tied := stream (fun p => step (step (false,p.1),p.2)) step

theorem examples :
    cost maj repeatBit = 6 ∧
    cost (stream (fun p => p.1 && p.2) (fun p => p.1 || p.2)) repeatBit = 7 ∧
    cost tied (fun b => tri b (!b) b) = 7 := by
  have expand (f : Word 3 → ℕ) : ∑ x, f x = ∑ p, f (cube p) := (cube.sum_comp f).symm
  unfold cost
  simp only [expand, Fintype.sum_prod_type, Fintype.sum_bool, coords]
  decide

-- The second and third arguments are decisions to change on contradiction and agreement.
def loss (t accept change : Bool) : ℚ :=
  if t then (if accept then 0.0975 else 0.2175) + (if change then 0.6525 else 0.0325)
  else (if accept then 0.2775 else 0.1575) + (if change then 0.4725 else 0.0925)

def base (t : Bool) : ℚ := if t then 0.13 else 0.25

theorem table (t a : Bool) :
    loss t a false < loss t a true ∧
    loss t a false = base t + 0.12 * ↑(if t = a then (0:ℕ) else 1) := by
  cases t <;> cases a <;> norm_num [loss, base]

def invert (n : ℕ) : Word n ≃ Word n where
  toFun x i := !(x i)
  invFun x i := !(x i)
  left_inv x := by funext i; exact Bool.not_not _
  right_inv x := by funext i; exact Bool.not_not _

theorem balanced (i : Fin n) :
    (∑ x : Word n, base (x i)) = (Fintype.card (Word n) : ℚ) * 0.19 := by
  have pair (x : Word n) : base (x i) + base (invert n x i) = 0.38 := by
    change base (x i) + base (!(x i)) = _
    cases x i <;> norm_num [base]
  have h := sum_congr (s₁ := univ) rfl (fun x _ => pair x)
  rw [sum_add_distrib, (invert n).sum_comp (fun x => base (x i))] at h
  simp only [sum_const, card_univ, nsmul_eq_mul] at h
  linarith

def risk (E : Word n → S) (D : S → Word n) : ℚ :=
  (∑ x, ∑ i, loss (x i) (D (E x) i) false) / ((Fintype.card (Word n) : ℚ) * n)

omit [Fintype S] in
theorem risk_formula (hn : 0 < n) (E : Word n → S) (D : S → Word n) :
    risk E D = 0.19 + 0.12 * ((cost E D : ℚ) / ((Fintype.card (Word n) : ℚ) * n)) := by
  have total : (∑ x : Word n, ∑ i, base (x i)) =
      (n:ℚ) * ((Fintype.card (Word n) : ℚ) * 0.19) := by
    rw [sum_comm]
    simp only [balanced, sum_const, card_univ, Fintype.card_fin, nsmul_eq_mul]
  unfold risk cost dist
  simp only [(table _ _).2, sum_add_distrib, total, ← mul_sum, Nat.cast_sum]
  have hc : (Fintype.card (Word n) : ℚ) ≠ 0 := by exact_mod_cast Fintype.card_ne_zero
  have nz : (n:ℚ) ≠ 0 := by exact_mod_cast hn.ne'
  field_simp

theorem rates (E : Word 3 → Bool) (D : Bool → Word 3) :
    (cost E D = 6 → risk E D = 0.22) ∧ (cost E D = 7 → risk E D = 0.225) ∧
    (6 ≤ cost E D → 0.22 ≤ risk E D) ∧ (7 ≤ cost E D → 0.225 ≤ risk E D) := by
  rw [risk_formula (by decide)]
  have size : Fintype.card (Word 3) = 8 := by simp [Word]
  rw [size]
  refine ⟨fun h => ?_, fun h => ?_, fun h => ?_, fun h => ?_⟩
  · norm_num [h]
  · norm_num [h]
  · have hc : (6:ℚ) ≤ cost E D := by exact_mod_cast h
    norm_num
    linarith
  · have hc : (7:ℚ) ≤ cost E D := by exact_mod_cast h
    norm_num
    linarith

#print axioms counting
#print axioms batch
#print axioms coords
#print axioms opposite_bits
#print axioms equality
#print axioms stream_lower
#print axioms examples
#print axioms table
#print axioms balanced
#print axioms risk_formula
#print axioms rates

end ContinualLearning.StreamingBits
