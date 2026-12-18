import Mathlib.Data.Fintype.Perm

namespace ContinualLearning.CorrectionPermutation

variable {m : ℕ} {S : Type*}

theorem outside (hm : 3 ≤ m) (a b : Fin m) :
    ∃ i : Fin m, i ≠ a ∧ i ≠ b := by
  by_contra h
  rw [not_exists] at h
  have h0 := h ⟨0, by omega⟩
  have h1 := h ⟨1, by omega⟩
  have h2 := h ⟨2, by omega⟩
  simp only [ne_eq, Fin.ext_iff] at h0 h1 h2
  omega

variable (E : Equiv.Perm (Fin m) → S)

section B3
variable (D : S → Fin m → Fin m → Fin m)
  (correct : ∀ p i c, i ≠ p c → D (E p) i c = p c)

include correct in
theorem b3_injective (hm : 3 ≤ m) : Function.Injective E := by
  intro p q eq
  apply Equiv.ext
  intro c
  obtain ⟨i, hp, hq⟩ := outside hm (p c) (q c)
  rw [← correct p i c hp, ← correct q i c hq, eq]

include correct in
theorem b3_card [Fintype S] (hm : 3 ≤ m) : Nat.factorial m ≤ Fintype.card S := by
  simpa only [Fintype.card_perm, Fintype.card_fin] using
    Fintype.card_le_of_injective E (b3_injective E D correct hm)

end B3

section B4
variable (D : S → Fin m → Fin m → Finset (Fin m))
  (correct : ∀ p c d, c ≠ d → D (E p) c d = {p c, p d})

include correct in
theorem b4_injective (hm : 3 ≤ m) : Function.Injective E := by
  intro p q eq
  apply Equiv.ext
  intro c
  -- Avoid the one index that could hide p c in the other slot of the pair.
  obtain ⟨d, hc, hd⟩ := outside hm c (q.symm (p c))
  have mem : p c ∈ ({q c, q d} : Finset (Fin m)) := by
    rw [← correct q c d hc.symm, ← eq, correct p c d hc.symm]
    exact Finset.mem_insert_self _ _
  simp only [Finset.mem_insert, Finset.mem_singleton] at mem
  exact mem.resolve_right fun h => hd (q.injective (h.symm.trans (q.apply_symm_apply _).symm))

include correct in
theorem b4_card [Fintype S] (hm : 3 ≤ m) : Nat.factorial m ≤ Fintype.card S := by
  simpa only [Fintype.card_perm, Fintype.card_fin] using
    Fintype.card_le_of_injective E (b4_injective E D correct hm)

end B4

#print axioms outside
#print axioms b3_injective
#print axioms b3_card
#print axioms b4_injective
#print axioms b4_card

end ContinualLearning.CorrectionPermutation
