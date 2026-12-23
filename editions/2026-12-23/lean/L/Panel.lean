-- Generated from data/audit.csv by code/panel.py. Order follows the audit table.
import Audit
open Audit
namespace Panel

def data : List (Nat × Interval) := [
  (42, ⟨0, 0, by decide⟩),
  (42, ⟨-1, 0, by decide⟩),
  (49, ⟨1, 1, by decide⟩),
  (43, ⟨1, 1, by decide⟩),
  (42, ⟨0, 1, by decide⟩),
  (43, ⟨0, 0, by decide⟩),
  (42, ⟨1, 1, by decide⟩),
  (50, ⟨1, 1, by decide⟩),
  (44, ⟨0, 1, by decide⟩),
  (42, ⟨0, 0, by decide⟩),
  (43, ⟨0, 1, by decide⟩),
  (42, ⟨0, 0, by decide⟩),
  (50, ⟨0, 0, by decide⟩),
  (50, ⟨0, 0, by decide⟩),
  (49, ⟨0, 0, by decide⟩),
  (49, ⟨1, 1, by decide⟩),
  (50, ⟨-1, 0, by decide⟩),
  (44, ⟨0, 0, by decide⟩),
  (49, ⟨0, 1, by decide⟩),
  (43, ⟨0, 1, by decide⟩),
  (43, ⟨0, 0, by decide⟩),
  (49, ⟨1, 1, by decide⟩),
  (42, ⟨0, 0, by decide⟩),
  (43, ⟨1, 1, by decide⟩),
  (42, ⟨0, 0, by decide⟩),
  (43, ⟨-1, 1, by decide⟩),
  (42, ⟨0, 0, by decide⟩),
  (50, ⟨0, 0, by decide⟩),
  (50, ⟨1, 1, by decide⟩),
  (42, ⟨0, 0, by decide⟩),
  (43, ⟨0, 1, by decide⟩),
  (49, ⟨1, 1, by decide⟩),
  (43, ⟨0, 0, by decide⟩),
  (49, ⟨0, 1, by decide⟩),
  (42, ⟨0, 0, by decide⟩),
  (50, ⟨0, 1, by decide⟩),
  (49, ⟨1, 1, by decide⟩),
  (43, ⟨1, 1, by decide⟩),
  (42, ⟨0, 0, by decide⟩),
  (43, ⟨1, 1, by decide⟩),
  (49, ⟨0, 0, by decide⟩),
  (43, ⟨0, 0, by decide⟩),
  (42, ⟨0, 0, by decide⟩),
  (49, ⟨0, 1, by decide⟩),
  (49, ⟨0, 1, by decide⟩),
  (42, ⟨1, 1, by decide⟩),
  (50, ⟨0, 1, by decide⟩),
  (50, ⟨0, 0, by decide⟩),
  (49, ⟨1, 1, by decide⟩),
  (42, ⟨0, 1, by decide⟩),
  (50, ⟨0, 0, by decide⟩),
  (42, ⟨1, 1, by decide⟩),
  (43, ⟨0, 1, by decide⟩),
  (49, ⟨0, 0, by decide⟩),
  (43, ⟨0, 0, by decide⟩),
  (42, ⟨0, 1, by decide⟩)]
def full := data.map Prod.snd
def withoutDialog (dialog : Nat) := (data.filter fun row => row.1 != dialog).map Prod.snd

theorem primary (d : Int) : attainable full d ↔ 12 ≤ d ∧ d ≤ 30 := by
  rw [attainable_iff]
  have lo : lower full = 12 := by decide
  have hi : upper full = 30 := by decide
  rw [lo,hi]

theorem deletions : [42,43,44,49,50].map (fun n => lower (withoutDialog n)) =
    [10,9,12,6,11] := by decide
end Panel
#print axioms Panel.primary
#print axioms Panel.deletions
