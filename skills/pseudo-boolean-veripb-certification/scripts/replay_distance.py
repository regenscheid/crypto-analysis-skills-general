"""Check the minimum nonzero weight of the binary [7,4,3] Hamming code."""
import argparse
from functools import reduce
from itertools import product
from operator import xor
from pathlib import Path
import subprocess


ASSETS = Path(__file__).resolve().parents[1] / 'assets'


def parity_clauses():
    clauses = []
    for row in (1, 2, 4):
        positions = [i for i in range(1, 8) if i & row]
        for bits in product((0, 1), repeat=4):
            if sum(bits) % 2:
                clauses.append(tuple(-i if bit else i for i, bit in zip(positions, bits)))
    return clauses


def encoded_instance(clauses):
    variables = ' '.join(f'+1 x{i}' for i in range(1, 8))
    lines = ['* #variable= 7 #constraint= 25', f'min: {variables} ;']
    for clause in clauses:
        literals = [f'+1 x{i}' if i > 0 else f'+1 ~x{-i}' for i in clause]
        lines.append(' '.join(literals) + ' >= 1 ;')
    lines.append(variables + ' >= 1 ;')  # Exclude the zero codeword.
    return ('\n'.join(lines) + '\n').encode('ascii')


def audit_code(clauses):
    feasible = []
    for bits in product((0, 1), repeat=7):
        support = [i for i, b in enumerate(bits, start=1) if b]
        syndrome = reduce(xor, support, 0)
        accepted = all(any(bits[abs(lit)-1] == (lit > 0) for lit in row) for row in clauses)
        if accepted != (syndrome == 0):
            raise ValueError(f'parity encoding disagrees at {bits}')
        if accepted and support:
            feasible.append(support)
    if len(feasible) != 15 or [1, 2, 3] not in feasible or min(map(len, feasible)) != 3:
        raise ValueError('unexpected nonzero codewords or objective weights')


def check(directory, checker):
    clauses = parity_clauses()
    audit_code(clauses)
    original = encoded_instance(clauses)
    if original != (ASSETS / 'distance.opb').read_bytes():
        raise ValueError('OPB differs from the audited parity matrix, nonzero condition or objective')
    directory.mkdir(parents=True, exist_ok=False)
    formula = directory / 'distance.opb'
    proof = directory / 'distance.pbp'
    formula.write_bytes(original)
    proof.write_bytes((ASSETS / proof.name).read_bytes())
    version = subprocess.run([checker, '--version'], text=True, capture_output=True, check=True)
    (directory / 'version.log').write_text(version.stdout + version.stderr)
    for name, instance in [('optimum', formula), ('unpriced-bit', directory / 'changed.opb')]:
        if name == 'unpriced-bit':
            rows = original.decode('ascii').splitlines()
            rows[1] = rows[1].replace(' +1 x3', '')
            instance.write_text('\n'.join(rows) + '\n')
        result = subprocess.run([checker, str(instance), str(proof)], text=True, capture_output=True)
        log = result.stdout + result.stderr
        (directory / (name + '.log')).write_text(log)
        if name == 'optimum':
            if result.returncode or 's VERIFIED BOUNDS 3 <= obj <= 3' not in log.splitlines():
                raise ValueError('expected a verified optimum of 3, see optimum.log')
        elif result.returncode == 0 or 'lower bound claimed' not in log:
            raise ValueError('expected rejection of the changed objective, see unpriced-bit.log')
    print('Verified minimum nonzero weight 3. The checker rejected the mispriced witness.')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('directory', type=Path, help='new directory for the OPB instance, proof and logs')
    parser.add_argument('--checker', default='veripb')
    args = parser.parse_args()
    try:
        check(args.directory.resolve(), args.checker)
    except (OSError, ValueError, subprocess.SubprocessError) as exc:
        parser.exit(1, f'replay failed: {exc}\n')
