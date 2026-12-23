import Std

/- A signed chain can transmit a reversal perfectly even if it predicts badly.
   The linear coefficients are fixed by the inputs.  Each row combines signed
   *pairs* of columns, so different stages can have different widths. -/
namespace Teaching

structure Scale (R : Type) where
  zero : R
  add : R → R → R
  neg : R → R
  positive : R → Bool
  neg_zero : neg zero = zero
  neg_neg : ∀ x, neg (neg x) = x
  neg_add : ∀ x y, neg (add x y) = add (neg x) (neg y)
  polarity : ∀ x, x ≠ zero → positive (neg x) = !(positive x)

variable {R : Type} (s : Scale R)
abbrev Matrix (R : Type) := List (List R)

-- Each coefficient is multiplied by +1 or -1. Empty or unmatched
-- tails contribute zero. Actual experiment matrices have matching widths.
def total : List R → List R → R
  | a :: as, x :: xs =>
    s.add (if s.positive x then a else s.neg a) (total as xs)
  | _, _ => s.zero

def Clear (x : List R) := ∀ z ∈ x, z ≠ s.zero

theorem reverse_total (a x : List R) (h : Clear s x) :
    total s a (x.map s.neg) = s.neg (total s a x) := by
  induction a generalizing x with
  | nil => simp [total, s.neg_zero]
  | cons a as ih =>
    cases x with
    | nil => simp [total, s.neg_zero]
    | cons x xs =>
      have hx := s.polarity x (h x (by simp))
      have ht : Clear s xs := fun z hz => h z (List.mem_cons_of_mem _ hz)
      cases hb : s.positive x <;>
        simp [total, hx, hb, ih xs ht, s.neg_add, s.neg_neg]

def layer (m : Matrix R) (x : List R) := m.map (fun r => total s r x)

theorem reverse_layer (m : Matrix R) (x : List R) (h : Clear s x) :
    layer s m (x.map s.neg) = (layer s m x).map s.neg := by
  simp [layer, List.map_map, Function.comp_def, reverse_total s _ _ h]

def run : List (Matrix R) → List R → List R
  | [], x => x
  | m :: ms, x => run ms (layer s m x)

def Untied : List (Matrix R) → List R → Prop
  | [], x => Clear s x
  | m :: ms, x => Clear s x ∧ Untied ms (layer s m x)

theorem reverse_chain (ms : List (Matrix R)) (x : List R) (h : Untied s ms x) :
    run s ms (x.map s.neg) = (run s ms x).map s.neg ∧ Clear s (run s ms x) := by
  induction ms generalizing x with
  | nil => exact ⟨rfl,h⟩
  | cons m ms ih =>
    change Clear s x ∧ Untied s ms (layer s m x) at h
    simp only [run, reverse_layer s m x h.1]
    exact ih _ h.2

def hit (valid answer truth : Bool) : Nat :=
  if valid && (answer == truth) then 1 else 0

-- A single row of the final matrix produces the margin of one new query.
def answer (ms : List (Matrix R)) (x row : List R) : Bool :=
  s.positive (total s row (run s ms x))

theorem paired_exact (ms : List (Matrix R)) (x row : List R) (valid truth : Bool)
    (h : Untied s ms x) (hq : total s row (run s ms x) ≠ s.zero) :
    hit valid (answer s ms x row) truth +
    hit valid (answer s ms (x.map s.neg) row) truth = valid.toNat := by
  obtain ⟨hh,hc⟩ := reverse_chain s ms x h
  unfold answer
  rw [hh, reverse_total s row _ hc, s.polarity _ hq]
  cases valid <;> cases truth <;> cases s.positive (total s row (run s ms x)) <;> rfl

-- Inclusive mask bound for arbitrary deterministic terminal fits.
structure Trial where
  geometry : Bool
  changed : Bool
  first : Bool
  second : Bool
  truth : Bool
  fixed : changed = false → first = second

def Trial.before (t : Trial) := hit t.geometry t.first t.truth
def Trial.after (t : Trial) := hit t.geometry t.second t.truth
def Trial.limit (t : Trial) := (t.geometry && t.changed).toNat

theorem change_bound (ts : List Trial) :
    (ts.map Trial.before).sum ≤ (ts.map Trial.after).sum + (ts.map Trial.limit).sum ∧
    (ts.map Trial.after).sum ≤ (ts.map Trial.before).sum + (ts.map Trial.limit).sum := by
  induction ts with
  | nil => simp
  | cons t ts ih =>
    have step : t.before ≤ t.after + t.limit ∧ t.after ≤ t.before + t.limit := by
      rcases t with ⟨g,c,b,a,y,h⟩
      cases c
      · have he := h rfl
        subst a
        simp [Trial.before, Trial.after, Trial.limit]
      · cases g <;> cases b <;> cases a <;> cases y <;> simp [Trial.before, Trial.after, Trial.limit, hit]
    simp only [List.map_cons, List.sum_cons]
    omega

-- A concrete exact arithmetic instance. Real ridge matrices are discussed on paper.
def ints : Scale Int where
  zero := 0
  add := (· + ·)
  neg := (- ·)
  positive := fun x => decide (x > 0)
  neg_zero := by decide
  neg_neg := by intros; omega
  neg_add := by intros; omega
  polarity := by
    intro x h
    by_cases p : x > 0
    · simp [p]
      omega
    · simp [p]
      omega

-- With a tie the sum of hits can be two. Without a tie, sensitivity
-- does not order a model against a separate, accurate teacher.
theorem tied_example :
    hit true (answer ints [] [0] [1]) false +
    hit true (answer ints [] [0] [1]) false = 2 := by decide

theorem arbitrary_sensitivity :
    hit true (answer ints [] [1] [1]) false = 0 ∧
    hit true (answer ints [] [-1] [1]) false = 1 := by decide

#print axioms reverse_total
#print axioms reverse_layer
#print axioms reverse_chain
#print axioms paired_exact
#print axioms change_bound
#print axioms ints
#print axioms tied_example
#print axioms arbitrary_sensitivity
end Teaching
