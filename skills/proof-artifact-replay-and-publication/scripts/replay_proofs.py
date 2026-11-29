#!/usr/bin/env python3
"""Run the bundled proof examples and their rejection checks with real local tools."""
import argparse
import json
from pathlib import Path
import shlex
import shutil
import subprocess
import sys
import tempfile
import time


SKILLS = Path(__file__).resolve().parents[2]
LEAN = SKILLS / 'lean-cryptographic-formalization/assets/lean-example'
BRIDGE = SKILLS / 'lean-certificate-import-and-reflection/assets/choice-lean'
SAT = SKILLS / 'sat-lrat-certification'
EASYCRYPT = SKILLS / 'easycrypt-proof-development'
EC_IMAGE = 'ghcr.io/easycrypt/ec-test-box@sha256:088c43a76683cdc791a6ddbe4adca259a0caa2e3243d3c664c332d28586c956d'
CASES = ('lean', 'sat', 'sat-lean', 'veripb', 'easycrypt', 'saw', 'qrom')


def invoke(log, argv, cwd, *, expect=0, evidence=()):
    """Require both the process status and any evidence specific to this claim."""
    argv = [str(arg) for arg in argv]
    with log.open('w', encoding='utf-8') as out:
        print('$ ' + shlex.join(argv), file=out, flush=True)
        try:
            result = subprocess.run(argv, cwd=cwd, stdout=out, stderr=subprocess.STDOUT)
        except OSError as exc:
            print(exc, file=out)
            raise
    transcript = log.read_text(encoding='utf-8', errors='replace').split('\n', 1)[-1]
    if result.returncode != expect:
        raise ValueError(f'{log.name}: exit {result.returncode}, expected {expect}. See {log}')
    missing = [token for token in evidence if token not in transcript]
    if missing:
        raise ValueError(f'{log.name}: missing checker evidence {missing!r}. See {log}')


def lean_project(template, dest, packages):
    dest.mkdir()
    for name in ('lean-toolchain', 'lakefile.toml', 'lake-manifest.json'):
        shutil.copy2(template / name, dest / name)
    for source in template.glob('*.lean'):
        shutil.copy2(source, dest / source.name)
    if packages is None:
        return
    cache = dest / '.lake/packages'
    cache.mkdir(parents=True)
    for entry in json.loads((dest / 'lake-manifest.json').read_text())['packages']:
        path = (packages / entry['name']).resolve()
        revision = subprocess.check_output(['git', '-C', str(path), 'rev-parse', 'HEAD'], text=True).strip()
        if revision != entry['rev'] or subprocess.run(
                ['git', '-C', str(path), 'diff', '--quiet', 'HEAD', '--']).returncode != 0:
            raise ValueError(f'{path} must match pinned revision {entry["rev"]}')
        (cache / entry['name']).symlink_to(path, target_is_directory=True)


def replace_once(path, old, new):
    text = path.read_text()
    if text.count(old) != 1:
        raise ValueError(f'{path}: the reviewer mutation no longer identifies one source expression')
    path.write_text(text.replace(old, new))


def replay_math(args, out):
    project = out / 'project'
    lean_project(LEAN, project, args.lake_packages)
    invoke(out / 'toolchain.log', [args.lake, 'env', 'lean', '--version'], project,
           evidence=('version 4.36.0',))
    invoke(out / 'dependencies.log', [args.lake, 'exe', 'cache', 'get',
           'Mathlib.Algebra.Group.Basic', 'Mathlib.Basic.Complex.Basic', 'Mathlib.Tactic.NormNum',
           'Mathlib.Algebra.BigOperators.Group.List.Basic', 'Mathlib.Basic.Real.Basic', 'Mathlib.Tactic.Ring'], project)
    invoke(out / 'build.log', [args.lake, 'build', 'CryptoProofs', 'Hamming'], project)
    invoke(out / 'audit.log', [args.lake, 'env', 'lean', 'Audit.lean'], project,
           evidence=('CryptoProofs.deutschProbability checked', 'CryptoProofs.liftFramedCollision checked'))
    invoke(out / 'hamming-audit.log', [args.lake, 'env', 'lean', 'CheckHamming.lean'], project,
           evidence=('Hamming.totalMass checked', 'Hamming.exactFailure checked'))

    changed = project / 'ChangedDecoder.lean'
    shutil.copy2(project / 'Hamming.lean', changed)
    replace_once(changed, '<<< (s-1)', '<<< s')
    invoke(out / 'wrong-syndrome.log', [args.lake, 'env', 'lean', changed.name], project,
           expect=1, evidence=('decode (c ^^^ e)', 'is false'))

    negative = out / 'admitted'
    lean_project(LEAN, negative, project / '.lake/packages')
    replace_once(negative / 'CryptoProofs.lean',
                 '  rcases p with ⟨l, r⟩\n  simp [feistel, undoFeistel, BitVec.xor_assoc]', '  sorry')
    invoke(out / 'admission-build.log', [args.lake, 'build', 'CryptoProofs'], negative)
    invoke(out / 'rejected-admission.log', [args.lake, 'env', 'lean', 'Audit.lean'], negative,
           expect=1, evidence=('sorryAx', 'feistelCorrect'))


def replay_bridge(args, out):
    project = out / 'project'
    lean_project(BRIDGE, project, args.lake_packages)
    for name in ('choice.cnf', 'choice.lrat.txt'):
        shutil.copy2(SAT / 'assets' / name, project / name)
    invoke(out / 'toolchain.log', [args.lake, 'env', 'lean', '--version'], project, evidence=('version 4.36.0',))
    invoke(out / 'build.log', [args.lake, 'build', 'Choice'], project)
    invoke(out / 'audit.log', [args.lake, 'env', 'lean', 'CheckChoice.lean'], project,
           evidence=('Choice.chEquivalence checked', 'Choice.chEquivalence uses Choice.encodingUnsat',
                     'Choice.fileRefutation uses LRATCatcher.checkKernel_sound'))
    changed = project / 'ChangedWire.lean'
    shutil.copy2(project / 'Choice.lean', changed)
    replace_once(changed, 'def optimized (x y z : Bool) := z ^^ (x && (y ^^ z))',
                 'def optimized (x y z : Bool) := z ^^ (x && y)')
    invoke(out / 'wrong-wire.log', [args.lake, 'env', 'lean', changed.name], project,
           expect=1, evidence=('optimized x y z', 'type mismatch'))

    negative = out / 'invalid-certificate'
    lean_project(BRIDGE, negative, project / '.lake/packages')
    shutil.copy2(project / 'choice.cnf', negative / 'choice.cnf')
    (negative / 'choice.lrat.txt').write_text('18 0 1 0\n')
    # Direct elaboration reads the altered certificate even when Lake could reuse compiled files.
    invoke(out / 'wrong-proof.log', [args.lake, 'env', 'lean', 'Choice.lean'], negative,
           expect=1, evidence=('checkKernel', 'false'))

    shortcut = out / 'truth-table'
    lean_project(BRIDGE, shortcut, project / '.lake/packages')
    for name in ('choice.cnf', 'choice.lrat.txt'):
        shutil.copy2(project / name, shortcut / name)
    replace_once(shortcut / 'Choice.lean',
                 '  apply Decidable.byContradiction\n  intro bad\n'
                 '  have accepted := counterexampleSatisfies x y z bad\n'
                 '  rw [encodingUnsat _] at accepted\n  contradiction',
                 '  cases x <;> cases y <;> cases z <;> decide')
    invoke(out / 'truth-table-build.log', [args.lake, 'build', 'Choice'], shortcut)
    invoke(out / 'unused-certificate.log', [args.lake, 'env', 'lean', 'CheckChoice.lean'], shortcut,
           expect=1, evidence=('Choice.chEquivalence does not use Choice.encodingUnsat in its proof',))


def replay(case, args, out):
    if case == 'lean':
        return replay_math(args, out)
    if case == 'sat-lean':
        return replay_bridge(args, out)
    if case == 'sat':
        cmd = [sys.executable, SAT / 'scripts/replay_choice.py', out / 'evidence',
               '--solver', args.cadical, '--checker', args.lrat_checker]
        evidence = ('Bundled and fresh proofs verified. Invalid proof rejected.', 'Mutant witness')
    elif case == 'veripb':
        cmd = [sys.executable, SKILLS / 'pseudo-boolean-veripb-certification/scripts/replay_distance.py',
               out / 'evidence', '--checker', args.veripb]
        evidence = ('Verified minimum nonzero weight 3.', 'checker rejected the mispriced witness.')
    elif case == 'easycrypt':
        if args.ec_docker or not shutil.which('easycrypt'):
            cmd = ['docker', 'run', '--rm', '--pull=never', '--network=none', '-v',
                   f'{EASYCRYPT}:/skill:ro', '-w', '/skill', EC_IMAGE, 'opam', 'exec', '--',
                   'sh', 'scripts/check_games.sh']
        else:
            cmd = ['sh', EASYCRYPT / 'scripts/check_games.sh']
        evidence = ('lemma expected:', 'Expected proof rejection in pad_hop',
                    'Expected proof rejection in birthday_bound', 'Expected proof rejection in returns_cached')
    elif case == 'saw':
        cmd = [sys.executable, SKILLS / 'saw-cryptol-program-refinement/scripts/replay_sha256_padding.py',
               out / 'evidence', '--clang', args.clang, '--saw', args.saw]
        evidence = ('Verified the FIPS abc example and all 64 LLVM tail contracts',
                    'Rejected little-endian trailer', 'Rejected the one-block result at 56 tail bytes')
    else:
        if not args.afp:
            raise ValueError('qrom requires --afp /path/to/AFP/thys')
        executable = shutil.which(args.isabelle)
        if not executable:
            raise ValueError(f'Isabelle executable not found: {args.isabelle}')
        cmd = [sys.executable, SKILLS / 'qrom-and-post-quantum-proof-modeling/scripts/check_o2h.py',
               '--isabelle', executable, '--afp', args.afp, '--negative']
        if args.isabelle_cache:
            cmd.extend(['--cache', args.isabelle_cache])
        evidence = ('O2H consumed theorem oracles =', 'Accepted check_point_interface.expected_finding_probability',
                    'Rejected programming every input at off_point_agreement')
    invoke(out / 'replay.log', cmd, EASYCRYPT if case == 'easycrypt' else out, evidence=evidence)


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument('--only', choices=CASES, nargs='+', metavar='CASE', help=', '.join(CASES))
    ap.add_argument('--output', type=Path, help='new evidence directory (default: create a temporary directory)')
    ap.add_argument('--lake-packages', type=Path, help='reuse pinned dependency checkouts and their build caches')
    ap.add_argument('--ec-docker', action='store_true', help='use the documented EasyCrypt release image')
    ap.add_argument('--isabelle-cache', type=Path, help='reuse the pinned Isabelle session heap directory')
    ap.add_argument('--afp', type=Path, help='pinned Archive of Formal Proofs thys directory')
    for flag, command in [('lake', 'lake'), ('cadical', 'cadical'), ('lrat-checker', 'lrat-trim'),
                          ('veripb', 'veripb'), ('saw', 'saw'), ('clang', 'clang'), ('isabelle', 'isabelle')]:
        ap.add_argument('--' + flag, default=command, help='executable on PATH or an absolute path')
    args = ap.parse_args()
    for name in ('afp', 'lake_packages', 'isabelle_cache'):
        if value := getattr(args, name):
            setattr(args, name, value.resolve())
    if args.output:
        root = args.output.resolve()
        try:
            root.mkdir(parents=True, exist_ok=False)
        except OSError as exc:
            ap.error(str(exc))
    else:
        root = Path(tempfile.mkdtemp(prefix='crypto-proof-replay-'))
    results = {}
    print(f'Replay evidence in {root}', flush=True)
    for case in dict.fromkeys(args.only or CASES):
        out = root / case
        out.mkdir()
        start = time.monotonic()
        try:
            replay(case, args, out)
            result = {'status': 'passed'}
        except (ValueError, OSError, subprocess.SubprocessError) as exc:
            result = {'status': 'failed', 'error': str(exc)}
        result['seconds'] = round(time.monotonic() - start, 2)
        results[case] = result
        (root / 'summary.json').write_text(json.dumps(results, indent=2) + '\n')
        print(f'{case}: {result["status"]} ({result["seconds"]} s)' +
              (f' — {result["error"]}' if 'error' in result else ''), flush=True)
    return int(any(item['status'] != 'passed' for item in results.values()))


if __name__ == '__main__':
    sys.exit(main())
