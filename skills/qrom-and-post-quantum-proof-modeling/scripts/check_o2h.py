#!/usr/bin/env python3
"""Replay the programmed-point reduction with Isabelle2025 and the July 2025 AFP."""
import argparse
import fcntl
import hashlib
import os
from pathlib import Path
import re
import shutil
import subprocess
import tempfile


ASSETS = Path(__file__).resolve().parents[1] / "assets"
AFP_TREE = "458fc174575d9d42a65e4f0c9aeb0502ebb1170d44ec48a536ea4a5d4e270951"
SESSION = "Programmed_Point_Reduction"


def afp_digest(root):
    digest = hashlib.sha256()
    for path in sorted(root.rglob("*")):
        if path.is_file():
            digest.update(path.relative_to(root).as_posix().encode() + b"\0")
            digest.update(hashlib.sha256(path.read_bytes()).digest())
    return digest.hexdigest()


def prepare_exercise(path):
    theory = (ASSETS / "Programmed_Point.thy").read_text()
    before, target = theory.split("theorem forced_point_finding:", 1)
    declaration, body = target.split("\nproof -\n", 1)
    _, after = body.split("\nqed\n", 1)
    with path.open("x") as template:
        template.write(before + "theorem forced_point_finding:" + declaration +
                       "\n  (* Supply the proof here. *)\n" + after)
    print(f"Created author exercise in {path}")


def replay(args, scratch, cache):
    env = {**os.environ, "USER_HOME": str(cache)}
    isabelle = str(args.isabelle.resolve())
    version = subprocess.check_output([isabelle, "version"], text=True, env=env).strip()
    if version != "Isabelle2025":
        raise ValueError(f"Expected Isabelle2025, got {version!r}")
    print(version, flush=True)
    afp = args.afp.resolve()
    if afp_digest(afp) != AFP_TREE:
        raise ValueError("AFP thys directory differs from the 2025-07-07 release")
    print(f"AFP thys SHA-256 {AFP_TREE}", flush=True)
    project = scratch / "session"
    project.mkdir()
    for name in ("ROOT", "Point_Oracle.thy", "Check_Programmed_Point.thy", "Programmed_Point.thy"):
        source = args.candidate if name == "Programmed_Point.thy" else ASSETS / name
        shutil.copyfile(source, project / name)
        print(f"{hashlib.sha256((project / name).read_bytes()).hexdigest()}  {name}", flush=True)
    candidate = (project / "Programmed_Point.thy").read_text()
    proof_text = re.sub(r"\(\*.*?\*\)", "", candidate, flags=re.DOTALL)
    unsupported = re.search(r"\b(sorry|oops|axiomatization|axioms|oracle|ML|ML_file|setup|"
                            r"local_setup|method_setup|smt_oracle)\b", proof_text)
    if unsupported:
        raise ValueError(f"Unexpected declaration or admission {unsupported.group()!r} in candidate")

    # -c clears only the selected local session and its descendants. The pinned
    # parent heaps are built on a cold run and reused from the private cache.
    build = [isabelle, "build", "-c", "-d", str(afp), "-D", str(project),
             "-o", f"threads={args.threads}", "-o", "parallel_proofs=2", "-o", "timeout_scale=4",
             "-o", "document=false", "-o", "quick_and_dirty=false", "-o", "skip_proofs=false"]
    subprocess.run(build, env=env, check=True)
    report = subprocess.check_output(
        [isabelle, "build_log", "-v", "-M", "O2H consumed theorem oracles", SESSION],
        text=True, env=env)
    if "O2H consumed theorem oracles =" not in report:
        raise ValueError("Missing proof-dependency report for the consumer")
    print(report.strip())
    print("Accepted check_point_interface.expected_finding_probability and three_query_example", flush=True)
    if not args.negative:
        return

    # Keep the candidate and consumer byte-identical. Only the sampled G changes.
    sampling = project / "Point_Oracle.thy"
    model = sampling.read_text()
    if model.count("H(s := c)") != 1:
        raise ValueError("Could not locate the single-point update in the pinned model")
    sampling.write_text(model.replace("H(s := c)", r"(\<lambda>_. c)"))
    negative_session = SESSION + "_Negative"
    (project / "ROOT").write_text((ASSETS / "ROOT").read_text().replace(SESSION, negative_session))
    failed = subprocess.run(build, env=env, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
    print(failed.stdout, end="")
    target = candidate.splitlines()
    begin = next(i for i, line in enumerate(target, 1) if line.startswith("lemma off_point_agreement:"))
    end = next(i for i, line in enumerate(target[begin:], begin + 1) if line.startswith("locale "))
    locations = re.findall(r'At command "[^"]+" \(line (\d+) of "[^"]*/Programmed_Point\.thy"\)', failed.stdout)
    if (not failed.returncode or not any(begin <= int(line) < end for line in locations)
            or not re.search(r"Failed to (finish proof|apply initial proof method)", failed.stdout)):
        raise ValueError("Expected Isabelle to reject the proof of off_point_agreement")
    print("Rejected programming every input at off_point_agreement", flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--isabelle", type=Path, help="path to the Isabelle2025 executable")
    parser.add_argument("--afp", type=Path, help="extracted afp-2025-07-07/thys directory")
    parser.add_argument("--cache", type=Path, help="private directory for reusable Isabelle heaps")
    parser.add_argument("--threads", type=int, default=8, help="worker threads for each Isabelle session")
    parser.add_argument("--candidate", type=Path, default=ASSETS / "Programmed_Point.thy")
    parser.add_argument("--negative", action="store_true", help="also check the all-inputs mutant")
    parser.add_argument("--prepare-author", type=Path, help="create a fresh theory with the target proof removed")
    args = parser.parse_args()
    if args.prepare_author:
        prepare_exercise(args.prepare_author)
        return
    if not args.isabelle or not args.afp or args.threads < 1:
        parser.error("replay requires --isabelle, --afp, and a positive thread count")
    try:
        with tempfile.TemporaryDirectory(prefix="o2h-session-") as temporary:
            scratch = Path(temporary)
            cache = args.cache.resolve() if args.cache else scratch / "user"
            cache.mkdir(parents=True, exist_ok=True)
            with (cache / ".point-replay.lock").open("a") as lock:
                fcntl.flock(lock, fcntl.LOCK_EX)
                replay(args, scratch, cache)
    except (OSError, ValueError, subprocess.CalledProcessError) as exc:
        parser.exit(1, f"{exc}\n")


if __name__ == "__main__":
    main()
