require import AllCore PadHop.

lemma intended_mask (m k : bool) : mask m k = (m <> k).
proof. by case: m; case: k. qed.

section Consumer.
  declare module ObserverUnderTest <: Observer.

  lemma expected &m :
    Pr[RealGame(ObserverUnderTest).run() @ &m : res] =
    Pr[IdealGame(ObserverUnderTest).run() @ &m : res].
  proof. exact (equal_probability ObserverUnderTest &m). qed.
end section Consumer.

print expected.
