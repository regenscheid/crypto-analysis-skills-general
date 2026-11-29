require import AllCore Distr DInterval FMap Mu_mem StdOrder StdBigop FelTactic.
import RealOrder.

module type HashOracle = {
  proc get(x : int) : int option
}.

module IdealHash = {
  var table : (int, int) fmap
  var budget, outputs : int

  proc init(q n : int) : unit = {
    table <- empty;
    budget <- q;
    outputs <- n;
  }

  proc get(x : int) : int option = {
    var r;
    (* A missing entry after the budget is exhausted yields None. *)
    if (x \notin table /\ fsize table < budget) {
      r <$ dinter 0 (outputs - 1);
      table.[x] <- r;
    }
    return table.[x];
  }
}.

module type Observer(H : HashOracle) = {
  proc run() : unit {H.get}
}.

module Game(A : Observer) = {
  proc run(q n : int) : unit = {
    IdealHash.init(q, n);
    A(IdealHash).run();
  }
}.

pred collision (t : (int, int) fmap) = exists i j,
  i \in t /\ j \in t /\ i <> j /\ oget t.[i] = oget t.[j].

lemma collision_insert (t : (int, int) fmap) x r :
  x \notin t => !collision t => collision t.[x <- r] =>
  exists i, i \in t /\ r = oget t.[i].
proof.
  move=> fresh clean [i j].
  rewrite !mem_set !get_setE.
  case: (i = x); case: (j = x) => />.
  + by move=> *; exists j.
  + by move=> *; exists i.
  by move=> *; move: clean; rewrite /collision; smt().
qed.

lemma point_mass n y : 0 < n =>
  mu1 (dinter 0 (n-1)) y <= 1%r / n%r.
proof.
  move=> npos; rewrite dinter1E /=.
  case: (0 <= y <= n-1) => /=; smt().
qed.

section Proof.
  declare module A <: Observer {-IdealHash}.

  lemma birthday_bound (q n : int) &m : 0 <= q => 0 < n =>
    Pr[Game(A).run(q, n) @ &m : collision IdealHash.table]
    <= (q * (q-1))%r / 2%r * (1%r / n%r).
  proof.
    move=> qpos npos.
    (* The failure-event rule sums the risk k/n over accepted misses. *)
    fel 1 (fsize IdealHash.table) (fun k => k%r * (1%r / n%r))
      q (collision IdealHash.table)
      [IdealHash.get : (x \notin IdealHash.table /\
                        fsize IdealHash.table < IdealHash.budget)]
      (IdealHash.budget = q /\ IdealHash.outputs = n /\
       fsize IdealHash.table <= q).
    + by rewrite -Bigreal.BRA.mulr_suml Bigreal.sumidE.
    + by auto.
    + inline*; auto; smt(fsize_empty mem_empty).
    (* A first collision needs the new output to match an old table entry. *)
    + proc; rcondt 1; first by auto.
      wp; rnd (fun r => exists i, i \in IdealHash.table /\ r = oget IdealHash.table.[i]).
      + skip => /> &hr *; split.
        + apply mu_mem_le_fsize => i _.
          by apply (point_mass n).
        move=> _ v _ i j hi hj distinct equal_values.
        apply (collision_insert _ x{hr} v) => //.
        by exists i j.
      by move=> &hr />; smt(ge0_fsize).
    (* Accepted misses grow the cache. Hits and refused misses preserve it. *)
    + move=> c; proc; rcondt 1; first by auto.
      by auto; smt(fsize_set).
    by move=> b c; proc; rcondf 1; auto.
  qed.
end section Proof.
