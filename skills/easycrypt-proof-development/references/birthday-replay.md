# Bound collisions in an adaptive ideal hash

For every classical observer, every initial memory, integers `q ≥ 0` and
`N > 0`, the probability of a collision among the answered inputs is at most
**q(q−1)/(2N)**. The observer may choose its next query after seeing every
previous answer and may stop early. For `b`-bit digests, set `N = 2^b`.
[Game and theorem](../assets/AdaptiveBirthday.ec)

| Query to `IdealHash.get(x)` | Reply | Change to the query budget |
| --- | --- | --- |
| Previously answered integer `x` | The cached `Some y`, even after exhaustion | None |
| New `x` and fewer than `q` table entries | Sample `y` uniformly from `0,…,N−1`, store it and return `Some y` | Uses one entry |
| New `x` and a full table | `None` | None |

`Game(A).run(q,n)` clears the table before handing the oracle to `A`. The
module restriction `{-IdealHash}` protects the oracle state. The observer
can keep its own state and invoke `get`. The success event requires **two
distinct table keys with equal stored outputs**. Repeating one input or
receiving two refusals cannot produce that event. Probabilities count
terminating executions, so the bound needs no observer losslessness premise.
The theorem models classical queries to an ideal random function. A bound
for a concrete hash, a coherent quantum oracle, or a final pair containing
unqueried inputs needs a corresponding game.

## Replay

From the skill directory, the following command checks the pad and hash
theories, their independent consumers and the exercise models. It also runs
four semantic mutations in fresh temporary copies. The pinned Linux/amd64
image supplies EasyCrypt r2026.10, Why3 1.8.2 and Z3 4.13.4.
[Replay script](../scripts/check_games.sh)

```sh
image=ghcr.io/easycrypt/ec-test-box@sha256:088c43a76683cdc791a6ddbe4adca259a0caa2e3243d3c664c332d28586c956d
docker run --rm --network=none -v "$PWD:/skill:ro" -w /skill "$image" \
  opam exec -- sh scripts/check_games.sh
```

With those tools on `PATH`, run `sh scripts/check_games.sh`. To check just
the birthday submission, copy `AdaptiveBirthday.ec` and `CheckBirthday.ec`
into an empty directory and run `sh scripts/check_games.sh --birthday DIR`.
For the text packet, save both sources under those names and execute these
commands in that directory after checking the sources for admissions and
unjustified assumptions.

```sh
easycrypt compile -no-eco -p Z3@4.13.4 AdaptiveBirthday.ec &&
  easycrypt compile -no-eco -p Z3@4.13.4 -I . CheckBirthday.ec
```

The consumer prints `expected` with both distinct keys, both numerical
premises, and quantification over the observer and initial memory. For
`q = 2, N = 16`, it also checks the upper bound `1/16`. It proves separate
procedure judgments for a cached reply, a refused miss and the probability
`1/N` of returning and storing each allowed value on a fresh call.
[Independent consumer](../assets/CheckBirthday.ec)

## How the query count enters the proof

1. `point_mass` derives the `1/N` per-value bound from the uniform integer
   interval. `collision_insert` proves that making the first collision by
   inserting a fresh key requires the sampled output to equal some previously
   stored output. [Interval point masses](https://github.com/EasyCrypt/easycrypt/blob/859766e50e936fb9e420fb6fb1ad8824ffb8d83e/theories/distributions/DInterval.ec)
2. Fix the table just before an accepted miss. If it has `k` entries,
   `mu_mem_le_fsize` bounds the chance of matching one of them by `k/N`.
   The proof works for every such table and every fresh key the observer
   selects from its transcript. [Finite-map union bound](https://github.com/EasyCrypt/easycrypt/blob/859766e50e936fb9e420fb6fb1ad8824ffb8d83e/theories/distributions/Mu_mem.ec)
3. The `fel` failure-event tactic generates obligations for initialization,
   the first collision, counter growth on accepted misses and preservation on
   other calls. The invariant keeps the initialized parameters and
   `fsize table ≤ q`. Summing `k/N` for `k = 0,…,q−1` gives the bound,
   including zero for `q = 0` and `q = 1`. EasyCrypt's released birthday
   proof uses the same rule for a list of sampled outputs. The local theorem
   proves the map and budget obligations directly. [Upstream birthday proof](https://github.com/EasyCrypt/easycrypt/blob/859766e50e936fb9e420fb6fb1ad8824ffb8d83e/theories/crypto/Birthday.eca) · [Failure-event rule](https://github.com/EasyCrypt/easycrypt/blob/859766e50e936fb9e420fb6fb1ad8824ffb8d83e/src/phl/ecPhlFel.ml)

The project declares no security axiom. Replay checks each project source
directly and uses the release's imported theories and its Why3/Z3 integration.
For an additional source audit, copy each of `Birthday.eca`, `StdBigop.ec`,
`DInterval.ec` and `Mu_mem.ec` from commit `859766e50e936fb9e420fb6fb1ad8824ffb8d83e`
into its own empty directory. The first two compile with the project's Z3
command. Z3 alone stops in `duni_range_dvd` and `mu_mem_le_fsize` in the
other two. Both complete with the following prover selection in the same
image, substituting the source filename for `FILE`. The [pad walkthrough](game-replay.md)
describes the separate full-library replay boundary. [Upstream sum formula](https://github.com/EasyCrypt/easycrypt/blob/859766e50e936fb9e420fb6fb1ad8824ffb8d83e/theories/algebra/StdBigop.ec)

```sh
easycrypt compile -no-eco -p Z3@4.13.4 -p CVC5@1.2.1 -p Alt-Ergo@2.6.4 FILE
```

## Review a changed oracle

In a disposable copy, replace `r <$ dinter 0 (outputs - 1);` with
`r <$ dunit 0;`. For two distinct inputs, `q = 2` and `N = 16`, the
collision probability becomes one. Predict the failing obligation, then
run the two-file check with the original consumer. The failure occurs
inside `birthday_bound` when the proof tries to use the interval point
mass for the new sampler.

For a separate review, restore the sampler and change only
`return table.[x];` to `return None;`. The table still receives independent
samples and the bound still compiles. The fixed consumer rejects the reply
at `returns_cached`. The complete runner checks that each change fails
inside its designated proof. For an authoring exercise, prove an exact
collision probability for a particular adaptive query policy.
[Two-query exercise](game-authoring.md#an-exact-probability-for-two-adaptive-queries)
