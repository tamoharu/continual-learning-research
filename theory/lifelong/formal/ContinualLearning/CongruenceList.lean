import Mathlib.Data.Int.GCD
import Mathlib.Data.Int.ModEq
import Mathlib.Tactic.Ring

namespace ContinualLearning.CongruenceList

abbrev Rows := List (ℤ × ℤ)

def g (m : ℕ) (rows : Rows) : ℕ :=
  rows.foldl (fun a p => Nat.gcd a p.1.natAbs) m

def s (m : ℕ) (rows : Rows) := m / g m rows

def solves (m : ℕ) (rows : Rows) (k : ℤ) : Prop :=
  ∀ p ∈ rows, (m : ℤ) ∣ p.1 * k - p.2

theorem gcd_step (M a c Δ : ℤ) :
    M ∣ (Int.gcd a c : ℤ) * Δ ↔ M ∣ a * Δ ∧ M ∣ c * Δ := by
  constructor
  · intro h
    exact ⟨dvd_trans h (mul_dvd_mul_right (Int.gcd_dvd_left a c) Δ),
      dvd_trans h (mul_dvd_mul_right (Int.gcd_dvd_right a c) Δ)⟩
  · rintro ⟨ha,hc⟩
    rw [Int.gcd_eq_gcd_ab, add_mul, mul_right_comm a, mul_right_comm c]
    exact Int.dvd_add (dvd_mul_of_dvd_left ha _) (dvd_mul_of_dvd_left hc _)

theorem fold_iff (M Δ : ℤ) (a : ℕ) (rows : Rows) :
    M ∣ (g a rows : ℤ) * Δ ↔
      M ∣ (a : ℤ) * Δ ∧ ∀ p ∈ rows, M ∣ p.1 * Δ := by
  induction rows generalizing a with
  | nil => simp [g]
  | cons p rows ih =>
    change M ∣ (g (Int.gcd a p.1) rows : ℤ) * Δ ↔ _
    rw [ih, gcd_step, and_assoc]
    simp

theorem g_dvd (m : ℕ) (rows : Rows) : g m rows ∣ m := by
  induction rows generalizing m with
  | nil => exact dvd_refl _
  | cons p rows ih => exact dvd_trans (ih _) (Nat.gcd_dvd_left m p.1.natAbs)

theorem factor (m : ℕ) (rows : Rows) : (g m rows : ℤ) * s m rows = m := by
  exact_mod_cast Nat.mul_div_cancel' (g_dvd m rows)

variable {m : ℕ} {rows : Rows} {k₀ k : ℤ}

theorem difference (h₀ : solves m rows k₀) :
    solves m rows k ↔ ∀ p ∈ rows, (m : ℤ) ∣ p.1 * (k-k₀) := by
  constructor
  · intro h p hp
    rw [show p.1 * (k-k₀) = (p.1*k-p.2)-(p.1*k₀-p.2) by ring]
    exact Int.dvd_sub (h p hp) (h₀ p hp)
  · intro h p hp
    rw [show p.1*k-p.2 = p.1*(k-k₀)+(p.1*k₀-p.2) by ring]
    exact Int.dvd_add (h p hp) (h₀ p hp)

theorem solution_iff (hm : 2 ≤ m) (h₀ : solves m rows k₀) (k : ℤ) :
    solves m rows k ↔ (s m rows : ℤ) ∣ k-k₀ := by
  have hg : 0 < g m rows := Nat.pos_of_dvd_of_pos (g_dvd m rows) (by omega)
  have nz : (g m rows : ℤ) ≠ 0 := by omega
  rw [difference h₀, ← mul_dvd_mul_iff_left nz, factor, fold_iff]
  simp

def rep (m : ℕ) (rows : Rows) (k₀ t : ℤ) := k₀ + s m rows * t

theorem rep_solves (hm : 2 ≤ m) (h₀ : solves m rows k₀) (t : ℤ) :
    solves m rows (rep m rows k₀ t) := by
  rw [solution_iff hm h₀]
  simp [rep]

theorem rep_modEq (hm : 2 ≤ m) (rows : Rows) (k₀ t u : ℤ) :
    rep m rows k₀ t ≡ rep m rows k₀ u [ZMOD m] ↔ t ≡ u [ZMOD g m rows] := by
  have fac : (s m rows : ℤ) * g m rows = m := by rw [mul_comm, factor]
  have nz : (s m rows : ℤ) ≠ 0 := by
    intro h
    rw [h, zero_mul] at fac
    omega
  rw [Int.modEq_iff_dvd, Int.modEq_iff_dvd]
  unfold rep
  rw [add_sub_add_left_eq_sub, ← mul_sub, ← fac, mul_dvd_mul_iff_left nz]

theorem rep_unique (hm : 2 ≤ m) (rows : Rows) (k₀ : ℤ) {t u : ℤ}
    (ht : 0 ≤ t ∧ t < g m rows) (hu : 0 ≤ u ∧ u < g m rows)
    (eq : rep m rows k₀ t ≡ rep m rows k₀ u [ZMOD m]) : t = u := by
  have h := (rep_modEq hm rows k₀ t u).mp eq
  unfold Int.ModEq at h
  rwa [Int.emod_eq_of_lt ht.1 ht.2, Int.emod_eq_of_lt hu.1 hu.2] at h

theorem representatives (hm : 2 ≤ m) (h₀ : solves m rows k₀) (hk : solves m rows k) :
    ∃! t : ℤ, (0 ≤ t ∧ t < g m rows) ∧ rep m rows k₀ t ≡ k [ZMOD m] := by
  obtain ⟨u, hu⟩ := (solution_iff hm h₀ k).mp hk
  have hg : 0 < g m rows := Nat.pos_of_dvd_of_pos (g_dvd m rows) (by omega)
  have pos : (0:ℤ) < g m rows := by omega
  let t := u % (g m rows : ℤ)
  have ht : 0 ≤ t ∧ t < g m rows :=
    ⟨Int.emod_nonneg u pos.ne', Int.emod_lt_of_pos u pos⟩
  have eq : rep m rows k₀ t ≡ k [ZMOD m] := by
    have hu' : rep m rows k₀ u = k := by unfold rep; omega
    rw [← hu', rep_modEq hm]
    exact Int.mod_modEq _ _
  exact ⟨t, ⟨ht, eq⟩, fun _ h => rep_unique hm rows k₀ h.1 ht (h.2.trans eq.symm)⟩

#print axioms gcd_step
#print axioms fold_iff
#print axioms g_dvd
#print axioms factor
#print axioms difference
#print axioms solution_iff
#print axioms rep_solves
#print axioms rep_modEq
#print axioms rep_unique
#print axioms representatives

end ContinualLearning.CongruenceList
