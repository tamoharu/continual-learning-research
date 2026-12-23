import Std

/-!
Finite score comparisons and information flow. Integers may be obtained by
clearing a common positive denominator. There is no assumption about a
statistical population, BERT, or the accuracy of a floating point computation.
-/

namespace WriteTime

-- The post-write reader accepts a compiled state and a query only.
theorem postWrite {H B S Q Y : Type}
    (compile : H → B → S) (reader : S → Q → Y)
    (h h' : H) (b : B) (q : Q)
    (changed : reader (compile h b) q ≠ reader (compile h' b) q) :
    compile h b ≠ compile h' b := by
  intro same
  exact changed (congrArg (fun s => reader s q) same)

-- Each candidate has a single masked input, constant lexical vector, and
-- independent address. No observation of other B rows enters this function.
theorem opaqueRename {I A C X S Q Y : Type}
    (rename : I → A) (context : I → C) (relabelled : A → C)
    (preserved : ∀ i, relabelled (rename i) = context i)
    (unknown : X) (write : X → C → S) (read : S → Q → Y) (q : Q) :
    (fun i => read (write unknown (relabelled (rename i))) q) =
    (fun i => read (write unknown (context i)) q) := by
  funext i
  rw [preserved i]

-- Pairwise reversal of the preference for i over j after adding a
-- candidate-dependent score, shared across writers a and b.
theorem reversal (li lj ai aj bi bj : Int) :
    (li + ai > lj + aj ∧ li + bi < lj + bj) ↔
    (aj - ai < li - lj ∧ li - lj < bj - bi) := by
  omega

def Strict {I : Type} (s : I → Int) (i : I) : Prop :=
  ∀ j, j ≠ i → s j < s i

def BoundedRange {I : Type} (s : I → Int) (r : Int) : Prop :=
  ∀ j k, s j - s k ≤ r

-- A strict common gap larger than both ranges forces the same winner.
theorem certificate {I : Type} (l a b : I → Int) (i : I) (r : Int)
    (gap : ∀ j, j ≠ i → r < l i - l j)
    (ha : BoundedRange a r) (hb : BoundedRange b r) :
    Strict (fun k => l k + a k) i ∧ Strict (fun k => l k + b k) i := by
  constructor
  · intro j hj
    have := gap j hj
    have := ha j i
    change l j + a j < l i + a i
    omega
  · intro j hj
    have := gap j hj
    have := hb j i
    change l j + b j < l i + b i
    omega

-- Equally small margins or ties do not require a change, either.
theorem certificatePersists {I : Type} (l a b : I → Int) (i : I) (r t u : Int)
    (leader : Strict l i) (le : t ≤ u)
    (gap : ∀ j, j ≠ i → r < t * l i - t * l j)
    (ha : BoundedRange a r) (hb : BoundedRange b r) :
    Strict (fun k => u * l k + a k) i ∧ Strict (fun k => u * l k + b k) i := by
  apply certificate (fun k => u * l k) a b i r _ ha hb
  intro j hj
  have pos : 0 ≤ l i - l j := by
    have := leader j hj
    omega
  have h := Int.mul_le_mul_of_nonneg_right le pos
  rw [Int.mul_sub, Int.mul_sub] at h
  exact Int.lt_of_lt_of_le (gap j hj) h

theorem winnerUnique {I : Type} (s : I → Int) (i j : I)
    (hi : Strict s i) (hj : ∀ k, s k ≤ s j) : j = i := by
  by_cases h : j = i
  · exact h
  · have := hi j h
    have := hj i
    omega

-- The certification rule can be conservative. Only soundness is needed.
-- Every event records correctness for both writers and a Boolean certificate.
structure Event where
  left : Bool
  right : Bool
  fixed : Bool
  sound : fixed = true → left = right

def hit (x : Bool) : Int := if x then 1 else 0

def delta (e : Event) : Int := hit e.left - hit e.right
def free (e : Event) : Int := 1 - hit e.fixed

theorem eventBound (e : Event) : -free e ≤ delta e ∧ delta e ≤ free e := by
  rcases e with ⟨l, r, f, h⟩
  cases f
  · cases l <;> cases r <;> simp [delta, free, hit] <;> omega
  · have heq := h rfl
    subst r
    cases l <;> simp [delta, free, hit] <;> omega

theorem sampleBound (xs : List Event) :
    -(xs.map free).sum ≤ (xs.map delta).sum ∧
    (xs.map delta).sum ≤ (xs.map free).sum := by
  induction xs with
  | nil => simp
  | cons e rest ih =>
    have := eventBound e
    simp only [List.map_cons, List.sum_cons]
    omega

-- Concrete two-dimensional reversal. Coordinates scaled by 5 before
-- normalization. (8,4) and (2,4) become equally long (4,2) and (2,4).
def sq (x y : Int) := x*x + y*y
def dot (x y : Int) := x + 2*y

theorem normalizeReverses :
    sq 3 4 = 25 ∧ sq (-3) 4 = 25 ∧ sq 5 0 = 25 ∧
    dot 3 4 > dot (-3) 4 ∧ dot (3+5) 4 > dot (-3+5) 4 ∧
    3+5 = (2:Int)*4 ∧ (4:Int) = 2*2 ∧ (-3:Int)+5 = 2 ∧
    sq 4 2 = sq 2 4 ∧ 0 < sq 4 2 ∧ dot 4 2 < dot 2 4 := by
  decide

#print axioms postWrite
#print axioms opaqueRename
#print axioms reversal
#print axioms certificate
#print axioms certificatePersists
#print axioms winnerUnique
#print axioms eventBound
#print axioms sampleBound
#print axioms normalizeReverses
end WriteTime
