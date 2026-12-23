import Std

/- Replacing replay records under a projected teacher and a symmetric update.
   Type variables stand for complete inputs, observable keys, labels, current
   training information (including coupled randomness), and learner states. -/
namespace Replay
variable {X K Y C S : Type} [DecidableEq K]

/-- A positional subsample can reproduce a prescribed bag of keys iff
    every key occurs often enough in the candidate list. -/
theorem feasible (key : X → K) (pool : List X) (want : List K) :
    (∃ picked : List X, picked.Sublist pool ∧ (picked.map key).Perm want) ↔
      ∀ k, want.count k ≤ (pool.map key).count k := by
  constructor
  · rintro ⟨zs, sub, hp⟩ k
    rw [← hp.count_eq k]
    exact (sub.map key).count_le k
  · induction pool generalizing want with
    | nil =>
      intro h
      refine ⟨[], .slnil, List.perm_iff_count.mpr ?_⟩
      intro k
      exact Nat.le_antisymm (by simp) (h k)
    | cons x xs ih =>
      intro h
      by_cases hx : key x ∈ want
      · have smaller : ∀ k, (want.erase (key x)).count k ≤ (xs.map key).count k := by
          intro k
          specialize h k
          rw [List.map_cons, List.count_cons] at h
          rw [List.count_erase]
          omega
        obtain ⟨zs, sub, hp⟩ := ih _ smaller
        refine ⟨x :: zs, sub.cons_cons x, ?_⟩
        exact (hp.cons (key x)).trans (List.perm_cons_erase hx).symm
      · have smaller : ∀ k, want.count k ≤ (xs.map key).count k := by
          intro k
          by_cases hk : key x = k
          · subst k
            simp [List.count_eq_zero_of_not_mem hx]
          · specialize h k
            simpa [List.count_cons, hk] using h
        obtain ⟨zs, sub, hp⟩ := ih _ smaller
        exact ⟨zs, sub.cons x, hp⟩

def symmetric (fit : S → C → List (K × Y) → S) : Prop :=
  ∀ s c a b, a.Perm b → fit s c a = fit s c b

def step (key : X → K) (teacher : S → K → Y)
    (fit : S → C → List (K × Y) → S) (s : S) (c : C) (old : List X) : S :=
  fit s c ((old.map key).map fun k => (k, teacher s k))

def trajectory (key : X → K) (teacher : S → K → Y)
    (fit : S → C → List (K × Y) → S) (s : S) : List (C × List X) → List S
  | [] => [s]
  | (c, xs) :: rest =>
    s :: trajectory key teacher fit (step key teacher fit s c xs) rest

/-- The source and its replacement are chosen at each stage. Neither teacher
    targets nor subsequent states have to be assumed equal. -/
theorem sameTrace (key : X → K) (teacher : S → K → Y)
    (fit : S → C → List (K × Y) → S) (sym : symmetric fit)
    (s : S) (plan : List (C × List X × List X))
    (matched : ∀ p ∈ plan, ∀ k, (p.2.1.map key).count k = (p.2.2.map key).count k) :
    trajectory key teacher fit s (plan.map fun p => (p.1, p.2.1)) =
    trajectory key teacher fit s (plan.map fun p => (p.1, p.2.2)) := by
  induction plan generalizing s with
  | nil => rfl
  | cons p ps ih =>
    rcases p with ⟨c,xs,ys⟩
    have hp : (xs.map key).Perm (ys.map key) :=
      List.perm_iff_count.mpr (matched _ (List.mem_cons_self ..))
    have hstep : step key teacher fit s c xs = step key teacher fit s c ys :=
      sym s c _ _ (hp.map (fun k => (k, teacher s k)))
    simp only [List.map_cons, trajectory, hstep]
    exact congrArg (List.cons s) (ih _ fun q h => matched q (List.mem_cons_of_mem _ h))

/-- Equality against every symmetric observer is sharp. A key-count observer
    distinguishes any mismatch. This is a universal statement, not necessity
    for a particular trained model. -/
theorem allObservers (key : X → K) (a b : List X) :
    (∀ f : List K → Nat, (∀ u v, List.Perm u v → f u = f v) →
        f (a.map key) = f (b.map key)) ↔
    ∀ k, (a.map key).count k = (b.map key).count k := by
  constructor
  · intro h k
    exact h (List.count k) (fun _ _ hp => hp.count_eq k)
  · intro h f hf
    exact hf _ _ (List.perm_iff_count.mpr h)

/-- One key, two possible contexts. A context-sensitive update can distinguish
    these two singletons even though no key-count observer can. -/
theorem contextFailure :
    ∃ a b : List (Unit × Bool),
      (∀ k, (a.map Prod.fst).count k = (b.map Prod.fst).count k) ∧
      (a.map Prod.snd).count true ≠ (b.map Prod.snd).count true := by
  refine ⟨[((),true)], [((),false)], fun _ => rfl, ?_⟩
  decide
end Replay

#print axioms Replay.feasible
#print axioms Replay.sameTrace
#print axioms Replay.allObservers
#print axioms Replay.contextFailure
