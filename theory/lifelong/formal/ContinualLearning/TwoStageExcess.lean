import Mathlib.Data.Real.Basic
import Mathlib.Tactic.FieldSimp
import Mathlib.Tactic.Linarith
import Mathlib.Tactic.Positivity
import Mathlib.Tactic.Ring

namespace ContinualLearning.TwoStageExcess

noncomputable section
variable {η L r s a b c d x y u v : ℝ}

def truth (η r : ℝ) := η*r/(2+η^2)
def loose (η r : ℝ) := η*r/(1+η^2)
def h (η : ℝ) := (2+η^2)*η^2*(1/(1+η^2)-1/(2+η^2))^2

-- K has rows (a,b), (c,d). Each system is z = K (g - G z).
def First (η r a c x y : ℝ) : Prop :=
  x = a*(η*r-η^2*x) ∧ y = c*(η*r-η^2*x)

def Endpoint (η r s a b c d u v : ℝ) : Prop :=
  u = a*(η*r-η^2*u) + b*(η*s-η^2*v) ∧
  v = c*(η*r-η^2*u) + d*(η*s-η^2*v)

def firstLoss (η r x y : ℝ) := (2+η^2)*(x-truth η r)^2 + 2*y^2
def lastLoss (η r s u v : ℝ) := (2+η^2)*((u-truth η r)^2 + (v-truth η s)^2)

theorem normal (η r : ℝ) : (2+η^2)*truth η r = η*r := by
  unfold truth
  field_simp

theorem unitNormal (η r : ℝ) : (1+η^2)*loose η r = η*r := by
  unfold loose
  field_simp

theorem first_zero (he : 0 < η) (hr : r^2 = 1) (f : First η r a c x y) :
    firstLoss η r x y = 0 ↔ a = 1/2 ∧ c = 0 := by
  have hn := normal η r
  have hp : 0 < 2+η^2 := by positivity
  unfold firstLoss
  constructor
  · intro hz
    have hx : x = truth η r := by
      by_contra ne
      have ht := mul_pos hp (sq_pos_of_ne_zero (sub_ne_zero.mpr ne))
      nlinarith only [hz, ht, sq_nonneg y]
    subst x
    have hy : y = 0 := by
      rw [sub_self] at hz
      nlinarith
    have ht : truth η r ≠ 0 := by
      unfold truth
      exact div_ne_zero (mul_ne_zero he.ne' (by intro h; subst r; norm_num at hr)) hp.ne'
    have rem : η*r-η^2*truth η r = 2*truth η r := by linarith
    obtain ⟨fx, fy⟩ := f
    rw [rem] at fx fy
    constructor
    · apply mul_right_cancel₀ ht
      linarith
    · apply mul_right_cancel₀ ht
      linarith
  · rintro ⟨rfl, rfl⟩
    have hx : x = truth η r := by
      apply mul_left_cancel₀ hp.ne'
      linarith only [f.1, hn]
    simp [hx, f.2]

theorem h_pos (he : 0 < η) : 0 < h η := by
  have hd : 0 < 1/(1+η^2)-1/(2+η^2) :=
    sub_pos.mpr (one_div_lt_one_div_of_lt (by positivity) (by linarith))
  unfold h
  positivity

theorem gap (η r : ℝ) :
    (2+η^2)*(loose η r-truth η r)^2 = r^2*h η := by
  unfold loose truth h
  ring

theorem lower (he : 0 < η) (hr : r^2 = 1) (hs : s^2 = L)
    (rank : (a-1)*(d-1)-b*c = 0)
    (f : First η r a c x y) (e : Endpoint η r s a b c d u v)
    (hz : firstLoss η r x y = 0) : L*h η ≤ lastLoss η r s u v := by
  obtain ⟨rfl, rfl⟩ := (first_zero he hr f).mp hz
  have hd : d = 1 := by linarith only [rank]
  subst d
  have hv : v = loose η s := by
    apply mul_left_cancel₀ (by positivity : (1:ℝ)+η^2 ≠ 0)
    linarith only [e.2, unitNormal η s]
  unfold lastLoss
  rw [hv, mul_add, gap, hs]
  exact le_add_of_nonneg_left (by positivity)

theorem compare_loss (hr : r^2 = 1) (e : Endpoint η r s 1 0 0 (1/2) u v) :
    lastLoss η r s u v = h η := by
  have hu : u = loose η r := by
    apply mul_left_cancel₀ (by positivity : (1:ℝ)+η^2 ≠ 0)
    linarith only [e.1, unitNormal η r]
  have hv : v = truth η s := by
    apply mul_left_cancel₀ (by positivity : (2:ℝ)+η^2 ≠ 0)
    linarith only [e.2, normal η s]
  unfold lastLoss
  rw [hu, hv, mul_add, gap, hr]
  simp

def Allowed (η a b c d : ℝ) : Prop :=
  (a-1)*(d-1)-b*c = 0 ∧ 1+a*η^2 ≠ 0 ∧
  (1+a*η^2)*(1+d*η^2)-(b*η^2)*(c*η^2) ≠ 0

theorem witnesses (η r s : ℝ) :
    (Allowed η (1/2) 0 0 1 ∧ First η r (1/2) 0 (truth η r) 0 ∧
      Endpoint η r s (1/2) 0 0 1 (truth η r) (loose η s) ∧
      firstLoss η r (truth η r) 0 = 0) ∧
    (Allowed η 1 0 0 (1/2) ∧ First η r 1 0 (loose η r) 0 ∧
      Endpoint η r s 1 0 0 (1/2) (loose η r) (truth η s)) := by
  unfold Allowed First Endpoint firstLoss
  simp only [zero_mul, mul_zero, sub_zero, sub_self]
  repeat' apply And.intro
  all_goals first | trivial | positivity | linarith [normal η r, normal η s, unitNormal η r, unitNormal η s]

theorem separation (he : 0 < η) (hl : 1 < L) (hr : r^2 = 1) (hs : s^2 = L)
    (ok : Allowed η a b c d) (f : First η r a c x y)
    (e : Endpoint η r s a b c d u v) (hz : firstLoss η r x y = 0)
    {w z : ℝ} (ec : Endpoint η r s 1 0 0 (1/2) w z) :
    0 < lastLoss η r s w z ∧ lastLoss η r s w z < lastLoss η r s u v ∧
      L * lastLoss η r s w z ≤ lastLoss η r s u v := by
  rw [compare_loss hr ec]
  have lb := lower he hr hs ok.1 f e hz
  exact ⟨h_pos he, lt_of_lt_of_le (lt_mul_of_one_lt_left (h_pos he) hl) lb, lb⟩

theorem first_nonneg (η r x y : ℝ) : 0 ≤ firstLoss η r x y := by
  unfold firstLoss
  positivity

#print axioms normal
#print axioms unitNormal
#print axioms first_zero
#print axioms h_pos
#print axioms gap
#print axioms lower
#print axioms compare_loss
#print axioms witnesses
#print axioms separation
#print axioms first_nonneg

end
end ContinualLearning.TwoStageExcess
