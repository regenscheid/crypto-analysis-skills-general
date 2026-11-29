# Develop and verify a named Lean theorem

The project contains seven named results. A separate consumer imports the
compiled module, instantiates each result at its expected type, and checks
its transitive axiom dependencies. It also fixes the arithmetic, round
equations, hash encoding and oracle model used by those types. [Lean source](../assets/lean-example/CryptoProofs.lean) · [Consumer and axiom audit](../assets/lean-example/Audit.lean)

| Declaration in `CryptoProofs` | Proof idea | Scope |
|---|---|---|
| `compressionError` | Translate FIPS 203 Eqs. (4.7–4.8) to exact integer arithmetic. Split on the unwrapped rounded code being 16. Use the shorter circular distance at the wrap and the ordinary distance elsewhere. | Every canonical coefficient at `q = 3329`, `d = 4` has reconstruction error at most 104. The audit includes a residue attaining the bound. |
| `elGamalCorrect` | Rewrite the two shared secrets using `pow_mul` and commutation of natural-number multiplication. Cancel in the group. | The algebraic decryption identity over valid group elements. A security reduction requires games and an adversary. |
| `feistelCorrect` | Destructure the two halves and cancel the repeated XOR. | A round trip for an arbitrary width and arbitrary round function. A constant function satisfies the same theorem. |
| `phaseKickback` | Describe the XOR oracle as a permutation of basis indices, acting on complex amplitudes. Extensionality reduces the proof to the target bit and oracle result. | The coherent oracle action on a minus-state target. The common normalization factor is absorbed into the input amplitude. |
| `deutschProbability` | Apply kickback, combine amplitudes with the final Hadamard and compute their squared norms. | For every ideal one-bit Boolean oracle the parity outcome has squared amplitude one, and the other outcome zero. The Born rule interprets these as measurement probabilities. |
| `parseFrame_frame`, `liftFramedCollision` | Parse a tag, one-octet length and two fields. Applying the parser to an alleged encoding equality recovers the records. | A collision between distinct records yields distinct inputs colliding under any supplied hash. The first field fits in 255 octets. Collision resistance of a concrete hash is a separate assumption. |

### Run the project

Start in this skill's directory. With Elan/Lake available, copy the template
to a fresh work directory. The toolchain and Lake manifest pin Lean 4.36.0,
mathlib and its transitive dependencies. The cache command acquires precompiled
mathlib dependencies for these imports. Those binaries are part of this replay's
trust assumptions. Use a source build when the review requires checking those dependencies.

```sh
work=$(mktemp -d)
cp -R assets/lean-example/. "$work/"
cd "$work"
lean --version
lake exe cache get Mathlib.Algebra.Group.Basic Mathlib.Basic.Complex.Basic Mathlib.Tactic.NormNum
lake build CryptoProofs
lake env lean Audit.lean
```

The build must succeed and the audit must report each of the seven named
declarations. The example accepts `propext`, `Classical.choice`, and `Quot.sound`.
Set the permitted dependencies to the ones justified for your own claim.
The audit checks the named theorems against carried mathlib artifacts. To replay
the example's source again, `lake clean crypto_proof_examples` followed by the last two
commands rebuilds the local library.

### Write the next proof

Write the consumer statement from the specification, including all quantifiers.
Keep it fixed while editing the implementation and proof. Pick the narrowest
input types that actually match the source. For a partial decoder use `Option`
or an explicit error type. For an error bound distinguish an integer difference
from distance between residue classes.

In an editor, inspect the current goal after each `intro`, `cases`, or `rw`.
At the command line, a temporary file with `import CryptoProofs` and
`#check @pow_mul` shows the exact lemma type using `lake env lean File.lean`.
If a rewrite fails, compare the goal's types, casts, and direction to this
signature. Isolate the equality in a `have` before rewriting the main goal.
For a finite decision procedure, inspect `#print axioms YourNamespace.yourTheorem`
after elaboration. On this toolchain `bv_decide` can add a per-computation axiom
for native certificate checking. Inspect its actual use before accepting a
native-computation dependency. [Lean proof validation](https://lean-lang.org/doc/reference/latest/ValidatingProofs/) · [Bit-vector automation](https://lean-lang.org/doc/reference/latest/Basic-Types/Bitvectors/)

### Exercise a failure

In the disposable copy, replace the body of `feistelCorrect` with `by sorry`.
Rebuild the library and run the unchanged audit. Lean can build the declaration
with a warning. The audit must fail and identify `sorryAx`. Restore the source
before the final replay. A second check is to tighten 104 to 103 in the
consumer bound. Substituting coefficient 104 gives a counterexample to the
tighter claim. Keep the audited module, consumer, pins and output together.

For a model-level check, change `deutschAmplitude` to return the parity
indicator directly and prove the resulting squared-norm equality. That
formula has the right output distribution but skips the oracle circuit.
The consumer's fixed amplitude formula must reject the replacement.

For an outside library, test the precise import and named lemma. For example,
at CryptoLib `64de71c` the root imports a placeholder. Its explicit
`Cryptolib.Fundamentals.Negligible` module provides closure under addition,
while `neg_exp_negl` has an admitted proof on that pin. Inspect the dependency
closure of each result you use. CryptoLib's pin uses a different Lean version
from this example. [Root import](https://github.com/zkcrypto/cryptolib/blob/64de71c9f7027333ab7aa2d09add60f53f73a8de/Cryptolib.lean) · [Negligibility source](https://github.com/zkcrypto/cryptolib/blob/64de71c9f7027333ab7aa2d09add60f53f73a8de/Cryptolib/Fundamentals/Negligible.lean)

The four-bit example uses the August 2024 FIPS 203 definitions of compression
and decompression, §4.2.1. A full KEM proof also needs the polynomial operations,
noise distribution, decoding and failure behavior of its selected parameter set.
[FIPS 203](https://doi.org/10.6028/NIST.FIPS.203)

### Author and reviewer assignments

| Model | Fresh statement for the author | Submission for the reviewer to challenge |
|---|---|---|
| ML-KEM coefficient | Compressing a decompressed four-bit code returns the code, including 0 and 15. | Replace circular distance by ordinary absolute distance. Check the largest residue. |
| ElGamal | State and prove correctness when encryption multiplies the shared secret on the left of the message. | A proof keeps the right-division decryption formula after that change. Test whether it follows in an arbitrary group. |
| Feistel | Prove inversion for two rounds with distinct, arbitrary round functions. | Undo the rounds in the forward order. Find a width and functions that expose the mistake. |
| Hash framing | Prove the ranges for two distinct tags are disjoint, even for empty fields. | Remove the first-field length and try to recover `([0], [])` and `([], [0])` with the same tag. |
| Phase kickback | Prove that preparing the target with equal amplitudes leaves the input amplitudes unchanged under the XOR oracle. | Give the target opposite amplitudes and replace the resulting relative sign by a single global sign. Check two inputs on a nonconstant oracle. |
| Deutsch measurement | Prove the two output probabilities sum to one for every one-bit oracle. | Replace the circuit by a parity lookup. Inspect the consumer's fixed Hadamard equation. |

The same project contains a separate decoding-probability development with
its own checker and exercises. [Exact Hamming failure probability](../../exact-probability-counting-and-tail-bound-certification/references/hamming-replay.md)
