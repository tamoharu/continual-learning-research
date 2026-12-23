import Std

/-!
All counts are natural numbers. A paired table in order
(both, lost, gained, neither) describes binary full-credit labels.
No stochastic or independence assumptions are used.
-/
namespace Audit

def Table (n a b h l g z : Nat) : Prop :=
  h + l + g + z = n ∧ h + l = a ∧ h + g = b

theorem gain_bounds (n a b g : Nat) :
    (∃ h l z, Table n a b h l g z) ↔
    a ≤ n ∧ b ≤ n ∧ b - a ≤ g ∧ g ≤ b ∧ g ≤ n - a := by
  constructor
  · rintro ⟨h,l,z,ht⟩
    unfold Table at ht
    omega
  · intro H
    refine ⟨b-g, a-(b-g), n-a-g, ?_⟩
    unfold Table
    omega

theorem tie_range (g : Nat) :
    (∃ h l z, Table 56 21 21 h l g z) ↔ g ≤ 21 := by
  rw [gain_bounds]
  omega

theorem agreement_of_margins (n a b h l g z : Nat)
    (ht : Table n a b h l g z) : a + g = b + l := by
  unfold Table at ht
  omega

/-- A blinded score change affects a single question-condition cell.
If at most k cells can flip, at most k point-counts of advantage can vanish.
The premises encode the adverse changes in counts directly. -/
theorem robust_gap (a b a' b' u v k : Nat)
    (hu : a' ≤ a + u) (hv : b ≤ b' + v) (hk : u + v ≤ k)
    (h : a + k < b) : a' < b' := by
  omega

/-!
A deliberately restrictive success model. The closed response can succeed only
with a stored, accessible item. With external text the observed success function
is unrestricted. It can differ for each question, probe and fitted system.
-/
inductive Probe (E : Type) where
  | closed
  | external (condition : E)

structure Mechanism (Q E : Type) where
  written : Q → Bool
  accessible : Q → Bool
  context : E → Q → Bool

def observe {Q E : Type} (m : Mechanism Q E) : Probe E → Q → Bool
  | .closed, q => m.written q && m.accessible q
  | .external e, q => m.context e q

/-- The complete set of feasible write masks, including intermediate cases. -/
theorem possible_writes {Q E : Type} (closed stored : Q → Bool)
    (ext : E → Q → Bool) :
    (∃ m : Mechanism Q E, m.written = stored ∧
      (∀ q, observe m .closed q = closed q) ∧
      (∀ e q, observe m (.external e) q = ext e q)) ↔
    (∀ q, closed q = true → stored q = true) := by
  constructor
  · rintro ⟨m,rfl,h,_⟩ q hc
    have hm := h q
    rw [hc] at hm
    exact (Bool.and_eq_true _ _ |>.mp hm).1
  · intro H
    refine ⟨⟨stored,closed,ext⟩, rfl, ?_, fun _ _ => rfl⟩
    intro q
    change (stored q && closed q) = closed q
    cases hc : closed q with
    | false => simp
    | true => rw [H q hc]; rfl

theorem same_transcript {Q E : Type} (closed : Q → Bool)
    (ext : E → Q → Bool) (q : Q) (miss : closed q = false) :
    ∃ m₁ m₂ : Mechanism Q E,
      m₁.written q = false ∧ m₂.written q = true ∧
      (∀ i, observe m₁ .closed i = closed i) ∧
      (∀ e i, observe m₁ (.external e) i = ext e i) ∧
      (∀ t i, observe m₁ t i = observe m₂ t i) := by
  obtain ⟨m₁,h₁,c₁,x₁⟩ := (possible_writes closed closed ext).mpr (fun _ h => h)
  obtain ⟨m₂,h₂,c₂,x₂⟩ := (possible_writes closed (fun _ => true) ext).mpr (fun _ _ => rfl)
  refine ⟨m₁,m₂,by rw [h₁,miss],by rw [h₂],c₁,x₁,?_⟩
  intro t i
  cases t with
  | closed => rw [c₁,c₂]
  | external e => rw [x₁,x₂]

end Audit
#print axioms Audit.gain_bounds
#print axioms Audit.tie_range
#print axioms Audit.agreement_of_margins
#print axioms Audit.robust_gap
#print axioms Audit.possible_writes
#print axioms Audit.same_transcript

namespace Audit

/-- Conservative transfer to other graders. For every per-cell binary compromise
    lying between labels of judges J and K, the advantage of G over X falls
    between two extreme relabelings, each attainable by a per-cell choice. -/
theorem disagreement_envelope (gx gg xx xg : Nat)
    (hG : gx ≤ gg) (hX : xx ≤ xg) :
    ∀ d : Int, (∃ g x : Nat, gx ≤ g ∧ g ≤ gg ∧ xx ≤ x ∧ x ≤ xg ∧
                         d = (g:Int) - (x:Int)) ↔
                 (gx:Int) - (xg:Int) ≤ d ∧ d ≤ (gg:Int) - (xx:Int) := by
  intro d
  constructor
  · rintro ⟨g,x,h₁,h₂,h₃,h₄,rfl⟩
    omega
  · rintro ⟨h₁,h₂⟩
    by_cases h : (gx:Int) - (xx:Int) ≤ d
    · refine ⟨(d + xx).toNat,xx,?_⟩
      omega
    · refine ⟨gx,((gx:Int) - d).toNat,?_⟩
      omega

end Audit
#print axioms Audit.disagreement_envelope

namespace Audit

/-- A question contributes a choice of any integer in [lo,hi].
    Identical answer pairs can be encoded with the singleton interval [0,0]. -/
structure Interval where
  lo : Int
  hi : Int
  valid : lo ≤ hi

def lower : List Interval → Int
  | [] => 0
  | i :: is => i.lo + lower is

def upper : List Interval → Int
  | [] => 0
  | i :: is => i.hi + upper is

def attainable : List Interval → Int → Prop
  | [], d => d = 0
  | i :: is, d => ∃ x, i.lo ≤ x ∧ x ≤ i.hi ∧ attainable is (d - x)

theorem valid_sums (is : List Interval) : lower is ≤ upper is := by
  induction is with
  | nil => exact Int.le_refl _
  | cons i rest ih =>
    exact Int.add_le_add i.valid ih

theorem attainable_iff (is : List Interval) (d : Int) :
    attainable is d ↔ lower is ≤ d ∧ d ≤ upper is := by
  induction is generalizing d with
  | nil => simp [attainable,lower,upper]; omega
  | cons i rest ih =>
    simp only [attainable,lower,upper,ih]
    have hi := i.valid
    have hr := valid_sums rest
    constructor
    · rintro ⟨x,h₁,h₂,h₃,h₄⟩
      omega
    · rintro ⟨h₁,h₂⟩
      by_cases h : d - upper rest ≤ i.lo
      · exact ⟨i.lo, by omega⟩
      · exact ⟨d - upper rest, by omega⟩

end Audit
#print axioms Audit.valid_sums
#print axioms Audit.attainable_iff
