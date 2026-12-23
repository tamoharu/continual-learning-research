import Std

/-!
A row gives the teacher token and correct token. A legal student may use any
token of the alphabet. The sharpness proof assumes a third token exists when
teacher and truth differ. No stochastic model or independent errors assumed.
-/
namespace Agreement
variable {α : Type} [DecidableEq α]

def hits : List (α × α) → Nat
  | [] => 0
  | (t,y)::r => hits r + (if t = y then 1 else 0)

-- Scores r c s means that some sequence of tokens for r agrees c times with
-- the teacher and is right s times. Each cons explicitly chooses one token.
inductive Scores : List (α × α) → Nat → Nat → Prop
  | nil : Scores [] 0 0
  | cons {r c s} (t y a : α) (p : Scores r c s) :
    Scores ((t,y)::r) (c + (if a = t then 1 else 0)) (s + (if a = y then 1 else 0))

theorem hitBound (r : List (α × α)) : hits r ≤ r.length := by
  induction r with
  | nil => simp [hits]
  | cons pair r ih =>
    rcases pair with ⟨t,y⟩
    simp only [hits,List.length_cons]
    split <;> omega

def feasible (n h c s : Nat) :=
  c ≤ n ∧ h + c ≤ s + n ∧ s + c ≤ n + h ∧ s + h ≤ n + c

theorem necessary {r : List (α × α)} {c s} (p : Scores r c s) :
    feasible r.length (hits r) c s := by
  induction p with
  | nil => simp [feasible,hits]
  | cons t y a p ih =>
    simp only [feasible,hits,List.length_cons] at *
    by_cases h : t = y
    · subst y
      simp only [if_true]
      split <;> omega
    · rw [if_neg h]
      by_cases ha : a = t
      · subst a
        simp only [if_true,if_neg h]
        omega
      · rw [if_neg ha]
        split <;> omega

def Third (α : Type) := ∀ t y : α, ∃ z : α, z ≠ t ∧ z ≠ y

-- k copies on teacher hits, l copies on misses, m repairs on misses.
theorem construct (room : Third α) (r : List (α × α)) (k l m : Nat)
    (a : k ≤ hits r) (b : l + m + hits r ≤ r.length) :
    Scores r (k+l) (k+m) := by
  induction r generalizing k l m with
  | nil =>
    simp only [hits,List.length_nil] at a b
    have : k = 0 := by omega
    have : l = 0 := by omega
    have : m = 0 := by omega
    subst k l m
    exact .nil
  | cons pair r ih =>
    rcases pair with ⟨t,y⟩
    obtain ⟨z,zt,zy⟩ := room t y
    simp only [hits,List.length_cons] at a b
    by_cases eq : t = y
    · subst y
      simp only [if_true] at a b
      cases k with
      | zero =>
        simpa [zt] using Scores.cons t t z (ih 0 l m (by omega) (by omega))
      | succ k =>
        simpa [Nat.succ_add] using Scores.cons t t t (ih k l m (by omega) (by omega))
    · simp only [if_neg eq] at a b
      cases l with
      | succ l =>
        simpa [eq] using Scores.cons t y t (ih k l m (by omega) (by omega))
      | zero =>
        cases m with
        | succ m =>
          simpa [Ne.symm eq] using Scores.cons t y y (ih k 0 m (by omega) (by omega))
        | zero =>
          have bound := hitBound r
          simpa [zt,zy] using Scores.cons t y z (ih k 0 0 (by omega) (by omega))

theorem sharp (room : Third α) (r : List (α × α)) (c s : Nat) :
    Scores r c s ↔ feasible r.length (hits r) c s := by
  refine ⟨necessary, ?_⟩
  intro p
  unfold feasible at p
  have h := hitBound r
  let k := min (min c s) (hits r)
  have q := construct room r k (c-k) (s-k) (by omega) (by omega)
  rwa [show k + (c-k) = c by omega, show k + (s-k) = s by omega] at q

abbrev Token := Fin 17
theorem room17 : Third Token := by
  unfold Third
  decide

def orbit (t : Fin 4 → Token) (a : Fin 4) :=
  ([0,1,2,3] : List (Fin 4)).map fun i => (t i, ((a+i).castLE (by decide : 4 ≤ 17)))

theorem blind (t : Fin 4 → Token) (c s : Nat) :
    (∃ a, Scores (orbit t a) c s) ↔ ∃ a, feasible 4 (hits (orbit t a)) c s := by
  apply exists_congr
  intro a
  exact sharp room17 _ _ _

theorem collapse : ∀ a, hits (orbit (fun _ => 0) a) = 1 := by decide
theorem unanimous (a : Fin 4) (s : Nat) :
    Scores (orbit (fun _ => 0) a) 4 s ↔ s = 1 := by
  rw [sharp room17, collapse]
  have sz : (orbit (fun _ => 0) a).length = 4 := rfl
  rw [sz]
  unfold feasible
  omega

#print axioms necessary
#print axioms construct
#print axioms sharp
#print axioms room17
#print axioms blind
#print axioms unanimous
end Agreement
