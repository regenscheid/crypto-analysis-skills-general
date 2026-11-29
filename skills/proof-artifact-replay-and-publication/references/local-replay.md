# Run the proof examples locally

From the checkout, the following command creates a fresh evidence directory,
runs the selected real tools, and returns a nonzero exit status if any selected
proof, consumer or expected rejection fails. It prints the directory path.
Installed skill packs can invoke the same runner from this skill's directory
as `python3 scripts/replay_proofs.py`. Keep the companion skills for the
selected cases beside it. [Packaged runner](../scripts/replay_proofs.py)

```sh
python3 tools/replay_proofs.py --only sat-lean
python3 tools/replay_proofs.py --only lean sat veripb --output proof-evidence
```

| Case | Pinned environment and what to read |
|---|---|
| `lean` | Elan/Lake and the project pin Lean 4.36.0. Lake fetches the locked mathlib packages and their precompiled cache. The two consumers check theorem types, model equations and transitive axioms. [Algebra, framing and circuits](../../lean-cryptographic-formalization/references/lean-replay.md) · [Exact decoding probability](../../exact-probability-counting-and-tail-bound-certification/references/hamming-replay.md) |
| `sat` | CaDiCaL 2.1.3 and lrat-trim 0.2.1-rc3. Read the fresh and bundled refutations and the decoded counterexample. [SAT replay](../../sat-lrat-certification/references/choice-replay.md) |
| sat-lean | Lean 4.36.0 and the separate, pinned LRAT-Catcher Lake project. The packaged certificate can be replayed offline once dependencies are present. [Encoding and theorem](../../lean-certificate-import-and-reflection/references/choice-certificate.md) |
| `veripb` | VeriPB 3.0.2. Read the certified matching upper and lower bounds and the failed changed objective. [Minimum distance](../../pseudo-boolean-veripb-certification/references/hamming-distance.md) |
| `easycrypt` | EasyCrypt r2026.10, Why3 1.8.2, Z3 4.13.4. With EasyCrypt on PATH, the command runs natively. Otherwise it uses the locally cached pinned Docker image. `--ec-docker` forces the image. [Pad game](../../easycrypt-proof-development/references/game-replay.md) · [Adaptive birthday bound](../../easycrypt-proof-development/references/birthday-replay.md) |
| `saw` | SAW 1.6 with its solver bundle and Ubuntu Clang 21.1.8. Check the generated bitcode fingerprint, the 64 tail-length contracts and the two rejected C variants. [Padding contracts and compiler](../../saw-cryptol-program-refinement/references/sha256-padding.md) |
| `qrom` | Isabelle2025 and the 2025-07-07 Archive of Formal Proofs. Pass `--afp /path/to/afp/thys`. A private `--isabelle-cache /path/to/heaps` can reuse the expensive dependency build. [Quantum oracle reduction](../../qrom-and-post-quantum-proof-modeling/references/programmed-point.md) |

To run the complete suite with the tools above on PATH, omit `--only`.
Obtain the EasyCrypt image once with Docker if needed. [Pinned EasyCrypt environment](../../easycrypt-proof-development/references/game-replay.md)

```sh
docker pull ghcr.io/easycrypt/ec-test-box@sha256:088c43a76683cdc791a6ddbe4adca259a0caa2e3243d3c664c332d28586c956d
python3 tools/replay_proofs.py --afp /path/to/afp/thys --output proof-evidence-all
```

The runner also accepts explicit executable paths. Use `--help` for their
names. To reuse Lake dependencies, pass a `--lake-packages` directory containing
the package names in the selected manifests. Its git revisions and tracked
sources are checked before use. The prebuilt dependencies and tools are part
of the trust assumptions for those runs. Each target proof and independent
consumer is checked from a new working directory.

Inspect `summary.json` for per-case status and elapsed time. Read the per-case
logs for the command, theorem, solver verdict or reason the changed submission
failed. For an author trial, keep the exercise statement and reviewer checks
fixed while developing a proof in a disposable copy. The regular Python unit
tests exercise packaging and failure handling. The command above invokes the
mathematical checkers themselves.
