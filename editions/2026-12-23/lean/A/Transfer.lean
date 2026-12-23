import Std
/- Discrete facts used in Paper A. No floating point or distributional assumptions. -/
namespace Transfer

abbrev Label := Fin 4
abbrev World := Label × Label × Label × Label

def worlds : List World :=
  (List.finRange 4).flatMap fun a =>
  (List.finRange 4).flatMap fun b =>
  (List.finRange 4).flatMap fun c =>
  (List.finRange 4).filterMap fun d =>
    if a != b && a != c && a != d && b != c && b != d && c != d
    then some (a,b,c,d) else none

def answer (w : World) (i : Label) : Label :=
  match i.val with
  | 0 => w.1
  | 1 => w.2.1
  | 2 => w.2.2.1
  | _ => w.2.2.2

-- A coordinate is one query's right-hand category. Worlds use the new
-- output labels directly, absorbing any fixed left label permutation.
set_option maxRecDepth 2048
set_option maxHeartbeats 5000000

theorem orbitSize : worlds.length = 24 := by decide

theorem blind :
    ∀ i y : Label, (worlds.filter fun w => answer w i == y).length = 6 := by
  decide

def hit (p y : Label) : Nat := if p = y then 1 else 0

-- Two distinct answers that an observation cannot separate.
theorem pairBound (p a b : Label) (h : a ≠ b) : hit p a + hit p b ≤ 1 := by
  unfold hit
  split <;> split <;> simp_all

theorem ambiguous (pairs : List (Label × Label × Label))
    (h : ∀ t ∈ pairs, t.2.1 ≠ t.2.2) :
    (pairs.map fun t => hit t.1 t.2.1 + hit t.1 t.2.2).sum ≤ pairs.length := by
  induction pairs with
  | nil => simp
  | cons t ts ih =>
    have hh := pairBound t.1 t.2.1 t.2.2 (h t (by simp))
    have ht := ih (by intro a ha; exact h a (by simp [ha]))
    simp only [List.map_cons, List.sum_cons, List.length_cons]
    omega

-- Each split has three unordered possibilities. After the first five further
-- draws must repeat it. In units of paired worlds, a constant sequence loses
-- at least one out of two, all other sequences score at most two.
theorem sixSplitCap (hitsConstant hitsOther : Nat)
    (a : hitsConstant ≤ 3) (b : hitsOther ≤ 2 * (3^6 - 3)) :
    486 * (hitsConstant + hitsOther) ≤ 485 * (2 * 3^6) := by omega

-- Signed contrasts on four left and four right orthogonal categories.
def a : List Int := [1,1,-1,-1]
def b : List Int := [1,-1,1,-1]
def c : List Int := [1,-1,-1,1]
def h := a ++ b
def bridge := [a ++ a, b ++ b, c ++ c]
def dot (x y : List Int) : Int := (List.zipWith (· * ·) x y).sum
def amplify (g : List Int) :=
  List.zipWith (fun i j => i + dot g h * j) g h
def scores (weights : List (List Int)) : List (List Int) :=
  let cols := (List.range 8).map (fun j => weights.map (fun r => r[j]!))
  (cols.drop 4).map (fun r => (cols.take 4).map (dot r))

theorem orthogonal : scores bridge =
    [[3,-1,-1,-1],[-1,3,-1,-1],[-1,-1,3,-1],[-1,-1,-1,3]] := by decide
theorem oldNorm : dot h h = 8 := by decide
theorem adverse : scores (bridge.map amplify) =
    [[51,39,-41,-49],[-41,-29,31,39],[39,31,-29,-41],[-49,-41,39,51]] := by decide

#print axioms orbitSize
#print axioms blind
#print axioms ambiguous
#print axioms sixSplitCap
#print axioms orthogonal
#print axioms oldNorm
#print axioms adverse

-- Each row must have a unique maximum. Weight rows with opposite signs
-- contribute the same outer product. The repeated current splits leave
-- the same matrix up to multiplication by a positive scalar.
def targets (w : World) : List Label :=
  [w.1, w.2.1, w.2.2.1, w.2.2.2]

def trials (w : World) (useHistory : Bool) : List (List Int) :=
  let rows := [a,b,c].map fun v => v ++ ((targets w).map fun i => v[i.val]!)
  scores (if useHistory then rows.map amplify else rows)

def maximumFlags (r : List Int) : List Bool :=
  r.map (fun i => r.all (· ≤ i))

def uniqueRows (u : Bool) : Bool :=
  worlds.all fun w => (trials w u).all fun r =>
    ((maximumFlags r).filter id).length == 1

def totalHits (u : Bool) : Nat :=
  (worlds.map fun w =>
    let good := List.zipWith (fun r (i : Label) => (maximumFlags r)[i.val]!)
        (trials w u) (targets w)
    (good.filter id).length).sum

theorem noTies : uniqueRows false = true ∧ uniqueRows true = true := by decide
theorem performance : totalHits false = 96 ∧ totalHits true = 64 := by decide

#print axioms noTies
#print axioms performance
end Transfer
