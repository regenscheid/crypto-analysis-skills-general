module
import CryptoProofs
import Lean.Util.CollectAxioms

open CryptoProofs

-- Keep these consumer-side statements fixed while developing the proof bodies.
example (x : Fin 3329) : (compress4 x).val = ((16 * x.val + 1664) / 3329) % 16 := rfl
example (y : Fin 16) : (decompress4 y).val = (3329 * y.val + 8) / 16 := rfl
example (x : Fin 3329) :
    let y := (decompress4 (compress4 x)).val
    let d := (x.val - y) + (y - x.val)
    min d (3329 - d) ≤ 104 :=
  compressionError x

example : circularError 104 (decompress4 (compress4 104)) = 104 := by decide
example : compress4 3328 = 0 ∧ circularError 3328 0 = 1 := by decide

example {G : Type*} [Group G] (g m : G) (sk r : ℕ) :
    (m * (g ^ sk) ^ r) / ((g ^ r) ^ sk) = m := elGamalCorrect g m sk r

example {w : ℕ} (f : BitVec w → BitVec w) (l r : BitVec w) :
    feistel f (l, r) = (r, l ^^^ f r) := rfl
example {w : ℕ} (f : BitVec w → BitVec w) (l r : BitVec w) :
    undoFeistel f (l, r) = (r ^^^ f l, l) := rfl
example {w : ℕ} (f : BitVec w → BitVec w) (l r : BitVec w) :
    undoFeistel f (feistel f (l, r)) = (l, r) := feistelCorrect f (l, r)

-- Fix the ideal XOR gate and the relative phase before checking a measurement.
example {ι : Type*} (f : ι → Bool) (v : ι → Bool → ℂ) (x : ι) (y : Bool) :
    xorOracle f v x y = v x (y ^^ f x) := rfl
example {ι : Type*} (a : ι → ℂ) (x : ι) (y : Bool) :
    minusTarget a x y = (if y then -a x else a x) := rfl
example {ι : Type*} (f : ι → Bool) (a : ι → ℂ) (x : ι) :
    phase f a x = (if f x then -a x else a x) := rfl
example {ι : Type*} (f : ι → Bool) (a : ι → ℂ) :
    xorOracle f (minusTarget a) = minusTarget (phase f a) := phaseKickback f a

example (f : Bool → Bool) (b : Bool) :
    deutschAmplitude f b =
      let v := xorOracle f (minusTarget (fun _ : Bool => (1 : ℂ)))
      (v false false + (if b then -v true false else v true false)) / 2 := rfl
example (f : Bool → Bool) (b : Bool) :
    Complex.normSq (deutschAmplitude f b) = if b = (f false ^^ f true) then 1 else 0 :=
  deutschProbability f b

example (tag : Byte) (a b : List Byte) (h : a.length < 256) :
    frame tag a b h = tag :: ⟨a.length, h⟩ :: (a ++ b) := rfl
example : parseFrame ([7, 2, 99] : List Byte) = none := by decide
example (tag : Byte) (a b : List Byte) (h : a.length < 256) :
    parseFrame (frame tag a b h) = some (tag, a, b) := parseFrame_frame tag a b h

example {D : Type*} (hash : List Byte → D) {t u : Byte} {a b c d : List Byte}
    (ha : a.length < 256) (hc : c.length < 256) (hne : (t, a, b) ≠ (u, c, d))
    (heq : hash (frame t a b ha) = hash (frame u c d hc)) :
    frame t a b ha ≠ frame u c d hc ∧ hash (frame t a b ha) = hash (frame u c d hc) :=
  liftFramedCollision hash ha hc hne heq

-- The two input components of this unnormalised superposition acquire opposite signs.
example : xorOracle id (minusTarget (fun _ : Bool => (1 : ℂ))) false false = 1 ∧
          xorOracle id (minusTarget (fun _ : Bool => (1 : ℂ))) true false = -1 := by
  simp [xorOracle, minusTarget]

run_cmd
  let allowed := [``propext, ``Classical.choice, ``Quot.sound]
  for name in [``compressionError, ``elGamalCorrect, ``feistelCorrect, ``phaseKickback,
               ``deutschProbability, ``parseFrame_frame, ``liftFramedCollision] do
    let axioms ← Lean.collectAxioms name
    let extra := axioms.filter fun ax => !allowed.contains ax
    unless extra.isEmpty do
      throwError "{name} uses unexpected axioms {extra.toList}"
    Lean.logInfo m!"{name} checked with axioms {axioms.toList}"
