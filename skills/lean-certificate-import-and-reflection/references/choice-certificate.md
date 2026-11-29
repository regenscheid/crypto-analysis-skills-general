# Prove a SHA-256 bit identity using the submitted LRAT proof

The consumer asks whether the FIPS 180-4 choice bit equals `z XOR (x AND (y XOR z))`
for every input. The split into a gate model, an output mismatch and a certificate
lets a reviewer tell which part would break if a circuit wire changed.
[Lean development](../assets/choice-lean/Choice.lean) · [Independent consumer](../assets/choice-lean/CheckChoice.lean) · [FIPS 180-4 §4.1.2](https://doi.org/10.6028/NIST.FIPS.180-4)

### Replay

From the repository root use `python3 tools/replay_proofs.py --only sat-lean`.
For a standalone replay, start in this skill with the SAT skill beside it.
Copy the canonical input and certificate into the project before invoking Lake.
The project pins Lean 4.36.0 and LRAT-Catcher revision `1362d2b`.
[Input](../../sat-lrat-certification/assets/choice.cnf) · [LRAT certificate](../../sat-lrat-certification/assets/choice.lrat.txt) · [Pinned importer](https://github.com/leansolving/lrat-catcher/tree/1362d2bbeec8e1d18fce811b48554a6696a0cb91)

```sh
project=$(mktemp -d)
cp -R assets/choice-lean/. "$project/"
cp ../sat-lrat-certification/assets/choice.cnf ../sat-lrat-certification/assets/choice.lrat.txt "$project/"
cd "$project"
lake build Choice && lake env lean CheckChoice.lean
```

`gateSemantics` checks all 128 assignments to the inputs and auxiliary wires.
It omits the mismatch clauses so equal-output assignments can test the circuit.
`mismatchSemantics` independently requires both directions of inequality.
`fileRefutation` uses `lrat_reflect +kernel` on the supplied files. The inferred
type embeds the parsed clauses. Assigning that theorem to `encodingUnsat` checks
that the embedded clauses agree with the declared gates and mismatch.
`counterexampleSatisfies` then constructs the assignment from a disagreement
between the source expressions. Combining it with the refutation yields
`Choice.chEquivalence`. The consumer checks the final source-level equation,
audits transitive axioms against the three named Lean foundations, and inspects
the proof terms linking the equation to the encoding and LRAT-Catcher's kernel
soundness theorem. A truth-table proof of the same equation compiles. The
replay includes this substitution and checks that the dependency audit detects it.

### Exercises

**Author.** State and prove that the two SHA-256 `Ch` word expressions agree at
all 32 positions. Use `chEquivalence` on individual bits and word
extensionality. Give the reviewer the word statement before writing its proof.

**Reviewer.** Change the optimized mask to `x AND y` and keep the certificate,
gate definitions and consumer fixed. Locate the first failed correspondence
obligation and give a concrete input. Also replace the certificate with
`18 0 1 0` in a disposable copy. Elaborate `Choice.lean` directly after
changing the external proof file so an incremental build cannot reuse it.
