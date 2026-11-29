#!/usr/bin/env python3
"""Run the same local proof replay driver shipped in the skill pack."""
from pathlib import Path
import runpy


if __name__ == '__main__':
    root = Path(__file__).resolve().parents[1]
    runpy.run_path(str(root / 'skills/proof-artifact-replay-and-publication/scripts/replay_proofs.py'),
                   run_name='__main__')
