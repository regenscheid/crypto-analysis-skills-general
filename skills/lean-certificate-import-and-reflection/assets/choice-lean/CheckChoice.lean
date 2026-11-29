import Choice
import Lean.Util.CollectAxioms
import Lean.Util.FoldConsts

example (x y z : Bool) :
    ((x && y) ^^ (!x && z)) = (z ^^ (x && (y ^^ z))) :=
  Choice.chEquivalence x y z

run_cmd
  for n in [``Choice.fileRefutation, ``Choice.gateSemantics, ``Choice.mismatchSemantics,
            ``Choice.counterexampleSatisfies, ``Choice.chEquivalence] do
    let axioms ← Lean.collectAxioms n
    let other := axioms.filter fun a => ![``propext, ``Classical.choice, ``Quot.sound].contains a
    unless other.isEmpty do throwError "{n} uses unexpected axioms {other.toList}"
    Lean.logInfo m!"{n} checked with {axioms.toList}"

-- The exercise asks for a deduction from the submitted certificate.
-- Expose the proof terms linking the source equation to the kernel checker.
run_cmd
  for (consumer, used) in [(``Choice.chEquivalence, ``Choice.encodingUnsat),
       (``Choice.chEquivalence, ``Choice.counterexampleSatisfies),
       (``Choice.encodingUnsat, ``Choice.fileRefutation),
       (``Choice.fileRefutation, ``LRATCatcher.checkKernel_sound)] do
    let .thmInfo info ← Lean.getConstInfo consumer | throwError "expected theorem {consumer}"
    unless info.value.getUsedConstants.contains used do
      throwError "{consumer} does not use {used} in its proof"
    Lean.logInfo m!"{consumer} uses {used}"
