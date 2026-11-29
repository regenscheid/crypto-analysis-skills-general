module
import Hamming
import Lean.Util.CollectAxioms
import Mathlib.Tactic.NormNum

open Hamming

example (v : Word) : syndrome v =
    (List.range 7).foldl (fun s i => if v.getLsbD i then s ^^^ (i+1) else s) 0 := rfl
example (v : Word) : decode v =
    if syndrome v = 0 then v else v ^^^ ((1 : Word) <<< (syndrome v-1)) := rfl
example (e : Word) : weight e = (List.range 7).countP e.getLsbD := rfl
example : masks = (List.finRange 128).map (fun n : Fin 128 => BitVec.ofNat 7 n.val) := rfl
example (p : ℝ) (c : Word) :
    Hamming.failure c p = List.sum (List.map (fun k : Nat => p^k * (1-p)^(7-k))
      (List.map weight (List.filter (fun e => decide (decode (c ^^^ e) ≠ c)) masks))) := rfl
example (p : ℝ) (c : Word) (hc : syndrome c = 0) :
    failure c p = 1 - (1-p)^7 - 7*p*(1-p)^6 := exactFailure c hc p
example (p : ℝ) : ((masks.map weight).map (mass p)).sum = 1 := totalMass p
example : decode (0b0000011 : Word) ≠ 0 := by decide

-- Uniformly choose one of the seven coordinate errors. Each bit flips with
-- probability 1/7, and every valid word is recovered in every outcome.
private def oneFlipMasks : List Word := (List.finRange 7).map fun i => (1 : Word) <<< i.val
example : oneFlipMasks.length = 7 := by decide +kernel
example : ∀ i : Fin 7, (oneFlipMasks.filter fun e => e.getLsbD i.val).length = 1 := by decide +kernel
example : ∀ c : Word, syndrome c = 0 →
    (oneFlipMasks.filter fun e => decide (decode (c ^^^ e) ≠ c)).length = 0 := by decide +kernel
example : failure 0 ((1 : ℝ) / 7) = (217015 : ℝ) / 823543 := by
  rw [exactFailure 0 (by decide +kernel)]
  norm_num

run_cmd
  for n in [``correctIff, ``maskUniverse, ``codeSize, ``mass_nonnegative, ``totalMass, ``exactFailure] do
    let axioms ← Lean.collectAxioms n
    let other := axioms.filter fun a => ![``propext, ``Classical.choice, ``Quot.sound].contains a
    unless other.isEmpty do throwError "{n} uses unexpected axioms {other.toList}"
    Lean.logInfo m!"{n} checked with {axioms.toList}"
