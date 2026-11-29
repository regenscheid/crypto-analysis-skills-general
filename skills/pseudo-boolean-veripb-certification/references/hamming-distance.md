# Certify a minimum distance with VeriPB

Minimize the Hamming weight of a nonzero word satisfying the three parity
checks of the binary [7,4,3] Hamming code. The model assigns one Boolean
variable to each bit, prices every bit at one, and excludes the zero word.
For each parity row, eight clauses exclude the odd assignments on its four
columns. The helper checks the parity clauses against an independent syndrome
calculation on all 128 words before invoking VeriPB. [Optimization instance](../assets/distance.opb) · [Proof](../assets/distance.pbp) · [Replay script](../scripts/replay_distance.py)

The incumbent has support {1, 2, 3}. Its syndrome is zero and its weight is
three. After logging that solution, the proof considers an improvement of
weight at most two. Setting any two bits would force the remaining bits to
zero and violate a parity row. The resulting pair exclusions then rule out
all singletons. The checker certifies both bounds with the same objective.
Because the code is linear, the minimum nonzero weight is its minimum
distance. [VeriPB proof format](https://veripb.org/) · [Checker source at release 3.0.2](https://gitlab.com/MIAOresearch/software/VeriPB/-/tree/c648bac06be995b82bd218e248f005140fc8ce11)

From this skill run the following with VeriPB 3.0.2 on PATH. The helper
accepts `--checker /path/to/veripb` and requires a new output directory.

```sh
python3 scripts/replay_distance.py distance-run
```

Read `optimum.log` for `s VERIFIED BOUNDS 3 <= obj <= 3` and
`unpriced-bit.log` for the rejection of the changed objective. The repository
command is `python3 tools/replay_proofs.py --only veripb`.

**Author.** Formulate the minimum-distance problem after appending an
overall even-parity check bit. Supply a feasible word, a lower-bound proof
and the objective actually used to price the added bit.

**Reviewer.** Remove bit 3 from the original cost function while retaining
the same code and upper-bound witness. Recalculate its price and check
the submitted proof against the changed instance. Explain which side of the
reported optimum the witness now contradicts.
