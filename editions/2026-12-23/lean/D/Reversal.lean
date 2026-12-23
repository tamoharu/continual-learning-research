import Std

/-!
A finite sign witness for a one-step table model. No external libraries.
A row is a topic, a column a desk. Scores are multiplied by the positive
support size, so all comparisons below are exact integer comparisons.
-/
namespace Reversal

abbrev C := Fin 4
abbrev F := Fin 6

def base (f : F) (c : C) : C :=
  let rows : List (List C) := [[0,1,2,3],[0,1,3,2],[0,2,1,3],
    [0,2,3,1],[0,3,1,2],[0,3,2,1]]
  (rows.getD f.val []).getD c.val 0

def desk (f : F) (s c : C) := base f c + s

def rowSign (c : C) : Int := if c.val < 2 then 1 else -1
def colSign (j : C) : Int := if j.val % 2 = 0 then 1 else -1
def w (c j : C) := rowSign c * colSign j
def sum4 (g : C → Int) := g 0 + g 1 + g 2 + g 3
def contrast (f : F) (s : C) := sum4 (fun c => w c (desk f s c))

theorem columnBalanced : ∀ j, sum4 (fun c => w c j) = 0 := by decide
theorem rowBalanced : ∀ c, sum4 (fun j => w c j) = 0 := by decide
theorem signs : ∀ c j, w c j = 1 ∨ w c j = -1 := by decide
theorem opposite : ∀ c j, ∃ b, b ≠ c ∧ w b j = - w c j := by decide
theorem bijective : ∀ f s c b, desk f s c = desk f s b → c = b := by decide
theorem edgesCovered : ∀ f c j, ∃ s, desk f s c = j := by decide

def exposed (f : F) : Bool := f == 2 || f == 3

-- Each full mapping in 2 or 3 has all four signs aligned.
theorem orbitWitness : ∀ f s c,
    contrast f s = if exposed f then 4 * w c (desk f s c) else 0 := by decide

-- For one output desk, a is the true row. Each observed desk occurs once
-- in the incidence matrix. The second term is rank one in input/output.
def score (t : Int) (a j c : C) : Int :=
  (if c = a then 6 else 0) - w c j * t

theorem equalOnNull (a j c : C) :
    score 0 a j c = if c = a then 6 else 0 := by simp [score]

theorem small (a j b : C) (t : Int) (h : b ≠ a) (l : -2 ≤ t) (u : t ≤ 2) :
    score t a j b + 2 ≤ score t a j a := by
  simp only [score, if_neg h, if_true]
  rcases signs b j with hb | hb <;> rcases signs a j with ha | ha <;>
    rw [hb, ha] <;> simp <;> omega

theorem shortSupport (a j b : C) (other : Int)
    (h : b ≠ a) (l : -1 ≤ other) (u : other ≤ 1) :
    score (w a j + other) a j b + 2 ≤ score (w a j + other) a j a := by
  have := signs a j
  apply small a j b _ h <;> omega

theorem unseenFailure (f : F) (s a : C) (h : exposed f = true) :
    ∃ b, b ≠ a ∧ score (contrast f s) a (desk f s a) a + 2 =
                    score (contrast f s) a (desk f s a) b := by
  obtain ⟨b, ne, opp⟩ := opposite a (desk f s a)
  refine ⟨b, ne, ?_⟩
  rw [orbitWitness f s a, if_pos h]
  simp only [score, if_neg ne, if_true, opp]
  rcases signs a (desk f s a) with ha | ha <;> rw [ha] <;> decide

theorem fullAgreement (f : F) (s a c : C) (h : exposed f = false) :
    score (contrast f s) a (desk f s a) c = if c = a then 6 else 0 := by
  rw [orbitWitness f s a, h]
  exact equalOnNull a _ c

-- Equality of ALL numerical single-edge responses identifies an additive
-- functional on ordered lists. This assumption is stronger than accuracy.
def response (u : C → C → Int) : List (C × C) → Int
  | [] => 0
  | (a,j) :: rest => u a j + response u rest

theorem identify (u v : C → C → Int)
    (h : ∀ a j, response u [(a,j)] = response v [(a,j)])
    (xs : List (C × C)) : response u xs = response v xs := by
  have eq : u = v := by
    funext a j
    simpa [response] using h a j
  rw [eq]

-- Linear score on complete mappings. The same identities hold at every
-- cyclic shift because permuting columns just changes u.
abbrev Table := C → C → Int
def full (u : Table) (f : F) (s : C) :=
  sum4 (fun a => u a (desk f s a))

def relations (r : F → C → Int) : Prop :=
  r 5 0 = r 0 0 + r 0 1 + r 0 2 - r 1 0 - r 1 1 - r 1 2 + r 4 0 ∧
  r 3 0 = r 0 1 + r 0 2 - r 1 1 - r 1 2 + r 2 0 ∧
  r 4 0 = -r 0 0 - r 0 1 + r 1 0 + r 2 0 + r 2 1 ∧
  r 5 0 = r 0 2 - r 1 1 - r 1 2 + r 2 0 + r 2 1

theorem identities (u : Table) : relations (full u) := by
  unfold relations full sum4
  repeat' apply And.intro
  · change (u 0 0 + u 1 3 + u 2 2 + u 3 1) = (u 0 0 + u 1 1 + u 2 2 + u 3 3) + (u 0 1 + u 1 2 + u 2 3 + u 3 0) + (u 0 2 + u 1 3 + u 2 0 + u 3 1) - (u 0 0 + u 1 1 + u 2 3 + u 3 2) - (u 0 1 + u 1 2 + u 2 0 + u 3 3) - (u 0 2 + u 1 3 + u 2 1 + u 3 0) + (u 0 0 + u 1 3 + u 2 1 + u 3 2)
    omega
  · change (u 0 0 + u 1 2 + u 2 3 + u 3 1) = (u 0 1 + u 1 2 + u 2 3 + u 3 0) + (u 0 2 + u 1 3 + u 2 0 + u 3 1) - (u 0 1 + u 1 2 + u 2 0 + u 3 3) - (u 0 2 + u 1 3 + u 2 1 + u 3 0) + (u 0 0 + u 1 2 + u 2 1 + u 3 3)
    omega
  · change (u 0 0 + u 1 3 + u 2 1 + u 3 2) = -(u 0 0 + u 1 1 + u 2 2 + u 3 3) - (u 0 1 + u 1 2 + u 2 3 + u 3 0) + (u 0 0 + u 1 1 + u 2 3 + u 3 2) + (u 0 0 + u 1 2 + u 2 1 + u 3 3) + (u 0 1 + u 1 3 + u 2 2 + u 3 0)
    omega
  · change (u 0 0 + u 1 3 + u 2 2 + u 3 1) = (u 0 2 + u 1 3 + u 2 0 + u 3 1) - (u 0 1 + u 1 2 + u 2 0 + u 3 3) - (u 0 2 + u 1 3 + u 2 1 + u 3 0) + (u 0 0 + u 1 2 + u 2 1 + u 3 3) + (u 0 1 + u 1 3 + u 2 2 + u 3 0)
    omega

def shift (u : Table) (s : C) : Table := fun a j => u a (j+s)

theorem shiftFull (u : Table) (s : C) (f : F) (d : C) :
    full (shift u s) f d = full u f (d+s) := by
  have add : ∀ a b c : C, (a+b)+c = a+(b+c) := by decide
  simp only [full, sum4, shift, desk, add]

theorem extrapolate (u : Table) (s : C) :
    relations (fun f d => full u f (d+s)) := by
  have h := identities (shift u s)
  simp only [relations, shiftFull] at h
  exact h

#print axioms bijective
#print axioms edgesCovered
#print axioms orbitWitness
#print axioms shortSupport
#print axioms unseenFailure
#print axioms fullAgreement
#print axioms identify
#print axioms extrapolate

end Reversal
