#!/usr/bin/env python3 -I
"""Decide the A/B execution order per task with a recorded seed.

A/B experiment: Claude Code without (A) / with (B) the microCMS MCP and Agent Skills, for the Qiita
article. Procedure: docs/experiments/README.md.

usage: ab-order.py <seed> [tasks...]      e.g. ab-order.py 20261122 T1 T2 T3
Prints a Markdown table. Re-running with the same seed gives the same order (reproducible).
"""
import random, sys

def order(seed, tasks):
    rng = random.Random(seed)
    return [(t, "A→B" if rng.random() < 0.5 else "B→A") for t in tasks]

if __name__ == "__main__":
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    seed = sys.argv[1]
    tasks = sys.argv[2:] or ["T1", "T2", "T3"]
    assert order(seed, tasks) == order(seed, tasks)  # reproducible
    print(f"seed: `{seed}`\n\n| 課題 | 実施順 |\n|---|---|")
    for t, o in order(seed, tasks):
        print(f"| {t} | {o} |")
