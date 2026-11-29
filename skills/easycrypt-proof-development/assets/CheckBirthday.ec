require import AllCore FMap DInterval AdaptiveBirthday.

(* A repeated call, including after the budget is full. *)
lemma returns_cached (t : (int, int) fmap) key :
  phoare[IdealHash.get :
    arg = key /\ IdealHash.table = t /\ key \in t ==>
    res = t.[key] /\ IdealHash.table = t] = 1%r.
proof. by proc; rcondf 1; auto => /#. qed.

lemma refuses_fresh_when_full (t : (int, int) fmap) key :
  phoare[IdealHash.get :
    arg = key /\ IdealHash.table = t /\ key \notin t /\
    fsize t = IdealHash.budget ==>
    res = None /\ IdealHash.table = t] = 1%r.
proof. by proc; rcondf 1; auto; smt(get_none). qed.

(* This checks the output law and that the sampled answer is stored. *)
lemma answers_fresh_uniformly (t : (int, int) fmap) key n y : 0 <= y < n =>
  phoare[IdealHash.get :
    arg = key /\ IdealHash.table = t /\ key \notin t /\
    fsize t < IdealHash.budget /\ IdealHash.outputs = n ==>
    res = Some y /\ IdealHash.table = t.[key <- y]] = (1%r / n%r).
proof.
  move=> yrange; proc; rcondt 1; first by auto.
  wp; rnd (pred1 y); skip => />.
  move=> &hr _ _; split.
  + by rewrite dinter1E /=; smt().
  by move=> _ v _; rewrite get_set_sameE /pred1; smt().
qed.

section Consumer.
  declare module A <: Observer {-IdealHash}.

  lemma expected q n &m : 0 <= q => 0 < n =>
    Pr[Game(A).run(q, n) @ &m :
      exists i j, i \in IdealHash.table /\ j \in IdealHash.table /\ i <> j /\
        oget IdealHash.table.[i] = oget IdealHash.table.[j]]
    <= (q * (q-1))%r / 2%r * (1%r / n%r).
  proof. exact (birthday_bound A q n &m). qed.

  lemma two_of_sixteen &m :
    Pr[Game(A).run(2, 16) @ &m : collision IdealHash.table] <= 1%r / 16%r.
  proof. by have := expected 2 16 &m; smt(). qed.
end section Consumer.

print expected.
