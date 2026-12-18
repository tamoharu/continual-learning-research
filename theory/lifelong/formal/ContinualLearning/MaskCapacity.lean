import Mathlib.Data.Matrix.Mul
import Mathlib.Data.Real.Basic
import Mathlib.Data.Fintype.BigOperators

/-! T165-B v2 (docs/theory/t165.md), fixed-length exact responses.
The synthetic data construction, independence of the selected columns, outer-product
basis and existence of the inverses are outside this algebraic implication. -/

namespace ContinualLearning.MaskCapacity

variable {r D L b d : ℕ} {Mask : Type}

abbrev History (D r L : ℕ) := Fin D → Fin r → Fin L
abbrev Square (d : ℕ) := Matrix (Fin d) (Fin d) ℝ

/-- Two normal matrices sharing a two-sided inverse coincide. -/
theorem sharedInverse {A B X : Square d} (ha : A * X = 1) (hb : X * B = 1) :
    A = B := by
  calc
    A = A * (X * B) := by rw [hb, Matrix.mul_one]
    _ = (A * X) * B := (Matrix.mul_assoc _ _ _).symm
    _ = B := by rw [ha, Matrix.one_mul]

/-- M acts on one column of counts at a time. Its injectivity on the count grid
comes from restricting to r independent columns. H includes the fixed diagonal
shift and the factor four. The decoder returns the score at j for addition i,
divided by four. The same code must work for every future choice. -/
theorem fixedLengthBound
    (M : (Fin r → Fin L) → Mask → ℕ) (columns : Function.Injective M)
    (H : Mask → (Fin D → ℕ) → Square d) (basis : ∀ m, Function.Injective (H m))
    (response : History D r L → Mask → Square d)
    (inverse : ∀ t m, H m (fun v => M (t v) m) * response t m = 1 ∧
      response t m * H m (fun v => M (t v) m) = 1)
    (encode : History D r L → Fin (2 ^ b))
    (decode : Fin (2 ^ b) → Mask → Fin d → Fin d → ℝ)
    (correct : ∀ t m i j, decode (encode t) m i j = response t m j i) :
    L ^ (r * D) ≤ 2 ^ b := by
  have separates : Function.Injective response := by
    intro t u heq
    have coeff : ∀ m, (fun v => M (t v) m) = (fun v => M (u v) m) := by
      intro m
      apply basis m
      apply sharedInverse (inverse t m).1
      rw [heq]
      exact (inverse u m).2
    funext v
    apply columns
    funext m
    exact congrFun (coeff m) v
  have inj : Function.Injective encode := by
    intro t u h
    apply separates
    funext m
    apply Matrix.ext
    intro j i
    rw [← correct, ← correct, h]
  simpa only [History, Fintype.card_fun, Fintype.card_fin, pow_mul] using
    Fintype.card_le_of_injective encode inj

#print axioms sharedInverse
#print axioms fixedLengthBound

end ContinualLearning.MaskCapacity
