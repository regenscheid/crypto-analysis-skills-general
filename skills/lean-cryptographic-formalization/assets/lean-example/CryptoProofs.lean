module
public import Mathlib.Algebra.Group.Basic
public import Mathlib.Basic.Complex.Basic
import Mathlib.Tactic.NormNum

@[expose] public section

namespace CryptoProofs

abbrev Byte := Fin 256

/-- One tag octet, one length octet, then two variable-length fields. -/
def frame (tag : Byte) (a b : List Byte) (fits : a.length < 256) : List Byte :=
  tag :: ⟨a.length, fits⟩ :: (a ++ b)

def parseFrame : List Byte → Option (Byte × List Byte × List Byte)
  | tag :: n :: body =>
    if n.val ≤ body.length then some (tag, body.take n.val, body.drop n.val) else none
  | _ => none

theorem parseFrame_frame (tag : Byte) (a b : List Byte) (fits : a.length < 256) :
    parseFrame (frame tag a b fits) = some (tag, a, b) := by
  simp [frame, parseFrame]

/-- A collision on distinct framed records supplies distinct inputs to the hash. -/
theorem liftFramedCollision {digest : Type*} (hash : List Byte → digest)
    {t u : Byte} {a b c d : List Byte} (ha : a.length < 256) (hc : c.length < 256)
    (distinct : (t, a, b) ≠ (u, c, d)) (hit : hash (frame t a b ha) = hash (frame u c d hc)) :
    frame t a b ha ≠ frame u c d hc ∧ hash (frame t a b ha) = hash (frame u c d hc) := by
  refine ⟨?_, hit⟩
  intro h
  apply distinct
  simpa only [parseFrame_frame, Option.some.injEq] using congrArg parseFrame h

/-! FIPS 203 §4.2.1 with q = 3329 and d = 4. Inputs are canonical residues.
The integer offsets implement nearest rounding with half-integers rounded up. -/
def compress4 (x : Fin 3329) : Fin 16 :=
  ⟨((16 * x.val + 1664) / 3329) % 16, Nat.mod_lt _ (by decide)⟩

def decompress4 (y : Fin 16) : Fin 3329 :=
  ⟨(3329 * y.val + 8) / 16, by have hy := y.isLt; omega⟩

def circularError (x y : Fin 3329) : ℕ :=
  let d := (x.val - y.val) + (y.val - x.val)
  min d (3329 - d)

theorem compressionError (x : Fin 3329) :
    circularError x (decompress4 (compress4 x)) ≤ 104 := by
  let code := (16 * x.val + 1664) / 3329
  have hx := x.isLt
  have hmax : code ≤ 16 := by dsimp [code]; omega
  by_cases wrap : code = 16
  · have hc : (compress4 x).val = 0 := by change code % 16 = 0; simp [wrap]
    simp only [circularError, decompress4, hc]
    apply le_trans (min_le_right _ _)
    dsimp [code] at wrap
    omega
  · have hc : (compress4 x).val = code := Nat.mod_eq_of_lt (by omega : code < 16)
    simp only [circularError, decompress4, hc]
    apply le_trans (min_le_left _ _)
    dsimp [code]
    omega

/-- ElGamal with public key g^sk and ciphertext (g^r, m * (g^sk)^r). -/
theorem elGamalCorrect {G : Type*} [Group G] (g m : G) (sk r : ℕ) :
    (m * (g ^ sk) ^ r) / ((g ^ r) ^ sk) = m := by
  have shared : (g ^ sk) ^ r = (g ^ r) ^ sk := by
    rw [← pow_mul, ← pow_mul, Nat.mul_comm sk r]
  rw [shared]
  simp

def feistel {w : ℕ} (f : BitVec w → BitVec w) (p : BitVec w × BitVec w) :=
  (p.2, p.1 ^^^ f p.2)

def undoFeistel {w : ℕ} (f : BitVec w → BitVec w) (p : BitVec w × BitVec w) :=
  (p.2 ^^^ f p.1, p.1)

theorem feistelCorrect {w : ℕ} (f : BitVec w → BitVec w) (p : BitVec w × BitVec w) :
    undoFeistel f (feistel f p) = p := by
  rcases p with ⟨l, r⟩
  simp [feistel, undoFeistel, BitVec.xor_assoc]

/-! Amplitudes are indexed by (input, target bit). Pullback along the XOR
permutation describes its linear action, since the permutation is self-inverse. -/
def xorOracle {ι : Type*} (f : ι → Bool) (v : ι → Bool → ℂ) (x : ι) (y : Bool) : ℂ :=
  v x (y ^^ f x)

/-- The target amplitudes are (a, -a). Include the common normalization in a. -/
def minusTarget {ι : Type*} (a : ι → ℂ) (x : ι) (y : Bool) : ℂ :=
  if y then -(a x) else a x

def phase {ι : Type*} (f : ι → Bool) (a : ι → ℂ) (x : ι) : ℂ :=
  if f x then -(a x) else a x

theorem phaseKickback {ι : Type*} (f : ι → Bool) (a : ι → ℂ) :
    xorOracle f (minusTarget a) = minusTarget (phase f a) := by
  funext x y
  cases h : f x <;> cases y <;> simp [xorOracle, minusTarget, phase, h]

/-- Deutsch's one-bit algorithm. Factor out the separable minus-state target.
The uniform input and final Hadamard each contribute 1/√2 to the amplitude. -/
noncomputable def deutschAmplitude (f : Bool → Bool) (outcome : Bool) : ℂ :=
  let v := xorOracle f (minusTarget (fun _ : Bool => (1 : ℂ)))
  (v false false + (if outcome then -v true false else v true false)) / 2

theorem deutschProbability (f : Bool → Bool) (outcome : Bool) :
    Complex.normSq (deutschAmplitude f outcome) =
      if outcome = (f false ^^ f true) then 1 else 0 := by
  unfold deutschAmplitude
  rw [phaseKickback]
  cases h₀ : f false <;> cases h₁ : f true <;> cases outcome <;>
    norm_num [minusTarget, phase, h₀, h₁]

end CryptoProofs
