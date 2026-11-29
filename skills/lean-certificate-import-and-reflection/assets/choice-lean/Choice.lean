import LRATCatcher.Reflect

open Std.Sat
open LRATCatcher

namespace Choice

/-- FIPS 180-4 §4.1.2, evaluated at one bit. -/
def reference (x y z : Bool) := (x && y) ^^ (!x && z)
def optimized (x y z : Bool) := z ^^ (x && (y ^^ z))

private def clause (lits : List Int) : CNF.Clause Nat :=
  .ofLiterals (lits.map dimacsLit)

private def xorGate (a b c : Int) : Array (CNF.Clause Nat) :=
  #[clause [-a, -b, -c], clause [a, b, -c], clause [-a, b, c], clause [a, -b, c]]

def gates : CNF Nat :=
  ⟨#[clause [-1, -2, 4], clause [-1, 2, -4], clause [1, -3, 4], clause [1, 3, -4]]
    ++ xorGate 2 3 5 ++ #[clause [-1, -5, 6], clause [1, -6], clause [5, -6]]
    ++ xorGate 3 6 7⟩

def mismatch : CNF Nat := ⟨#[clause [4, 7], clause [-4, -7]]⟩

/-- DIMACS variables 1 through 7 correspond to internal indices 0 through 6. -/
def wires (x y z r d a o : Bool) : Nat → Bool
  | 0 => x | 1 => y | 2 => z | 3 => r | 4 => d | 5 => a | 6 => o | _ => false

-- Check domain correspondence on *all* auxiliary assignments before imposing inequality.
theorem gateSemantics : ∀ x y z r d a o : Bool,
    (gates.eval (wires x y z r d a o) = true) ↔
    r = reference x y z ∧ d = (y ^^ z) ∧ a = (x && d) ∧ o = (z ^^ a) := by
  decide +kernel

theorem mismatchSemantics : ∀ x y z r d a o : Bool,
    (mismatch.eval (wires x y z r d a o) = true) ↔ r ≠ o := by
  decide +kernel

-- The command embeds the parsed file as a literal CNF and checks the LRAT by kernel reduction.
lrat_reflect +kernel fileRefutation "choice.cnf" "choice.lrat.txt"

/-- Definitional equality ties the file-based theorem to these exact gate and mismatch clauses. -/
theorem encodingUnsat : (gates ++ mismatch).Unsat := fileRefutation

theorem counterexampleSatisfies (x y z : Bool) (bad : reference x y z ≠ optimized x y z) :
    (gates ++ mismatch).eval
      (wires x y z (reference x y z) (y ^^ z) (x && (y ^^ z)) (optimized x y z)) = true := by
  rw [CNF.eval_append]
  exact Bool.and_eq_true_iff.mpr
    ⟨(gateSemantics ..).mpr ⟨rfl, rfl, rfl, rfl⟩, (mismatchSemantics ..).mpr bad⟩

theorem chEquivalence (x y z : Bool) : reference x y z = optimized x y z := by
  apply Decidable.byContradiction
  intro bad
  have accepted := counterexampleSatisfies x y z bad
  rw [encodingUnsat _] at accepted
  contradiction

end Choice
