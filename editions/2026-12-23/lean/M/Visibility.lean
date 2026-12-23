import Std

/- A fixed target, a strict query order, and an independent storage ordering.
   Old events are listed in storage order. A true flag means this old event
   outranks the target. The target itself has flag false. All budgets are
   prefix lengths. Recent events are compulsory. -/
namespace Visibility

def ahead : List Bool → Nat → Nat
  | [], _ => 0
  | _ :: _, 0 => 0
  | b :: bs, m+1 => b.toNat + ahead bs m

theorem ahead_mono {i j : Nat} (flags : List Bool) (ij : i ≤ j) :
    ahead flags i ≤ ahead flags j := by
  induction flags generalizing i j with
  | nil => simp [ahead]
  | cons b bs ih =>
    cases i with
    | zero => simp [ahead]
    | succ i =>
      cases j with
      | zero => omega
      | succ j =>
        simp only [ahead]
        exact Nat.add_le_add_left (ih (by omega)) _

-- One beyond the list if too few flags fire, zero if no slots remain.
def exitAt : List Bool → Nat → Nat
  | _, 0 => 0
  | [], _+1 => 1
  | false :: xs, s+1 => exitAt xs (s+1) + 1
  | true :: xs, s+1 => exitAt xs s + 1

theorem before_exit (flags : List Bool) (m s : Nat) (bound : m ≤ flags.length) :
    ahead flags m < s ↔ m < exitAt flags s := by
  induction flags generalizing m s with
  | nil =>
    simp at bound
    cases s <;> simp [bound, ahead, exitAt]
  | cons b bs ih =>
    cases s with
    | zero => simp [exitAt]
    | succ s =>
      cases m with
      | zero => cases b <;> simp [ahead, exitAt]
      | succ m =>
        have h : m ≤ bs.length := by simpa using bound
        cases b with
        | false => simpa [ahead, exitAt] using ih m (s+1) h
        | true =>
          have step := ih m s h
          simp [ahead, exitAt, Bool.toNat]
          omega

-- p = 0 for a compulsory target, otherwise its one-based storage position.
def hit (flags : List Bool) (p r k m : Nat) : Prop :=
  p ≤ m ∧ r + ahead flags m < k

theorem interval (flags : List Bool) (p r k m : Nat) (bound : m ≤ flags.length) :
    hit flags p r k m ↔ p ≤ m ∧ m < exitAt flags (k-r) := by
  rw [← before_exit flags m (k-r) bound]
  unfold hit
  omega

theorem at_entry (flags : List Bool) (p r k : Nat) (valid : p ≤ flags.length) :
    (∃ m, m ≤ flags.length ∧ hit flags p r k m) ↔ hit flags p r k p := by
  constructor
  · rintro ⟨m, _, hp, hk⟩
    exact ⟨Nat.le_refl _, Nat.lt_of_le_of_lt (Nat.add_le_add_left (ahead_mono flags hp) _) hk⟩
  · intro yes
    exact ⟨p, valid, yes⟩

theorem recent_persistence {i j r k : Nat} (flags : List Bool) (ij : i ≤ j)
    (later : hit flags 0 r k j) : hit flags 0 r k i :=
  ⟨Nat.zero_le _, Nat.lt_of_le_of_lt (Nat.add_le_add_left (ahead_mono flags ij) _) later.2⟩

/- Category counts for arbitrary selection at exact size m. Old competitors
   have capacity h, old noncompetitors n-h. If the target is old one
   noncompetitor must be reserved for it (t=1), otherwise t=0. -/
def feasible (n h t m r k : Nat) : Prop :=
  ∃ a b : Nat, a ≤ h ∧ t ≤ b ∧ b ≤ n-h ∧ a+b = m ∧ r+a < k

theorem optimum {n h t m r k : Nat} (cap : h+t ≤ n) (budget : m ≤ n) :
    feasible n h t m r k ↔ t ≤ m ∧ r + (m - (n-h)) < k := by
  constructor
  · rintro ⟨a,b,_,_,_,_,_⟩
    omega
  · intro cond
    refine ⟨m-(n-h), min m (n-h), ?_⟩
    omega

-- A target can be found at a smaller budget and evicted at full retention.
example : hit [false,true,true] 1 0 2 2 ∧ ¬ hit [false,true,true] 1 0 2 3 := by
  simp [hit,ahead,Bool.toNat]

#print axioms ahead_mono
#print axioms before_exit
#print axioms interval
#print axioms at_entry
#print axioms recent_persistence
#print axioms optimum
end Visibility
