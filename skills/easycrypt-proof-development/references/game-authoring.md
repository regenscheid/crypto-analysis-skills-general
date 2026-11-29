# Author two new EasyCrypt results

The fixed practice games extend the pad and hash examples. In a fresh
directory, place `PadHop.ec`, `AdaptiveBirthday.ec` and `PracticeGames.ec`
from the skill's assets. Create `MyGameProofs.ec` there. Start it with the
following imports. [Practice games](../assets/PracticeGames.ec)

```easycrypt
require import AllCore Distr DBool DInterval FMap.
require import PadHop AdaptiveBirthday PracticeGames.
```

## A pad with two adaptive messages

`RealTwo` calls the observer's `choose`, samples a fresh key and passes
the masked first message to `next`. The result of `next` is the second
message. A second fresh key masks that message before the call to
`finish`. `IdealTwo` gives the observer independent uniform bits at
both calls. The observer can keep private state between all three calls.

Declare `A <: TwoRound` in a section and write the following new equivalence.
Preserve the final observer state as well as its decision bit.

```easycrypt
equiv two_pad_hop : RealTwo(A).run ~ IdealTwo(A).run :
  ={glob A} ==> ={res, glob A}.
```

Work backward from `finish`. Couple the second key after fixing the second
message. Align the two calls to `next` before choosing the coupling for the
first key. The first message, the second message and the observer's private
state have different roles in these obligations. As a review challenge,
reuse the first key for the second encryption and construct an observer that
sends false twice and compares the ciphertexts.

## An exact probability for two adaptive queries

`Follow` first queries zero. After a first reply `Some y`, it queries
`1 + y`. With a budget of two these inputs are distinct for every sampled
`y`. Prove the following equality for every positive output cardinality.
The worked birthday theorem supplies an upper bound. The requested equality
also needs the probability that the second draw matches the first.

```easycrypt
lemma two_tight (outputs : int) &m : 0 < outputs =>
  Pr[Game(Follow).run(2, outputs) @ &m : collision IdealHash.table]
  = 1%r / outputs%r.
```

Prove a small map lemma for the two entries at `0` and `1 + y`.
Use the first draw's support to justify the second cache miss. With that
draw fixed, the final event tests equality to one particular output. The
interval is lossless for positive `outputs`. At `outputs = 1` the
probability is one. A repeat of input zero would instead give a table
with a single entry.

## Check an author's submission

Keep the practice games and the following consumer fixed. Save it as
`CheckMyGames.ec` before starting a cold authoring trial.

```easycrypt
require import AllCore AdaptiveBirthday PracticeGames MyGameProofs.

section PadConsumer.
  declare module B <: TwoRound.
  equiv expected_two_pad : RealTwo(B).run ~ IdealTwo(B).run :
    ={glob B} ==> ={res, glob B}.
  proof. exact (two_pad_hop B). qed.
end section PadConsumer.

lemma expected_two_queries n &m : 0 < n =>
  Pr[Game(Follow).run(2, n) @ &m : collision IdealHash.table] = 1%r / n%r.
proof. exact (two_tight n &m). qed.
```

Compile from source in the clean directory with the versions in the
[birthday replay](birthday-replay.md). Inspect `MyGameProofs.ec` for
admissions, added assumptions and changes to the fixed games. Keep the
two-round coupling and the two-query equality as separate authoring results.

```sh
set -e
for theory in PadHop AdaptiveBirthday PracticeGames MyGameProofs CheckMyGames; do
  easycrypt compile -no-eco -p Z3@4.13.4 -I . "$theory.ec"
done
```
