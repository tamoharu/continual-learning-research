import Std

/-! All scores are integers in a COMMON fixed-point unit. A prefix of data is
a list of equal-size blocks. true labels the domain under consideration.
These proofs make no assertion about optimizers, corpus labels or sampling. -/
namespace Clocks

/-- s is final sequential loss, b loss at the last visit, m final mixed
loss, c time-matched mixed loss and d domain-dose-matched mixed loss. -/
theorem accounting (s b m c d : Int) :
    s - m = (s - b) + (b - m) ∧
    s - m = (s - b) + (b - c) + (c - m) ∧
    s - m = (s - b) + (b - d) + (d - m) ∧
    (b - m) - (b - c) = c - m := by omega

/-- Exact threshold for rank reversal at the same sequential boundary. -/
theorem reversal (b m c : Int) :
    (0 < b - m ∧ b - c < 0) ↔ 0 < b - m ∧ b - m < c - m := by omega

/-- With nonnegative losses and only an absolute bound on reference
drift, this is the sharp identified set for the time-matched contrast x.
No smoothness or sign restriction on drift is imposed. -/
theorem sharp (b m r x : Int) :
    (∃ c : Int, 0 ≤ c ∧ -r ≤ c - m ∧ c - m ≤ r ∧ x = b - c) ↔
    b - m - r ≤ x ∧ x ≤ b - m + r ∧ x ≤ b := by
  constructor
  · rintro ⟨c, hc, hlo, hhi, hx⟩
    omega
  · intro h
    exact ⟨b - x, by omega, by omega, by omega, by omega⟩

/-- Exact news example, in millionths of a nat. -/
theorem news :
    (2858240 - 2683722 : Int) = 174518 ∧
    (2858240 - 2855777 : Int) = 2463 ∧
    (2855777 - 3032401 : Int) = -176624 ∧
    (3032401 - 2683722 : Int) = 348679 := by decide

def dose : List Bool → Nat
  | [] => 0
  | true :: xs => 1 + dose xs
  | false :: xs => dose xs

theorem capacity (xs : List Bool) : dose xs ≤ xs.length := by
  induction xs with
  | nil => simp [dose]
  | cons x xs ih => cases x <;> simp [dose] <;> omega

theorem saturated (xs : List Bool) :
    dose xs = xs.length ↔ ∀ x ∈ xs, x = true := by
  induction xs with
  | nil => simp [dose]
  | cons x xs ih =>
    have cap := capacity xs
    cases x with
    | false => simp [dose]; omega
    | true =>
      simp only [dose, List.length_cons, List.forall_mem_cons, true_and, ← ih]
      omega

/-- If a first, pure prefix has been read in full, any prefix with
the same dose and at most its length must itself be pure and as long. -/
theorem firstPrefix (p q : List Bool) (hp : ∀ x ∈ p, x = true)
    (hd : dose q = dose p) (ht : q.length ≤ p.length) :
    q.length = p.length ∧ ∀ x ∈ q, x = true := by
  have eq := (saturated p).mpr hp
  have cap := capacity q
  exact ⟨by omega, (saturated q).mp (by omega)⟩

/-- At a fixed step, the mismatch in target dose is exactly the excess
number of off-domain blocks in a prefix of the same length. -/
theorem mismatch (p q : List Bool) (ht : p.length = q.length) :
    (dose p : Int) - dose q =
    ((q.length : Int) - dose q) - ((p.length : Int) - dose p) := by omega

/-- Smaller deterioration still yields a worse final loss precisely
when the earlier deficit exceeds the reduction in deterioration. -/
theorem offset (b₁ s₁ b₂ s₂ : Int) :
    s₁ < s₂ ↔ (s₁ - b₁) - (s₂ - b₂) < b₂ - b₁ := by omega

end Clocks

#print axioms Clocks.accounting
#print axioms Clocks.reversal
#print axioms Clocks.sharp
#print axioms Clocks.news
#print axioms Clocks.capacity
#print axioms Clocks.saturated
#print axioms Clocks.firstPrefix
#print axioms Clocks.mismatch
#print axioms Clocks.offset
