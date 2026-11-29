# Prove the SHA-256 final padding blocks

SAW verifies `sha256_final_blocks` for every byte-aligned message shorter than
2⁶⁴ bits. Given the final `n` bytes and the total byte count, the function
returns the required number of 64-byte blocks and writes every byte of those
blocks. The proof covers the final padding operation. SHA-256 compression,
digest computation, non-byte-aligned messages, and the caller's length tracking
are outside its scope. [FIPS 180-4 §5.1.1](https://nvlpubs.nist.gov/nistpubs/FIPS/NIST.FIPS.180-4.pdf#page=18) · [C implementation](../assets/sha256-padding/sha256_padding.c)

## Derive the expected bytes

Let `N = 64b + n`, where `0 ≤ n ≤ 63` and `0 ≤ b < 2⁵⁵`. Append `0x80`
after the message suffix. The smallest nonnegative number of zero **bytes**
after that marker is `(55 + 64 − n) mod 64`, since the trailer starts at
offset 56 modulo 64. Append `8N` as an unsigned 64-bit big-endian integer.
Cryptol expresses this as sequence concatenation. Its `split` puts the most
significant byte of the bit length first. The C loops instead write individual
bytes, placing the least significant byte at the end. [Cryptol specification](../assets/sha256-padding/SHA256Padding.cry)

| Tail bytes `n` | Zero bytes after `0x80` | Output bytes | Trailer offset |
|---:|---:|---:|---:|
| 0 | 55 | 64 | 56 |
| 55 | 0 | 64 | 56 |
| 56 | 63 | 128 | 120 |
| 63 | 56 | 128 | 120 |

The contract allocates an `n`-byte read-only input and an independent, initially
uninitialized output of exactly the required size. Both are byte-aligned. For
`n = 0` it supplies a zero-sized input allocation. The function must initialize
the full output and return its size divided by 64. The input bytes and 55-bit
count `b` are symbolic. Concatenating three zero bits, `b`, and the six-bit `n`
constructs every valid `N` exactly once, including messages whose bit length
sets the most significant trailer bit. [SAW contract](../assets/sha256-padding/verify.saw)

## Replay from C

The recorded x86-64 toolchain uses Ubuntu's clang-21 package
`1:21.1.8-6ubuntu1` and the Galois `saw-1.6-ubuntu-24.04-X64-with-solvers`
release. The SAW binary reports `1.6 (68eed5f release-1.6)`. It embeds
Cryptol 3.6.0 at `61dd17b0c45ddf8c5c1e952afd5e789c4dc4ec4b`. Its bundled
Z3 is 4.8.14 at `df8f9d7dcb8b9f9b3de1072017b7c2b7f63f0af8`.
[Ubuntu compiler package and dependencies](https://packages.ubuntu.com/resolute/clang-21) · [SAW release assets](https://github.com/GaloisInc/saw-script/releases/tag/v1.6)

From this skill's directory, use an Ubuntu 26.04 amd64 environment with that
compiler and Python 3. The following commands unpack SAW into a temporary
directory and verify the release archive's SHA-256 before running it.

```sh
tool_dir=$(mktemp -d)
archive=saw-1.6-ubuntu-24.04-X64-with-solvers
curl -fLsS "https://github.com/GaloisInc/saw-script/releases/download/v1.6/$archive.tar.gz" -o "$tool_dir/$archive.tar.gz"
(cd "$tool_dir" && printf '%s  %s\n' 0b25c8b32db8b4a7ec32d6700024af60bb2a0398ee350b630dd84ff377c938f7 "$archive.tar.gz" | sha256sum -c - && tar -xzf "$archive.tar.gz")
python3 scripts/replay_sha256_padding.py padding-run --clang clang-21 --saw "$tool_dir/$archive/bin/saw"
```

Give a new output directory. The helper compiles with target
`x86_64-unknown-linux-gnu`, `-std=c11 -O1 -ffreestanding -fno-unroll-loops
-emit-llvm -c`. In `padding-run/original`, `sha256_padding.bc` must hash to
`bcb19b7bafc507c878329a1151e48b7d709755d53fa554d437681cbe0e45cb91`.
`verification.json` records 64 verified LLVM contracts and one property for
the FIPS worked example `abc`. `saw.log` identifies each tail. `SHA256SUMS`
and `commands.txt` identify the proof inputs and build commands. `versions.txt`
at the top records the tools used. To verify a different C implementation with
the same signature and contract, pass `--source candidate.c` and a fresh output
directory. [Replay helper](../scripts/replay_sha256_padding.py)

The bitcode calls no external functions. The SAW script supplies an empty
override list and uses its `z3` tactic. Path satisfiability pruning is off, and
each simulation has a concrete tail length. The result trusts the Cryptol
encoding of the standard, SAW's LLVM semantics, SBV and Z3. Applying it to the
C source also trusts the pinned Clang translation. The report is a solver
verdict without an independently checked solver certificate. [SAW LLVM verification](https://saw.galois.com/intro/Pointers.html)

## Review the length encoding and the 55/56 boundary

1. In `padding-run/little-endian`, compare the source and bitcode hashes to
   `original`. The mutation places successive low bytes at increasing output
   addresses. SAW exits 2 on the empty-tail postcondition and prints a model
   for `full_blocks`. In the recorded run, `140187724152832` previous blocks
   gave the expected trailer `00feffff00000000` and the actual
   `00000000fffffe00`. The helper decodes the reported model independently.
2. In `padding-run/late-split`, the C condition `tail_bytes <= 56u` incorrectly
   permits a single block for a 56-byte tail. SAW verifies tails 0 through 55,
   then fails at 56 when the postcondition reads the required 128 bytes. The
   function initialized only the first 64. Look for `And type: [128 x i8]` in
   `saw.log`. The final FIPS trailer belongs at offsets 120 through 127. Both
   reviewer runs use exactly the original specification and proof script.

## Author a buffer preservation proof

Some callers reuse a 128-byte buffer. Prove that a one-block call preserves
all 64 bytes after its output, for **arbitrary** prior contents. Start a fresh
directory containing `sha256_padding.bc`, `SHA256Padding.cry` and `verify.saw`
from `padding-run/original`. Edit the output precondition and postcondition in
the copied SAW contract.

1. Allocate 128 writable bytes for every tail. Before `llvm_execute_func`,
   use `llvm_fresh_var` to create a `[128][8]` value named `before`, then
   initialize that allocation with `llvm_points_to`.
2. Specify the entire 128-byte post-state as
   `` finalBytes suffix total # drop`{PaddedBytes n} before ``. For short
   tails the suffix in this expression has 64 arbitrary bytes. For long tails
   it is empty. Initializing the larger output makes preservation observable.

Rerun the proof from the exercise directory with the release solvers on `PATH`.
All 64 methods must verify. Inspect the second half of your expected output for
`n = 55` and `n = 56` before accepting the exercise.

```sh
PATH="$tool_dir/$archive/bin:$PATH" saw --no-color --summary-format=json --summary=preservation.json verify.saw
```
