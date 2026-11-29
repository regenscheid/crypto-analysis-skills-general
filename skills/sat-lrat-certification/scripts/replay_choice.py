"""Generate and check the single-bit SHA-256 Ch equivalence example."""

import argparse
import hashlib
import subprocess
from itertools import product
from pathlib import Path


def xor_gate(a, b, out):
    return [(-a, -b, -out), (a, b, -out), (-a, b, out), (a, -b, out)]


def circuit(mutant):
    # 1=x, 2=y, 3=z, 4=reference Ch, 5=y XOR z, 6=masked term, 7=result.
    mux = [(-1, -2, 4), (-1, 2, -4), (1, -3, 4), (1, 3, -4)]
    operand = 2 if mutant else 5
    masked = [(-1, -operand, 6), (1, -6), (operand, -6)]
    return mux + xor_gate(2, 3, 5) + masked + xor_gate(3, 6, 7)


def holds(clauses, values):
    return all(any(values[abs(lit) - 1] == (lit > 0) for lit in row) for row in clauses)


def outputs(x, y, z, mutant):
    # FIPS 180-4 §4.1.2 and the proposed implementation, evaluated independently.
    reference = (x and y) ^ (not x and z)
    difference = y ^ z
    masked = x and (y if mutant else difference)
    return reference, difference, masked, z ^ masked


def checked_miter(mutant):
    clauses = circuit(mutant)
    mismatch = [(4, 7), (-4, -7)]
    # Check the circuit before requiring unequal outputs, including equal cases.
    for inputs in product((False, True), repeat=3):
        expected = outputs(*inputs, mutant)
        for aux in product((False, True), repeat=4):
            assignment = inputs + aux
            if holds(clauses, assignment) != (aux == expected):
                raise ValueError(f"incorrect gate encoding at inputs {inputs}")
            if holds(mismatch, assignment) != (aux[0] != aux[3]):
                raise ValueError(f"incorrect output mismatch at assignment {assignment}")
    return clauses + mismatch


def dimacs(clauses):
    rows = [" ".join(map(str, row)) + " 0" for row in clauses]
    return (f"p cnf 7 {len(rows)}\n" + "\n".join(rows) + "\n").encode("ascii")


def decode_model(stdout):
    values = {}
    finished = False
    for line in stdout.splitlines():
        words = line.split()
        if words[:1] == ["v"]:
            for word in words[1:]:
                lit = int(word)
                if finished:
                    raise ValueError("model contains data after its terminator")
                if lit == 0:
                    finished = True
                elif abs(lit) not in range(1, 8) or abs(lit) in values:
                    raise ValueError(f"unexpected or repeated variable {lit}")
                else:
                    values[abs(lit)] = lit > 0
    if not finished or len(values) != 7:
        raise ValueError("expected a complete seven-variable model")
    return tuple(values[i] for i in range(1, 8))


def invoke(command, directory, log, expected_code, status=None):
    result = subprocess.run(command, cwd=directory, text=True, capture_output=True, timeout=30)
    (directory / log).write_text(result.stdout + result.stderr, encoding="utf-8")
    if result.returncode != expected_code or (status and status not in result.stdout.splitlines()):
        raise ValueError(f"{log}: expected exit {expected_code}, {status or 'rejection'}; "
                         f"got exit {result.returncode}. See {directory / log}")
    return result.stdout


def replay(directory, solver, checker):
    assets = Path(__file__).resolve().parents[1] / "assets"
    original = checked_miter(False)
    changed = checked_miter(True)
    encoded = dimacs(original)
    if encoded != (assets / "choice.cnf").read_bytes():
        raise ValueError("bundled CNF differs from the audited encoding")

    directory.mkdir(parents=True, exist_ok=False)
    (directory / "choice.cnf").write_bytes(encoded)
    (directory / "mutant.cnf").write_bytes(dimacs(changed))
    invoke([checker, "choice.cnf", str(assets / "choice.lrat.txt")],
           directory, "bundled-check.log", 20, "s VERIFIED")
    invoke([solver, "--lrat", "--no-binary", "choice.cnf", "fresh.lrat"],
           directory, "unsat.log", 20, "s UNSATISFIABLE")
    invoke([checker, "choice.cnf", "fresh.lrat"],
           directory, "fresh-check.log", 20, "s VERIFIED")

    # A single non-unit input clause cannot justify adding the empty clause.
    (directory / "invalid.lrat").write_text(f"{len(original) + 1} 0 1 0\n", encoding="ascii")
    rejected = invoke([checker, "choice.cnf", "invalid.lrat"], directory, "invalid-check.log", 1)
    if "s VERIFIED" in rejected.splitlines():
        raise ValueError("checker reported success for the invalid proof")
    stdout = invoke([solver, "mutant.cnf"], directory, "sat.log", 10, "s SATISFIABLE")
    values = decode_model(stdout)
    x, y, z = values[:3]
    reference, _, _, result = outputs(x, y, z, True)
    if not holds(changed, values) or reference == result:
        raise ValueError("SAT model failed clause or source-level validation")
    print(f"CNF {hashlib.sha256(encoded).hexdigest()}")
    print("Bundled and fresh proofs verified. Invalid proof rejected.")
    print(f"Mutant witness x={int(x)}, y={int(y)}, z={int(z)}: Ch={int(reference)}, mutant={int(result)}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path, help="new directory for instances, proof and logs")
    parser.add_argument("--solver", default="cadical", help="CaDiCaL executable on PATH or absolute path")
    parser.add_argument("--checker", default="lrat-trim", help="LRAT checker on PATH or absolute path")
    args = parser.parse_args()
    try:
        replay(args.directory.resolve(), args.solver, args.checker)
    except (OSError, ValueError, subprocess.TimeoutExpired) as exc:
        parser.exit(1, f"replay failed: {exc}\n")
