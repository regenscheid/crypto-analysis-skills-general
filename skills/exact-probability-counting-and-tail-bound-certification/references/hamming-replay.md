# Exact decoding failure for the binary [7,4,3] Hamming code

The seven columns of the parity-check matrix are the three-bit representations
of 1 through 7. A valid word has zero syndrome. The decoder interprets a nonzero
syndrome as the one-based position to flip. Lean checks the actual decoder for
every valid word and every seven-bit error mask. It recovers the original word
exactly for masks of weight zero or one. [Lean source](../../lean-cryptographic-formalization/assets/lean-example/Hamming.lean) · [Independent consumer](../../lean-cryptographic-formalization/assets/lean-example/CheckHamming.lean) · [Hamming's paper](https://zoo.cs.yale.edu/classes/cs323/doc/Hamming.pdf)

With independent bit flips of common probability `p`, a particular weight-`k`
mask has mass `p^k (1−p)^(7−k)`. The development sums that mass over actual
decoder failures. It checks that the enumeration contains all 128 masks exactly
once, the code has 16 words, masses are nonnegative on `0 ≤ p ≤ 1`, and total
mass is one. Grouping the failed masks by weight gives counts 21, 35, 35, 21,
7 and 1 at weights 2 through 7. Ring arithmetic proves the failure probability
`1 − (1−p)^7 − 7p(1−p)^6`. The polynomial equality even holds outside the
probability interval. A deployed KEM needs its own decoder and noise law.

The consumer also checks a channel that flips exactly one uniformly chosen
bit. Every coordinate has flip probability `1/7`, and all valid words decode
correctly. Independent flips with that same marginal give failure probability
`217015/823543`. The difference exposes the independence hypothesis directly.

### Replay

From the repository root run `python3 tools/replay_proofs.py --only lean`.
For individual commands, copy the linked Lean project into a fresh directory
as in its walkthrough. Within that project run the following. [Pinned Lean project](../../lean-cryptographic-formalization/references/lean-replay.md)

```sh
lake exe cache get Mathlib.Algebra.BigOperators.Group.List.Basic Mathlib.Basic.Real.Basic Mathlib.Tactic.Ring Mathlib.Tactic.NormNum
lake build Hamming && lake env lean CheckHamming.lean
```

Inspect the fixed bit ordering, correction formula and explicit sum in
`CheckHamming.lean`, followed by the axiom output for `correctIff`,
`totalMass` and `exactFailure`. A weight-three word and an independent
minimum-distance certificate are available for the same code. [VeriPB example](../../pseudo-boolean-veripb-certification/references/hamming-distance.md)

### Exercises

**Author.** Give a different noise law that flips all seven bits together with
probability one half and otherwise flips none. Formalize the two-point sample
space, prove that every coordinate still has marginal one half, and compute
the decoder failure probability. Compare with independent fair flips.

**Reviewer.** A submission changes the correction shift from `s−1` to `s`.
Keep the probability target and the consumer fixed. Find a one-bit error
that fails to decode, then identify the earliest failed theorem in the
checker log. A ring proof of the polynomial alone would miss this error.
