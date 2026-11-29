module
public import Mathlib.Algebra.BigOperators.Group.List.Basic
public import Mathlib.Basic.Real.Basic
import Mathlib.Tactic.Ring

@[expose] public section

namespace Hamming

abbrev Word := BitVec 7

/-- Column i (zero-based) of the parity-check matrix is the binary number i+1. -/
def syndrome (v : Word) : Nat :=
  (List.range 7).foldl (fun s i => if v.getLsbD i then s ^^^ (i+1) else s) 0

def decode (v : Word) : Word :=
  let s := syndrome v
  if s = 0 then v else v ^^^ ((1 : Word) <<< (s-1))

def weight (e : Word) : Nat := (List.range 7).countP e.getLsbD

-- Exhaust the 128 error masks for each codeword with zero syndrome.
set_option maxHeartbeats 5000000 in
theorem correctIff : ∀ c : Word, syndrome c = 0 → ∀ e : Word,
    decode (c ^^^ e) = c ↔ weight e ≤ 1 := by decide +kernel

def masks : List Word := (List.finRange 128).map fun n => BitVec.ofNat 7 n.val

/-- Product Bernoulli mass of a particular error mask of this weight. -/
noncomputable def mass (p : ℝ) (k : Nat) := p^k * (1-p)^(7-k)

theorem mass_nonnegative (p : ℝ) (hp : 0 ≤ p) (hp' : p ≤ 1) (k : Nat) :
    0 ≤ mass p k := mul_nonneg (pow_nonneg hp _) (pow_nonneg (sub_nonneg.mpr hp') _)

theorem maskUniverse : masks.Nodup ∧ ∀ e : Word, e ∈ masks := by decide +kernel

theorem codeSize : (masks.filter fun c => syndrome c == 0).length = 16 := by decide +kernel

noncomputable def failure (c : Word) (p : ℝ) : ℝ :=
  (((masks.filter (fun e => decide (decode (c ^^^ e) ≠ c))).map weight).map (mass p)).sum

private def badWeights := (masks.filter (fun e => decide (1 < weight e))).map weight
private def byWeight :=
  List.replicate 21 2 ++ List.replicate 35 3 ++ List.replicate 35 4 ++
  List.replicate 21 5 ++ List.replicate 7 6 ++ [7]

private theorem grouped : badWeights.Perm byWeight := by
  decide +kernel

theorem totalMass (p : ℝ) : ((masks.map weight).map (mass p)).sum = 1 := by
  have groups : (masks.map weight).Perm ([0] ++ List.replicate 7 1 ++ byWeight) := by
    decide +kernel
  rw [(groups.map (mass p)).sum_eq]
  simp [byWeight, mass]
  ring

/-- For 0 ≤ p ≤ 1 the seven bits flip independently with probability p.
The polynomial identity itself holds for every real p. -/
theorem exactFailure (c : Word) (hc : syndrome c = 0) (p : ℝ) :
    failure c p = 1 - (1-p)^7 - 7*p*(1-p)^6 := by
  have filterEq : masks.filter (fun e => decide (decode (c ^^^ e) ≠ c)) =
      masks.filter (fun e => decide (1 < weight e)) := by
    apply List.filter_congr
    intro e _
    simp only [ne_eq, correctIff c hc e, Nat.not_le]
  unfold failure
  rw [filterEq]
  change (badWeights.map (mass p)).sum = _
  rw [(grouped.map (mass p)).sum_eq]
  simp [byWeight, mass]
  ring

end Hamming
