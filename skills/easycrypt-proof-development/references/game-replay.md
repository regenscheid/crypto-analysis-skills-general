# Build and check a probabilistic game hop

An arbitrary observer chooses a bit and retains its internal state. The
real game gives it that message masked by a
fresh uniform bit. The ideal game gives it a fresh uniform bit directly. Each
game returns the observer's decision. The final lemma equates the probabilities
of returning true for every observer and starting memory. [Game source](../assets/PadHop.ec)

### Replay the two files

Use EasyCrypt release `r2026.10` (commit `859766e`), Why3 1.8.2 and Z3
4.13.4 for this example. Start in the skill's directory. The consumer has
its own copy of the intended probability statement and the truth table of the
XOR mask. The replay script checks both project files for admissions, axiom
declarations and pragmas before compiling them in order. [Consumer](../assets/CheckPad.ec) · [Replay script](../scripts/check_pad.sh)

```sh
work=$(mktemp -d)
cp assets/PadHop.ec assets/CheckPad.ec "$work/"
easycrypt config
why3 --version
sh scripts/check_pad.sh "$work"
```

The script must exit zero and print `expected` quantified over the observer
and memory. It compiles `PadHop.ec` directly before importing it in
`CheckPad.ec`. A successful consumer compile alone can accept an imported game
whose own proof fails. The fresh copy and `-no-eco` exclude pre-existing
project results and new project cache files. The proof uses the release's
imported theories and an SMT discharge through Why3. If working from the
text packet, review both `.ec` sources for the constructs above and run the
same compilation sequence in the directory containing those files.

```sh
easycrypt compile -no-eco -p Z3@4.13.4 PadHop.ec &&
  easycrypt compile -no-eco -p Z3@4.13.4 -I . CheckPad.ec
```

With the pinned Linux/amd64 image available locally, this is the equivalent
replay from the skill directory using a read-only mount.

```sh
image=ghcr.io/easycrypt/ec-test-box@sha256:088c43a76683cdc791a6ddbe4adca259a0caa2e3243d3c664c332d28586c956d
docker run --rm --network=none -v "$PWD:/skill:ro" -w /skill "$image" \
  opam exec -- sh scripts/check_pad.sh assets
```

To replay both games and the semantic review exercises, use the same image
and run `opam exec -- sh scripts/check_games.sh` from the mounted skill.
The second example proves a query-dependent bound for a cached ideal hash.
[Adaptive birthday replay](birthday-replay.md)

### Develop a neighboring hop

1. Write the two programs and the event whose probabilities are to be related.
   Keep the adversary's module type, oracle permissions, visible state, and
   sampling order explicit. A change of advantage convention can introduce a
   factor of two even when the program equivalence is exact.
2. State the relational invariant. Here the adversary starts in identical
   states and finishes with identical states and outputs. The two `call`
   tactics couple the same adversary calls. The argument of `rnd` is the
   map from the real key to the ideal ciphertext. `maskK` proves the map is
   its own inverse, and uniform sampling gives equal mass to the paired bits.
3. Inspect the remaining goal after each step. On this release,
   `easycrypt llm -lastgoals -p Z3@4.13.4 PadHop.ec` reports the failed
   judgment when a tactic stops. A missing state invariant, a distribution
   equality and a termination obligation need different lemmas.
4. For a reduction, construct the simulator, bound its query use and compose
   the per-hop probability relations. This example equates the probability
   masses of two executions, including when the observer can diverge. A
   conclusion that an experiment returns a bit with total probability one
   would require losslessness of the relevant procedures. [EasyCrypt game tutorial](https://easycrypt.gitlab.io/easycrypt-web/docs/tutorials/encryption-from-prf/proof/)

For a public-key reduction, the same release's `examples/elgamal.ec` can be
replayed with `easycrypt compile -no-eco -p Z3@4.13.4 elgamal.ec` from a
directory containing that file. Inspect the statement printed for `conclusion`,
the constructed DDH distinguisher, and the two explicit losslessness
hypotheses. The one-time pad example gives an equality without a computational
assumption. The ElGamal theorem relates CPA and DDH advantages. [Pinned ElGamal source](https://github.com/EasyCrypt/easycrypt/blob/859766e50e936fb9e420fb6fb1ad8824ffb8d83e/examples/elgamal.ec)

For a new proof, extend the pad to two encryptions. The observer chooses the
second message after seeing the first ciphertext and retains state through
its final decision. Prove the two-round program equivalence against the
fixed games and independent consumer. [Two-round authoring exercise](game-authoring.md#a-pad-with-two-adaptive-messages)

### Challenge a submitted proof

EasyCrypt can accept an explicit `admit` even when the underlying lemma is
false. The script's text scan is scoped to these two small, admission-free
files. For a larger project, follow local imports, check each project file
directly and inspect axioms, clone assumptions, pragmas, and solver choices.
Record the theories taken as dependencies. Checking project files and checking
all imported library sources are separately reportable results. EasyCrypt's
`-check-all` requests the latter. With the pinned image and Z3 4.13.4 alone,
that optional run stops in the imported integer theory.

For a semantic negative control, replace only `k <$ {0,1};` with
`k <$ dunit false;` in a disposable copy of the real game. Rerun the script
against that directory. It must stop on the failed game proof.
An observer that chooses true and returns the bit it sees succeeds with
probability one in that real game and one half in the ideal game. Keep the
consumer fixed while modifying the proof under review. Independently, change
the operator `mask m k` to return `k` and adapt its involution proof if needed.
The security equality still holds because the output is uniform. The consumer's
`intended_mask` lemma rejects the change because masking must also implement XOR.
