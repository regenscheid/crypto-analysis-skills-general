#!/usr/bin/env python3
"""Build SHA-256 padding bitcode, prove its contract, and check reviewer mutations."""

import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import shlex
import shutil
import subprocess


ASSETS = Path(__file__).resolve().parents[1] / 'assets' / 'sha256-padding'
SOURCE = 'sha256_padding.c'
BITCODE = 'sha256_padding.bc'
BITCODE_SHA256 = 'bcb19b7bafc507c878329a1151e48b7d709755d53fa554d437681cbe0e45cb91'
CLANG_FLAGS = ['-target', 'x86_64-unknown-linux-gnu', '-std=c11', '-O1',
               '-ffreestanding', '-fno-unroll-loops', '-emit-llvm', '-c']


def executable(name, path):
    found = shutil.which(name, path=path)
    if not found:
        raise SystemExit(f'Required executable missing: {name}')
    return str(Path(found).resolve())


def checked_version(tool, expected, env):
    result = subprocess.run([tool, '--version'], env=env, check=True,
                            stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
    if result.stdout.partition('\n')[0] != expected:
        raise SystemExit(f'{tool} reported {result.stdout.strip()!r}, expected {expected!r}')
    return f'{tool}\n{result.stdout.strip()}'


def run_case(directory, source, clang, saw, env, pinned=False):
    directory.mkdir()
    (directory / SOURCE).write_text(source, encoding='utf-8')
    for name in ('SHA256Padding.cry', 'verify.saw'):
        shutil.copyfile(ASSETS / name, directory / name)
    build = [clang, *CLANG_FLAGS, SOURCE, '-o', BITCODE]
    verify = [saw, '--no-color', '--summary-format=json', '--summary=verification.json', 'verify.saw']
    (directory / 'commands.txt').write_text(shlex.join(build) + '\n' + shlex.join(verify) + '\n')
    subprocess.run(build, cwd=directory, env=env, check=True)
    hashes = {name: hashlib.sha256((directory / name).read_bytes()).hexdigest()
              for name in (SOURCE, 'SHA256Padding.cry', 'verify.saw', BITCODE)}
    (directory / 'SHA256SUMS').write_text(''.join(f'{digest}  {name}\n' for name, digest in hashes.items()))
    if pinned and hashes[BITCODE] != BITCODE_SHA256:
        raise SystemExit(f'Compiled bitcode differs from the pinned artifact: {directory / "SHA256SUMS"}')
    log_path = directory / 'saw.log'
    with log_path.open('w') as log:
        result = subprocess.run(verify, cwd=directory, env=env, stdout=log, stderr=subprocess.STDOUT)
        log.write(f'\nSAW exit status {result.returncode}\n')
    return result.returncode, log_path.read_text()


def verified_tails(log):
    return [int(n) for n in re.findall(r'^Verified tail bytes (\d+)$', log, re.MULTILINE)]


def mutate(source, before, after):
    if source.count(before) != 1:
        raise SystemExit(f'Expected one mutation site for {before!r}')
    return source.replace(before, after)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('output', type=Path, help='new directory for sources, bitcode, hashes and logs')
    parser.add_argument('--clang', default='clang')
    parser.add_argument('--saw', default='saw', help='bin/saw in the official release with solvers')
    parser.add_argument('--source', type=Path, help='verify your implementation against the bundled contract')
    args = parser.parse_args()

    clang = executable(args.clang, os.environ['PATH'])
    saw = executable(args.saw, os.environ['PATH'])
    env = dict(os.environ, PATH=str(Path(saw).parent) + os.pathsep + os.environ['PATH'])
    env.pop('SAW_SOLVER_CACHE_PATH', None)
    z3 = executable('z3', env['PATH'])
    env['SBV_Z3'] = z3
    env.pop('SBV_Z3_OPTIONS', None)
    versions = [checked_version(clang, 'Ubuntu clang version 21.1.8 (6ubuntu1)', env),
                checked_version(saw, '1.6 (68eed5f release-1.6)', env),
                checked_version(z3, 'Z3 version 4.8.14 - 64 bit - build hashcode '
                                'df8f9d7dcb8b9f9b3de1072017b7c2b7f63f0af8', env)]
    source = (args.source or ASSETS / SOURCE).read_text(encoding='utf-8')
    args.output.mkdir(parents=True, exist_ok=False)
    (args.output / 'versions.txt').write_text('\n'.join(versions) + '\n')
    good = args.output / ('candidate' if args.source else 'original')
    code, log = run_case(good, source, clang, saw, env, pinned=args.source is None)
    if code or verified_tails(log) != list(range(64)):
        raise SystemExit(f'Padding proof did not verify all 64 tails (SAW exit {code}): {good / "saw.log"}')
    report = json.loads((good / 'verification.json').read_text())
    methods = [r for r in report if r['type'] == 'method' and r['method'] == 'sha256_final_blocks']
    if (len(methods) != 64 or sum(r['type'] == 'property' for r in report) != 1
            or any(r['status'] != 'verified' for r in report)):
        raise SystemExit(f'Incomplete SAW verification summary: {good / "verification.json"}')
    print(f'Verified the FIPS abc example and all 64 LLVM tail contracts: {good}')
    if args.source:
        return

    endian = args.output / 'little-endian'
    changed = mutate(source, 'end - 1u - i', 'end - 8u + i')
    code, log = run_case(endian, changed, clang, saw, env)
    blocks = re.search(r'^  full_blocks: (\d+)$', log, re.MULTILINE)
    if (code != 2 or not blocks or '  tail: []' not in log or 'Checking tail bytes 0\n' not in log
            or 'Literal equality postcondition' not in log or 'Proof failed.' not in log):
        raise SystemExit(f'Expected a byte equality counterexample on the empty tail: {endian / "saw.log"}')
    bits = int(blocks[1]) * 512
    if not 0 <= bits < 2**64 or bits.to_bytes(8, 'big') == bits.to_bytes(8, 'little'):
        raise SystemExit(f'Invalid trailer counterexample: {endian / "saw.log"}')
    print(f'Rejected little-endian trailer for {blocks[1]} prior blocks. '
          f'Expected {bits.to_bytes(8, "big").hex()}, got {bits.to_bytes(8, "little").hex()}.')

    boundary = args.output / 'late-split'
    changed = mutate(source, 'tail_bytes < 56u', 'tail_bytes <= 56u')
    code, log = run_case(boundary, changed, clang, saw, env)
    if (code != 2 or verified_tails(log) != list(range(56)) or 'Checking tail bytes 56\n' not in log
            or 'Tried to read something of size: 128' not in log or 'And type: [128 x i8]' not in log):
        raise SystemExit(f'Expected a missing second output block at 56 bytes: {boundary / "saw.log"}')
    print(f'Rejected the one-block result at 56 tail bytes after proving 0..55: {boundary / "saw.log"}')


if __name__ == '__main__':
    main()
