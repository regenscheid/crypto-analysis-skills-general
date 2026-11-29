require import AllCore Distr DBool.

op mask (m k : bool) = if m then !k else k.

lemma maskK m k : mask m (mask m k) = k.
proof. by case: m; case: k. qed.

module type Observer = {
  proc choose() : bool
  proc observe(c : bool) : bool
}.

module RealGame (A : Observer) = {
  proc run() : bool = {
    var m, k, b;
    m <@ A.choose();
    k <$ {0,1};
    b <@ A.observe(mask m k);
    return b;
  }
}.

module IdealGame (A : Observer) = {
  proc run() : bool = {
    var m, c, b;
    m <@ A.choose();
    c <$ {0,1};
    b <@ A.observe(c);
    return b;
  }
}.

section Proof.
  declare module A <: Observer.

  equiv pad_hop : RealGame(A).run ~ IdealGame(A).run :
    ={glob A} ==> ={res, glob A}.
  proof.
    proc.
    call (_ : true).
    rnd (fun k => mask m{1} k).
    call (_ : true).
    auto => />; smt(maskK dbool1E).
  qed.

  lemma equal_probability &mem :
    Pr[RealGame(A).run() @ &mem : res] =
    Pr[IdealGame(A).run() @ &mem : res].
  proof. by byequiv pad_hop. qed.
end section Proof.
