import Mathlib.Analysis.Convex.SpecificFunctions.Basic
import Mathlib.Analysis.SpecialFunctions.Pow.Real
import Mathlib.Tactic.Linarith
import Mathlib.Tactic.FieldSimp
import Mathlib.Tactic.NormNum
import Mathlib.Tactic.Positivity

/-!
The two-class allocation step for Paper F. The tensor-to-power-cost reduction
is a mathematical hypothesis of this file. Real variables allow fractional
allocation. Integer rounding for the 64-coordinate witness is proved below.
-/
namespace Teaching

private theorem mix {p x y a b : ℝ} (hp : 0 < p) (hp' : p ≤ 1)
    (hx : 0 ≤ x) (hy : 0 ≤ y) (ha : 0 ≤ a) (hb : 0 ≤ b) (hab : a + b = 1) :
    a * x ^ p + b * y ^ p ≤ (a * x + b * y) ^ p := by
  have hi : 1 ≤ p⁻¹ := by rw [← one_div, le_div_iff₀ hp, one_mul]; exact hp'
  have h := (convexOn_rpow hi).2
    (show x ^ p ∈ Set.Ici (0 : ℝ) from Real.rpow_nonneg hx _)
    (show y ^ p ∈ Set.Ici (0 : ℝ) from Real.rpow_nonneg hy _) ha hb hab
  simp only [smul_eq_mul, Real.rpow_rpow_inv hx hp.ne', Real.rpow_rpow_inv hy hp.ne'] at h
  have g := Real.rpow_le_rpow (by positivity) h hp.le
  rwa [Real.rpow_inv_rpow (by positivity) hp.ne'] at g

/-- At a fixed total, concentrating the omissions reduces cost. -/
theorem packTwo {p x y s : ℝ} (hp : 0 < p) (hp' : p ≤ 1)
    (hx : x ≤ s) (hy : y ≤ s) (hs : 0 ≤ s) (ht : s ≤ x+y) :
    s ^ p + (x+y-s) ^ p ≤ x ^ p + y ^ p := by
  let t := x+y-s
  have ht0 : 0 ≤ t := by dsimp [t]; linarith
  by_cases he : t = s
  · have ex : x = s := by dsimp [t] at he; linarith
    have ey : y = s := by dsimp [t] at he; linarith
    change s ^ p + t ^ p ≤ _
    rw [he, ex, ey]
  have hd : 0 < s-t := sub_pos.mpr (lt_of_le_of_ne (by dsimp [t]; linarith) he)
  let a := (s-y)/(s-t)
  let b := (s-x)/(s-t)
  have ha : 0 ≤ a := div_nonneg (by linarith) hd.le
  have hb : 0 ≤ b := div_nonneg (by linarith) hd.le
  have hab : a + b = 1 := by
    dsimp [a,b]; rw [← add_div, div_eq_iff hd.ne']; dsimp [t]; ring
  have ex : a*s + b*t = x := by
    dsimp [a,b]; field_simp; dsimp [t]; ring
  have ey : a*t + b*s = y := by
    dsimp [a,b]; field_simp; dsimp [t]; ring
  have u := mix hp hp' hs ht0 ha hb hab
  have v := mix hp hp' ht0 hs ha hb hab
  rw [ex] at u
  rw [ey] at v
  change s ^ p + t ^ p ≤ _
  linarith [congrArg (fun z : ℝ => z * (s ^ p + t ^ p)) hab]

/-- A balanced split is the most expensive split at every total above half. -/
theorem splitRetention {p s t w : ℝ} (hp : 0 < p) (hp' : p ≤ 1)
    (ht : 0 ≤ t) (hst : t ≤ s) (hw : (s+t)/2 ≤ w) (hw' : w ≤ s+t) :
    ∃ x y : ℝ, 0 ≤ x ∧ x ≤ s ∧ 0 ≤ y ∧ y ≤ t ∧ x+y = w ∧
      x ^ p + y ^ p ≤ ((s+t)/2) ^ p + (w-(s+t)/2) ^ p := by
  by_cases h : s ≤ w
  · refine ⟨s,w-s,by linarith,le_rfl,by linarith,by linarith,by ring,?_⟩
    have u := packTwo (x := (s+t)/2) (y := w-(s+t)/2) (s := s) hp hp'
      (by linarith) (by linarith) (by linarith) (by linarith)
    rwa [show (s+t)/2 + (w-(s+t)/2) = w by ring] at u
  · refine ⟨w,0,by linarith,by linarith,le_rfl,ht,by ring,?_⟩
    have u := packTwo (x := (s+t)/2) (y := w-(s+t)/2) (s := w) hp hp'
      hw (by linarith) (by linarith) (by linarith)
    rwa [show (s+t)/2 + (w-(s+t)/2) - w = 0 by ring] at u

/-- Matching converse for equal capacity s and residual u. -/
theorem balancedCap {p x y s u : ℝ} (hp : 0 < p) (hp' : p ≤ 1)
    (hx : x ≤ s) (hy : y ≤ s) (hs : 0 ≤ s) (hu : 0 ≤ u)
    (cost : x ^ p + y ^ p ≤ s ^ p + u ^ p) : x+y ≤ s+u := by
  by_cases h : s ≤ x+y
  · have e := (packTwo hp hp' hx hy hs h).trans cost
    have a := (Real.rpow_le_rpow_iff (sub_nonneg.mpr h) hu hp).mp (le_of_add_le_add_left e)
    linarith
  · linarith

private theorem cubeCost {x : ℝ} (h : 0 ≤ x) : (x ^ (2/3 : ℝ)) ^ 3 = x ^ 2 := by
  rw [← Real.rpow_mul_natCast h, show (2/3 : ℝ)*(↑(3 : ℕ)) = ↑(2 : ℕ) by norm_num,
      Real.rpow_natCast]

theorem threshold64 :
    (31:ℝ) ^ (2/3:ℝ) + (14:ℝ) ^ (2/3:ℝ) ≤ (63:ℝ) ^ (2/3:ℝ) ∧
    (63:ℝ) ^ (2/3:ℝ) < (31:ℝ) ^ (2/3:ℝ) + (15:ℝ) ^ (2/3:ℝ) := by
  have low (x a : ℝ) (hx : 0 ≤ x) (_ha : 0 ≤ a) (h : a^3 < x^2) :
      a < x ^ (2/3:ℝ) := lt_of_pow_lt_pow_left₀ 3 (Real.rpow_nonneg hx _)
        (by rw [cubeCost hx]; exact h)
  have high (x a : ℝ) (hx : 0 ≤ x) (ha : 0 ≤ a) (h : x^2 < a^3) :
      x ^ (2/3:ℝ) < a := lt_of_pow_lt_pow_left₀ 3 ha (by rw [cubeCost hx]; exact h)
  constructor
  · linarith [high 31 (987/100) (by norm_num) (by norm_num) (by norm_num),
              high 14 (582/100) (by norm_num) (by norm_num) (by norm_num),
              low 63 (1583/100) (by norm_num) (by norm_num) (by norm_num)]
  · linarith [low 31 (986/100) (by norm_num) (by norm_num) (by norm_num),
              low 15 (608/100) (by norm_num) (by norm_num) (by norm_num),
              high 63 (1584/100) (by norm_num) (by norm_num) (by norm_num)]

theorem omissions64 (x y : ℕ) (hx : x ≤ 31) (hy : y ≤ 31)
    (budget : (x:ℝ) ^ (2/3:ℝ) + (y:ℝ) ^ (2/3:ℝ) ≤ (63:ℝ) ^ (2/3:ℝ)) :
    x+y ≤ 45 := by
  by_contra bad
  have h : (46:ℝ) ≤ x + (y:ℝ) := by exact_mod_cast (show 46 ≤ x+y by omega)
  have u := packTwo (x := (x:ℝ)) (y := (y:ℝ)) (s := 31) (p := 2/3)
    (by norm_num) (by norm_num) (by exact_mod_cast hx) (by exact_mod_cast hy)
    (by norm_num) (by linarith)
  have v := Real.rpow_le_rpow (show (0:ℝ) ≤ 15 by norm_num)
    (show (15:ℝ) ≤ x+(y:ℝ)-31 by linarith) (show (0:ℝ) ≤ 2/3 by norm_num)
  linarith [threshold64.2]

#print axioms Teaching.splitRetention
/-- Real threshold for a single bridge. A split of total r always permits
    this many omissions under the merged cost r^p. -/
noncomputable def retain (p r : ℝ) := r/2 + (r^p - (r/2)^p) ^ p⁻¹

theorem bridge {p s t : ℝ} (hp : 0 < p) (hp' : p ≤ 1)
    (ht : 0 ≤ t) (hst : t ≤ s) :
    ∃ x y : ℝ, 0 ≤ x ∧ x ≤ s ∧ 0 ≤ y ∧ y ≤ t ∧ x+y = retain p (s+t) ∧
      x ^ p + y ^ p ≤ (s+t) ^ p := by
  let r := s+t
  have hr : 0 ≤ r := by dsimp [r]; linarith
  have h2 : 0 ≤ r/2 := by positivity
  have hd : 0 ≤ r^p - (r/2)^p :=
    sub_nonneg.mpr (Real.rpow_le_rpow h2 (by linarith) hp.le)
  have a := mix hp hp' hr (le_refl 0) (a := 1/2) (b := 1/2)
    (by norm_num) (by norm_num) (by norm_num)
  rw [Real.zero_rpow hp.ne', mul_zero, add_zero, add_zero, show (1:ℝ)/2 * r = r/2 by ring] at a
  have u : (r^p - (r/2)^p) ^ p⁻¹ ≤ r/2 := by
    apply (Real.rpow_le_rpow_iff (Real.rpow_nonneg hd _) h2 hp).mp
    rw [Real.rpow_inv_rpow hd hp.ne']
    linarith
  have low : (s+t)/2 ≤ retain p r := le_add_of_nonneg_right (Real.rpow_nonneg hd _)
  have high : retain p r ≤ r := by unfold retain; linarith
  obtain ⟨x,y,hx,xs,hy,yt,e,c⟩ := splitRetention hp hp' ht hst low high
  refine ⟨x,y,hx,xs,hy,yt,e,?_⟩
  change x ^ p + y ^ p ≤ r ^ p
  change x ^ p + y ^ p ≤ (r/2)^p + (retain p r - r/2)^p at c
  rw [retain, add_sub_cancel_left, Real.rpow_inv_rpow hd hp.ne'] at c
  linarith

theorem sharp {p x y r : ℝ} (hp : 0 < p) (hp' : p ≤ 1) (hr : 0 ≤ r)
    (hx : x ≤ r/2) (hy : y ≤ r/2) (budget : x ^ p + y ^ p ≤ r ^ p) :
    x+y ≤ retain p r := by
  have hd := sub_nonneg.mpr (Real.rpow_le_rpow (show 0 ≤ r/2 by positivity)
    (show r/2 ≤ r by linarith) hp.le)
  apply balancedCap hp hp' hx hy (by positivity) (Real.rpow_nonneg hd _)
  rw [Real.rpow_inv_rpow hd hp.ne']
  linarith

#print axioms Teaching.bridge
#print axioms Teaching.sharp
#print axioms Teaching.balancedCap
#print axioms Teaching.threshold64
#print axioms Teaching.omissions64
end Teaching

namespace Teaching
/-- For 4 addresses, a consistent depth-two leaf under full support
    contains two changes and incurs one error. Depth-three leaves are exact.
    Under those premises the response/error trade-off is affine. -/
theorem matchedRisk (two three errors checks : ℕ)
    (cover : 2*two + three = 24) (mistakes : errors = two)
    (payment : checks = 4*two + 3*three) : checks + 2*errors = 72 := by
  omega
#print axioms Teaching.matchedRisk
end Teaching
