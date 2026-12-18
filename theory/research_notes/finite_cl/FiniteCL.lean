import Mathlib.Data.Fintype.BigOperators
import Mathlib.Data.Fintype.EquivFin
import Mathlib.Data.Fintype.Prod
import Mathlib.Data.Fintype.Pi
import Mathlib.Data.Nat.Log

/-! Finite histories. Bits count persistent states, with an external time index. -/
namespace FiniteCL

variable {X Y S : Type}

/-- A and D. At most one fully correct input per state, including paired inputs. -/
theorem successes [Fintype S] (enc : X → S) (read : S → X)
    (G : Type) [Fintype G] (item : G ↪ X)
    (ok : ∀ g, read (enc (item g)) = item g) :
    Fintype.card G ≤ Fintype.card S := by
  apply Fintype.card_le_of_injective (fun g => enc (item g))
  intro a b e
  exact item.injective ((ok a).symm.trans ((congrArg read e).trans (ok b)))

theorem bits [Fintype X] [Nonempty X] (b : ℕ) :
    (∃ (enc : X → Fin (2^b)) (read : Fin (2^b) → X), ∀ x, read (enc x) = x) ↔
      Nat.clog 2 (Fintype.card X) ≤ b := by
  rw [Nat.clog_le_iff_le_pow (by decide : 1 < 2)]
  constructor
  · rintro ⟨enc, read, ok⟩
    simpa using successes enc read X (Function.Embedding.refl X) ok
  · intro h
    obtain ⟨e⟩ := Function.Embedding.nonempty_of_card_le
      (show Fintype.card X ≤ Fintype.card (Fin (2^b)) by simpa)
    exact ⟨e, Function.invFun e, Function.leftInverse_invFun e.injective⟩

abbrev Word (n : ℕ) := Fin n → Bool

theorem independent (n b : ℕ) :
    (∃ (enc : Word n → Fin (2^b)) (read : Fin (2^b) → Word n),
      ∀ x, read (enc x) = x) ↔ n ≤ b := by
  rw [bits, Nat.clog_le_iff_le_pow (by decide : 1 < 2)]
  simp [Word, Nat.pow_le_pow_iff_right (by decide : 1 < 2)]

/-- B. A joint support P embeds into the product of the marginal alphabets. -/
theorem joint {P : Type} [Fintype P] [Fintype X] [Fintype Y]
    (view : P ↪ (X × Y)) :
    Fintype.card P ≤ Fintype.card X * Fintype.card Y := by
  simpa using Fintype.card_le_of_injective _ view.injective

/-- B. Shared, visual-only and acoustic-only bits, all combinations possible. -/
theorem shared (z v a b : ℕ) :
    let P := Word z × Word v × Word a
    (∃ (enc : P → Fin (2^b)) (read : Fin (2^b) → P), ∀ x, read (enc x) = x) ↔
      z + v + a ≤ b := by
  dsimp only
  rw [bits, Nat.clog_le_iff_le_pow (by decide : 1 < 2)]
  simp [Word, ← pow_add, Nat.pow_le_pow_iff_right (by decide : 1 < 2),
    Nat.add_assoc]

/-- D. Among old values retained for every new value, the number times the
    number of new values cannot exceed the state count. -/
theorem retain [Fintype S] [Fintype Y] (enc : X × Y → S) (old : S → X) (fresh : S → Y)
    (G : Type) [Fintype G] (item : G ↪ X)
    (learn : ∀ x y, fresh (enc (x,y)) = y)
    (keep : ∀ g y, old (enc (item g,y)) = item g) :
    Fintype.card G * Fintype.card Y ≤ Fintype.card S := by
  let e : G × Y ↪ X × Y := Function.Embedding.prodMap item (Function.Embedding.refl Y)
  have h := successes enc (fun s => (old s, fresh s)) (G × Y) e
    (fun p => Prod.ext (keep p.1 p.2) (learn _ _))
  simpa using h

/-- Finite covering bound. For A take Y to be Unit. For D, Y is the new
    knowledge. J can index error patterns under an allowed distortion.
    The state and pattern together recover every successful pair. -/
theorem covered {J G : Type} [Fintype S] [Fintype J] [Fintype G]
    (enc : X × Y → S) (item : G ↪ X × Y)
    (fresh : S → Y) (repair : S → J → X) (pattern : G → J)
    (learn : ∀ g, fresh (enc (item g)) = (item g).2)
    (ok : ∀ g, repair (enc (item g)) (pattern g) = (item g).1) :
    Fintype.card G ≤ Fintype.card S * Fintype.card J := by
  have inj : Function.Injective (fun g => (enc (item g), pattern g)) := by
    intro g h e
    obtain ⟨es, ej⟩ := Prod.mk.inj e
    apply item.injective
    apply Prod.ext
    · rw [← ok g, ← ok h, es, ej]
    · rw [← learn g, ← learn h, es]
  simpa using Fintype.card_le_of_injective _ inj

section Horizon
variable {E Q A : Type} (N : ℕ) (R : List E → Q → A)

abbrev Past (E : Type) (t : ℕ) := {h : List E // h.length = t}

def push {t : ℕ} (h : Past E t) (e : E) : Past E (t+1) :=
  ⟨h.val ++ [e], by simp [h.property]⟩

def profile (t : ℕ) (h : Past E t) (w : List E) (q : Q) : Option A :=
  if t + w.length ≤ N then some (R (h.val ++ w) q) else none

abbrev K (t : ℕ) := Set.range (profile N R t)

def label (t : ℕ) (h : Past E t) : K N R t := ⟨profile N R t h, h, rfl⟩

def Online (S : Type) : Prop :=
  ∃ (enc : ∀ t, Past E t → S) (step : ℕ → S → E → S) (read : ℕ → S → Q → A),
    (∀ t, t < N → ∀ h e, step t (enc t h) e = enc (t+1) (push h e)) ∧
    (∀ t, t ≤ N → ∀ h q, read t (enc t h) q = R h.val q)

/-- C. Minimal width at a finite horizon with public time, for total specifications. -/
theorem online_iff [Nonempty E] [Nonempty S] :
    Online N R S ↔ ∀ t, t ≤ N → Nonempty (K N R t ↪ S) := by
  classical
  constructor
  · rintro ⟨enc, step, read, upd, out⟩
    have sep (t : ℕ) (a b : Past E t) (same : enc t a = enc t b) :
        profile N R t a = profile N R t b := by
      funext w q
      induction w generalizing t with
      | nil =>
        by_cases ht : t ≤ N
        · simpa [profile, ht] using congrArg some
            ((out t ht a q).symm.trans ((congrArg (fun s => read t s q) same).trans (out t ht b q)))
        · simp [profile, ht]
      | cons e w ih =>
        by_cases ht : t < N
        · have eq : enc (t+1) (push a e) = enc (t+1) (push b e) := by
            rw [← upd t ht, ← upd t ht, same]
          simpa [profile, push, Nat.add_assoc, Nat.add_comm 1] using
            ih (t+1) (push a e) (push b e) eq
        · have bad : ¬ t + (e :: w).length ≤ N := by simp; omega
          simp only [profile, if_neg bad]
    intro t _
    refine ⟨⟨fun k => enc t k.property.choose, ?_⟩⟩
    intro i j eq
    exact Subtype.ext (i.property.choose_spec.symm.trans ((sep t _ _ eq).trans j.property.choose_spec))
  · intro bound
    let enc : ∀ t, Past E t → S := fun t h =>
      if ht : t ≤ N then (bound t ht).some (label N R t h) else Classical.arbitrary S
    have inhabited (t : ℕ) : Nonempty (Past E t) :=
      ⟨⟨List.replicate t (Classical.arbitrary E), by simp⟩⟩
    let rep : ∀ t, S → Past E t := fun t => Function.invFun (enc t)
    have agrees (t : ℕ) (ht : t ≤ N) (h : Past E t) :
        profile N R t (rep t (enc t h)) = profile N R t h := by
      have eq : enc t (rep t (enc t h)) = enc t h := Function.invFun_eq ⟨h, rfl⟩
      simp only [enc, dif_pos ht] at eq ⊢
      exact congrArg Subtype.val ((bound t ht).some.injective eq)
    refine ⟨enc, fun t s e => enc (t+1) (push (rep t s) e),
      fun t s q => R (rep t s).val q, ?_, ?_⟩
    · intro t ht h e
      have he : label N R (t+1) (push (rep t (enc t h)) e) = label N R (t+1) (push h e) := by
        apply Subtype.ext
        funext w q
        simpa [label, profile, push, Nat.add_assoc, Nat.add_comm 1] using
          congrFun (congrFun (agrees t ht.le h) (e :: w)) q
      simp only [enc, dif_pos (show t+1 ≤ N from ht), dif_pos ht.le] at he ⊢
      exact congrArg (fun k => (bound (t+1) ht).some k) he
    · intro t ht h q
      simpa [profile, ht] using congrFun (congrFun (agrees t ht h) []) q
end Horizon

#print axioms independent
#print axioms shared
#print axioms online_iff
#print axioms retain
#print axioms covered

end FiniteCL
