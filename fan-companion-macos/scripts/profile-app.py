#!/usr/bin/env python3
"""Read-only, short-window CPU/memory measurement of this project's running app."""
import argparse
import datetime
import json
import os
import pathlib
import platform
import subprocess
from zoneinfo import ZoneInfo

parser = argparse.ArgumentParser()
parser.add_argument('--label', choices=['panel-closed', 'panel-open'], required=True)
parser.add_argument('--seconds', type=float, default=15)
args = parser.parse_args()
if not 1 <= args.seconds <= 120:
    parser.error('--seconds must be between 1 and 120')
root = pathlib.Path(__file__).resolve().parent.parent
app_binary = root / 'build/奶油风扇精灵.app/Contents/MacOS/FanCompanion'
rows = subprocess.run(['ps', '-axo', 'pid=,comm='], capture_output=True, text=True, check=True).stdout.splitlines()
pids = []
for row in rows:
    fields = row.strip().split(None, 1)
    if len(fields) == 2 and pathlib.Path(fields[1]) == app_binary:
        pids.append(int(fields[0]))
if len(pids) != 1:
    raise SystemExit(f'Expected one running project app, found {len(pids)}')
probe = root / '.build/release/FanMetricsProbe'
if not probe.exists():
    raise SystemExit('Build the release app before profiling')
result = subprocess.run([str(probe), '--pid', str(pids[0]), '--seconds', str(args.seconds)], capture_output=True, text=True, check=True)
record = json.loads(result.stdout)
record.update({
    'state': args.label,
    'logicalCores': os.cpu_count(),
    'cpuPercentWholeMachine': record['cpuPercentOneLogicalCore'] / os.cpu_count(),
    'macOS': platform.mac_ver()[0],
    'architecture': platform.machine(),
    'recordedAt': datetime.datetime.now(ZoneInfo('Asia/Shanghai')).isoformat(),
    'scope': 'App process CPU time and memory; excludes WindowServer/GPU composition costs.',
})
destination = root / 'verification' / f'performance-{args.label}.json'
destination.parent.mkdir(parents=True, exist_ok=True)
destination.write_text(json.dumps(record, ensure_ascii=False, indent=2) + '\n')
print(destination)
print(json.dumps(record, ensure_ascii=False, indent=2))
