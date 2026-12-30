#!/usr/bin/env python3
"""Validate eval cases and evidence-backed human grades, then compute totals.

Run from anywhere:
  python3 -I evals/score.py --validate
  python3 -I evals/score.py --results <your-grades.json>   (one graded row per case, from your own agent runs)

This script checks completeness and arithmetic. It does not grade an agent's reasoning.
"""
import argparse
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent


def load_cases():
    cases = [json.loads(line) for line in (ROOT / 'cases.jsonl').read_text().splitlines() if line.strip()]
    criteria = json.loads((ROOT / 'criteria.json').read_text())
    ids = [case['id'] for case in cases]
    assert len(ids) == len(set(ids)), 'duplicate case id'
    assert sum(c['kind'] == 'positive' for c in cases) >= 3, 'need three positive prompts'
    assert sum(c['kind'] == 'negative' for c in cases) >= 3, 'need three negative prompts'
    for case in cases:
        assert case['kind'] in ('positive', 'negative'), case['id']
        assert case['prompt'].strip() and case['criteria'], case['id']
        assert all(c in criteria for c in case['criteria']), case['id']
        if case['kind'] == 'negative':
            assert case['criteria'] == ['no_trigger'], case['id']
    return cases


def grade(cases, data):
    rows = data['grades']
    by_id = {row['id']: row for row in rows}
    assert len(rows) == len(by_id) == len(cases), 'one grade per case required'
    assert set(by_id) == {c['id'] for c in cases}, 'grade ids must match case ids'
    outcome = {'positive_pass': 0, 'positive_total': 0, 'negative_pass': 0,
               'negative_total': 0, 'ablation_changed': 0, 'ablation_valid': 0, 'ablation_contaminated': 0, 'failures': []}
    for case in cases:
        row = by_id[case['id']]
        assert isinstance(row['triggered'], bool), case['id']
        if case['kind'] == 'negative':
            outcome['negative_total'] += 1
            assert row['trigger_evidence'].strip(), f"{case['id']}: trigger trace required"
            passed = not row['triggered']
            outcome['negative_pass'] += passed
            if not passed:
                outcome['failures'].append(case['id'] + ': false trigger')
            continue
        outcome['positive_total'] += 1
        assert isinstance(row['ablated_changed'], bool), case['id']
        assert isinstance(row['ablated_triggered'], bool), case['id']
        outcome['ablation_valid'] += not row['ablated_triggered']
        outcome['ablation_contaminated'] += row['ablated_triggered']
        if row['ablated_triggered']:
            assert not row['ablated_changed'], f"{case['id']}: do not score a contaminated ablation"
        else:
            outcome['ablation_changed'] += row['ablated_changed']
        assert row['trigger_evidence'].strip(), f"{case['id']}: trigger trace required"
        assert set(row['checks']) == set(case['criteria']), f"{case['id']}: missing or extra checks"
        for name, check in row['checks'].items():
            assert isinstance(check['pass'], bool), f"{case['id']}/{name}: boolean required"
            assert check['evidence'].strip(), f"{case['id']}/{name}: cited response/trace required"
        passed = row['triggered'] and all(x['pass'] for x in row['checks'].values())
        outcome['positive_pass'] += passed
        if not passed:
            outcome['failures'].append(case['id'] + ': missed trigger or criterion')
    outcome['positive_rate'] = outcome['positive_pass'] / outcome['positive_total']
    outcome['negative_rate'] = outcome['negative_pass'] / outcome['negative_total']
    outcome['ablation_changed_rate'] = (outcome['ablation_changed'] / outcome['ablation_valid']
                                         if outcome['ablation_valid'] else None)
    return outcome


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    group = parser.add_mutually_exclusive_group(required=True)
    group.add_argument('--validate', action='store_true')
    group.add_argument('--results', type=Path)
    args = parser.parse_args()
    cases = load_cases()
    if args.validate:
        print(f"PASS: {len(cases)} cases, {sum(c['kind']=='positive' for c in cases)} positive, {sum(c['kind']=='negative' for c in cases)} negative")
        return
    data = json.loads(args.results.read_text())
    outcome = grade(cases, data)
    print(json.dumps(outcome, indent=2))
    if outcome['failures']:
        raise SystemExit(1)

if __name__ == '__main__':
    main()
