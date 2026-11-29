"""Check finite encodings, proof verdicts, and the local runner's failure handling."""
from itertools import product
import json
import os
from pathlib import Path
import runpy
import subprocess
import sys
import tempfile
import unittest


SKILLS = Path(__file__).resolve().parents[1] / 'skills'
SAT = SKILLS / 'sat-lrat-certification'
CHOICE = runpy.run_path(str(SAT / 'scripts/replay_choice.py'))
PB = SKILLS / 'pseudo-boolean-veripb-certification'


class ChoiceEncodingTests(unittest.TestCase):
    def test_miters_preserve_exact_source_counterexamples(self):
        for mutant in (False, True):
            with self.subTest(mutant=mutant):
                clauses = CHOICE['checked_miter'](mutant)
                witnesses = {
                    values[:3] for values in product((False, True), repeat=7)
                    if CHOICE['holds'](clauses, values)
                }
                # The changed circuit disagrees precisely when x and z are set.
                expected = {(True, False, True), (True, True, True)} if mutant else set()
                self.assertEqual(witnesses, expected)
                if not mutant:
                    self.assertEqual(CHOICE['dimacs'](clauses), (SAT / 'assets/choice.cnf').read_bytes())

    def test_solver_model_is_total_and_unambiguous(self):
        parse = CHOICE['decode_model']
        self.assertEqual(parse('s SATISFIABLE\nv -3 1 5\nv 2 -7 -6 4 0\n'),
                         (True, True, False, True, True, False, False))
        for invalid in ('v 1 2 3 4 5 6 0', 'v 1 2 3 4 5 6 7',
                        'v 1 2 3 4 5 6 -1 7 0', 'v 1 2 3 4 5 6 7 0\nv 5'):
            with self.subTest(model=invalid), self.assertRaises(ValueError):
                parse(invalid)


class GameReplayTests(unittest.TestCase):
    def test_admission_and_failed_game_stop_before_consumer(self):
        skill = SKILLS / 'easycrypt-proof-development'
        with tempfile.TemporaryDirectory() as tmp:
            project = Path(tmp)
            command = ['sh', str(skill / 'scripts/check_pad.sh'), str(project)]
            environment = {**os.environ, 'PATH': tmp + os.pathsep + os.defpath}
            compiler = project / 'easycrypt'
            compiler.write_text('#!/bin/sh\necho "$*" >> calls\nexit 17\n')
            compiler.chmod(0o755)
            (project / 'CheckPad.ec').write_bytes((skill / 'assets/CheckPad.ec').read_bytes())

            (project / 'PadHop.ec').write_text('lemma hole : false. proof. admit. qed.\n')
            rejected = subprocess.run(command, env=environment, capture_output=True)
            self.assertEqual(rejected.returncode, 1)
            self.assertFalse((project / 'calls').exists())

            (project / 'PadHop.ec').write_bytes((skill / 'assets/PadHop.ec').read_bytes())
            failed = subprocess.run(command, env=environment, capture_output=True)
            self.assertEqual(failed.returncode, 17)
            calls = (project / 'calls').read_text().splitlines()
            self.assertEqual([call.split()[-1] for call in calls], ['PadHop.ec'])


class DistanceEncodingTests(unittest.TestCase):
    def test_packed_instance_and_missing_parity_row(self):
        model = runpy.run_path(str(PB / 'scripts/replay_distance.py'))
        clauses = model['parity_clauses']()
        model['audit_code'](clauses)
        self.assertEqual(model['encoded_instance'](clauses), (PB / 'assets/distance.opb').read_bytes())
        with self.assertRaisesRegex(ValueError, 'parity encoding disagrees'):
            model['audit_code'](clauses[1:])


class ReplayDriverTests(unittest.TestCase):
    def test_independent_failures_are_reported_and_evidence_is_preserved(self):
        driver = SKILLS.parent / 'tools/replay_proofs.py'
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            output = root / 'evidence'
            command = [sys.executable, str(driver), '--only', 'qrom', 'sat-lean',
                       '--lake', str(root / 'missing-lake'), '--output', str(output)]
            first = subprocess.run(command, capture_output=True, text=True)
            self.assertEqual(first.returncode, 1, first.stderr)
            receipt = output / 'summary.json'
            saved = receipt.read_bytes()
            results = json.loads(saved)
            self.assertEqual(list(results), ['qrom', 'sat-lean'])
            self.assertTrue(all(row['status'] == 'failed' for row in results.values()))
            self.assertIn('--afp', results['qrom']['error'])
            self.assertIn('missing-lake', results['sat-lean']['error'])
            second = subprocess.run(command, capture_output=True, text=True)
            self.assertNotEqual(second.returncode, 0)
            self.assertEqual(saved, receipt.read_bytes())

    def test_expected_failure_must_contain_the_checker_diagnostic(self):
        driver = SKILLS / 'proof-artifact-replay-and-publication/scripts/replay_proofs.py'
        invoke = runpy.run_path(str(driver))['invoke']
        with tempfile.TemporaryDirectory() as tmp:
            log = Path(tmp) / 'check.log'
            # Mentioning the evidence in argv must not count as checker output.
            command = [sys.executable, '-c', 'raise SystemExit(1)', 'wrong formula']
            with self.assertRaisesRegex(ValueError, 'missing checker evidence'):
                invoke(log, command, tmp, expect=1, evidence=('wrong formula',))
