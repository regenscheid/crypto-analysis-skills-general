# From a research claim to a checked theorem

Start with what a downstream result will consume. For a new proof, write that
statement and its input model before choosing tactics. For a supplied proof,
write the expected statement from the paper or specification independently,
then locate the exact declaration or certificate that would discharge it.
One scheme can need several different proofs.

| Claim | Good starting point | What a reviewer can check |
|---|---|---|
| Algebra, counting, or a probability inequality | Use Lean/mathlib for a reusable statement with explicit domains. For an induction, make the invariant strong enough for the recursive call. For a bound, decide whether it needs independence, only a union bound, or a conditioning event of positive probability. | Instantiate the theorem at a boundary. Inspect its full type and transitive axioms. A sample distribution can expose a false independence assumption. |
| Post-quantum arithmetic and correctness | For lattice coefficients, fix the quotient ring, representation, tie rule and distance modulo `q`. For a code-based decoder, fix the code, syndrome equation, error-weight promise and failure result. | The Lean example proves a tight four-bit ML-KEM coefficient bound, including wraparound at modulus 3329. A scheme-level failure bound also depends on the joint distribution and decoding rule. |
| Classical public-key cryptography | For decryption correctness, use group or field identities in Lean. For IND-CPA, define the adversary interface and the reduction to a specific assumption in EasyCrypt or an existing Lean game library. | Inspect valid key and message domains for the first claim. For the second, follow the adversary's state, oracle permissions, advantage convention, reduction resources and loss across each game. |
| Symmetric primitives and modes | Prove round inversion over all keys and word widths when the algebra permits it. Use relational games for secrecy/authenticity, stating the nonce and query policies. | The Feistel proof works for every round function, including a constant. The pad game uses freshly sampled randomness once. A permutation theorem and a game theorem have different conclusions. |
| Hashes, XOFs and domain separation | Use a finite miter (require two outputs to differ) for a bit/word identity. For message framing, state injectivity of the byte encoding or disjointness of tagged ranges. For collision probabilities, state the oracle model, digest width, query count and success event. | The SHA-256 choice identity lifts lane by lane because every operation is pointwise. The Lean framing theorem turns a collision on distinct records into one on distinct byte strings. A collision probability requires a model for the hash. |
| Quantum algorithms | Give registers and endianness, the linear action of each oracle/gate, initial ancillas and final measurement. Choose exact state equality, equality up to a single global phase, or a distance bound appropriate to the consumer. | The phase-kickback example follows arbitrary complex amplitudes. The Deutsch example computes the measured parity probability for every one-bit Boolean oracle. Check which phases become relative under control, and account for approximation, repetitions and resources separately. |
| Post-quantum security reductions | Specify classical or coherent access for **each** oracle. For a QROM transition, state the quantum reduction lemma, its hypotheses, measurements or reprogramming, and the dependence on query counts. | Match the imported theorem to the actual interface and bound. Record classically checked hops, quantum lemmas and assumed hardness individually. A quantum-hard assumption alone settles none of the oracle-access obligations. |

## Authoring and review

1. Build the smallest nontrivial instance of the model. Pair a valid boundary
   with a case that would expose a mistaken hypothesis. For modular rounding,
   try the largest residue. For game equivalence, deliberately bias the coin.
2. Write interfaces for the local facts and the final theorem. Typical
   obligations are representation preservation, algebraic correctness, a game
   transition, and a bound. For negative search claims prove that **every source
   counterexample yields a satisfying assignment**. For a positive result,
   decode the assignment and evaluate the original predicate.
3. Develop proofs against the real tool's goals. Record a mismatch or unresolved
   premise at the lemma where it arises. For review, preserve the proposed
   source and replay it alongside the independent consumer statement. Check
   whether false premises, empty types or discarded failures make it vacuous.
4. Record the theorem name and type or the input/certificate digest, tool and
   library revisions, replay command, accepted assumptions and remaining
   correspondence. A Lean fact used in an EasyCrypt game needs a matching
   proof in the consuming system, a checked bridge, or an explicit assumption.
   Finite tests and external checker verdicts can also be reported at their own scope.

## Composing a scheme-level result

For KEM correctness, write the experiment that runs key generation,
encapsulation and decapsulation. Define `Fail` as disagreement on the shared
secret and `Good` as the numerical condition under which all promised decoding
steps succeed. First prove `Good → ¬Fail` for the **same coins and keys** as the
experiment. This gives `Pr[Fail] ≤ Pr[¬Good]`. If the bad event implies that at
least one coefficient crosses its threshold, a union bound applies even when
coefficients are dependent. Multiplying marginal probabilities requires an
additional hypothesis. For a code-based KEM, a decoder-correctness theorem
under a specified error-weight promise can supply the deterministic step. A proof
of IND-CCA security also needs the chosen-ciphertext game and reduction. The
Formosa ML-KEM artifact illustrates this decomposition in the classical random
oracle model. For a signature example, the companion Dilithium artifact maps
Theorem 4 of its paper to `Dilithium.ec`. Check each artifact's scheme revision,
oracle model, and toolchain before reusing a theorem. [ML-KEM paper](https://eprint.iacr.org/2024/843) · [ML-KEM artifacts](https://artifacts.formosa-crypto.org/) · [Dilithium proof and theorem map](https://github.com/formosa-crypto/dilithium#contents)

For a hash bound, consider a classical adversary making at most `q` distinct
queries to an ideal random function with `n` output bits. Condition on the
transcript before the next fresh query. After `i` earlier queries the chance
of matching a previous output is at most `i / 2^n`. Sum this bound to obtain
`q(q−1) / 2^(n+1)` for a collision **among queried outputs**. A game that
accepts previously unqueried messages in the adversary's final pair must
include those evaluations. If the adversary may make coherent queries, select
a theorem that covers that interface and its query bound. [Bellare and Rogaway, Appendix A](https://web.cs.ucdavis.edu/~rogaway/classes/227/spring05/book/main.pdf)

## Worked paths

| Worked claim | Proof author and reviewer exercise |
|---|---|
| Modular rounding, group identities, Feistel, hash framing, Deutsch's algorithm | [Lean development and theorem audit](../../lean-cryptographic-formalization/references/lean-replay.md) |
| SHA-256 `Ch` source equivalence | [SAT witness and LRAT replay](../../sat-lrat-certification/references/choice-replay.md) · [Use that exact certificate in Lean](../../lean-certificate-import-and-reflection/references/choice-certificate.md) |
| Binary Hamming decoder failure and minimum distance | [Exact probability in Lean](../../exact-probability-counting-and-tail-bound-certification/references/hamming-replay.md) · [Optimality in VeriPB](../../pseudo-boolean-veripb-certification/references/hamming-distance.md) |
| One-call and adaptive probabilistic games | [Pad coupling](../../easycrypt-proof-development/references/game-replay.md) · [Adaptive random-oracle collision bound](../../easycrypt-proof-development/references/birthday-replay.md) |
| C implementation of SHA-256 final-block padding | [SAW contracts for all tail lengths](../../saw-cryptol-program-refinement/references/sha256-padding.md) |
| Quantum oracle changed at one hidden point | [Isabelle one-way-to-hiding application](../../qrom-and-post-quantum-proof-modeling/references/programmed-point.md) |

Use the local command to replay any of these with the relevant pinned tools,
including the reviewer mutations. [Local replay guide](../../proof-artifact-replay-and-publication/references/local-replay.md)

For ElGamal, EasyCrypt supplies a CPA-to-DDH example. VCVio supplies a Lean
development with a multi-query bound. Choose the one whose game and advantage
convention fit the intended theorem and its downstream users. [EasyCrypt example](https://github.com/EasyCrypt/easycrypt/blob/859766e50e936fb9e420fb6fb1ad8824ffb8d83e/examples/elgamal.ec#L69-L134) · [VCVio theorem](https://github.com/Verified-zkEVM/VCVio/blob/779c38122cf85b638983eb1c5b6770a5d42c512a/Examples/ElGamal/Basic.lean#L294-L310)
