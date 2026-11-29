require import AllCore Distr DBool PadHop AdaptiveBirthday.

(* Fixed games for the two authoring exercises. *)
module type TwoRound = {
  proc choose() : bool
  proc next(c : bool) : bool
  proc finish(c : bool) : bool
}.

module RealTwo (A : TwoRound) = {
  proc run() : bool = {
    var m1, m2, k1, k2, b;
    m1 <@ A.choose();
    k1 <$ {0,1};
    m2 <@ A.next(mask m1 k1);
    k2 <$ {0,1};
    b <@ A.finish(mask m2 k2);
    return b;
  }
}.

module IdealTwo (A : TwoRound) = {
  proc run() : bool = {
    var m1, m2, c1, c2, b;
    m1 <@ A.choose();
    c1 <$ {0,1};
    m2 <@ A.next(c1);
    c2 <$ {0,1};
    b <@ A.finish(c2);
    return b;
  }
}.

module Follow(H : HashOracle) = {
  proc run() : unit = {
    var first;
    first <@ H.get(0);
    H.get(1 + oget first);
  }
}.
