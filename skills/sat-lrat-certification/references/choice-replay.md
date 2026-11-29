# A Boolean equivalence with both SAT and UNSAT evidence

FIPS 180-4 §4.1.2 defines the SHA-256 word function `Ch(x,y,z)`. At one bit it
selects `y` if `x` is set and `z` otherwise. Consider an implementation
`z XOR (x AND (y XOR z))`. The generator encodes each circuit and requires
different outputs. A satisfying assignment would therefore be a counterexample. [FIPS 180-4](https://doi.org/10.6028/NIST.FIPS.180-4) · [Generator and replay script](../scripts/replay_choice.py)

| DIMACS variable | Meaning |
|---|---|
| 1, 2, 3 | Input bits `x, y, z` |
| 4 | Reference choice bit |
| 5, 6, 7 | `y XOR z`, masked term, implementation output |

The script checks all eight input triples **before** requiring unequal outputs.
For each input, exactly one auxiliary assignment must satisfy the circuit, and
its values must agree with direct evaluation. It also checks that the two
mismatch clauses accept exactly the assignments with unequal output bits,
in either order. Without this check, one polarity of counterexample could
disappear from the search. Enlarging or pruning the domain requires a
new correspondence argument. The universal word result follows pointwise for
aligned bits since all operations in this formula act independently by lane.

### Verify the supplied proof

Start in this skill's directory. The input and an ASCII LRAT refutation are
bundled. They can be checked without running a SAT solver. The recorded tools
are CaDiCaL 2.1.3 and lrat-trim 0.2.1-rc3 at `4231949`.
[Input CNF](../assets/choice.cnf) · [ASCII LRAT proof](../assets/choice.lrat.txt) · [Checker source](https://github.com/arminbiere/lrat-trim/tree/423194927df747528d5b7364806b5b77b2660c12)

```sh
sha256sum assets/choice.cnf
lrat-trim assets/choice.cnf assets/choice.lrat.txt
```

The input digest is `95f5508d9c4f5c8747a2cefe1d89de2e6c478cb77060e0f73285c80426c42d84`.
This checker prints `s VERIFIED` and returns **20** on successful refutation.
Inspect both the verdict and the process status. Other checkers can have
different status conventions.

### Generate fresh evidence and test a change

```sh
python3 scripts/replay_choice.py choice-run
```

Give a new output directory. The script accepts `--solver` and `--checker`
for executables outside `PATH`. It regenerates the CNF, compares its bytes to
the fixture, replays the bundled proof, runs
`cadical --lrat --no-binary choice.cnf fresh.lrat`, and checks the fresh proof
independently. Inspect `invalid-check.log` for the rejection of the false
empty-clause derivation. Its cited antecedent fails to propagate a unit.

The second instance changes the masked term to `x AND y`. The solver must
return SAT (10). The script verifies every clause, decodes the full model,
and prints an input where the two source functions differ. Inspect the saved
`sat.log`, both CNFs, LRAT files and checker logs in the output directory.
A timeout or missing proof leaves the finite claim open. For a larger problem
substitute a proof of the circuit-to-CNF correspondence for exhaustive
validation, and preserve the solver/checker pins and exact formula.

**Author exercise.** Encode the SHA-256 majority bit both as the majority of
three inputs and as `(x AND y) OR (z AND (x XOR y))`. Give an independent
reviewer the two source predicates, the variable map and a replayable refutation.

**Reviewer exercise.** Replace the two unequal-output clauses by constraints
requiring only “reference true, implementation false.” Keep the changed
circuit in the walkthrough. Find the opposite-polarity counterexample that
this submission omits. To check a refutation through to a theorem on input
bits, continue with the [Lean certificate exercise](../../lean-certificate-import-and-reflection/references/choice-certificate.md).
