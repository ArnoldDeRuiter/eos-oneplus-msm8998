#!/usr/bin/env python3
"""Compares every project in sources.lock with its upstream branch. Read-only.
Exit code: 0 all current, 1 something moved, 2 some checks failed."""
import os, subprocess, sys, time
from concurrent.futures import ThreadPoolExecutor

TOP = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
env = dict(os.environ, GIT_TERMINAL_PROMPT='0')

def check(line):
    path, url, rev, sha = line.split()
    if rev == sha: return ('SAME', path, '')
    ref = rev if rev.startswith('refs/') else 'refs/heads/' + rev
    err = ''
    for attempt in range(3):
        try:
            r = subprocess.run(['git', 'ls-remote', url, ref, ref + '^{}'], env=env,
                               capture_output=True, text=True, timeout=40)
            refs = dict(reversed(l.split('\t')) for l in r.stdout.splitlines())
            now = refs.get(ref + '^{}') or refs.get(ref)
            if now: return ('SAME' if now == sha else 'MOVED', path, f'{url} {rev} {sha[:12]} -> {now[:12]}')
            err = r.stderr.strip()[-120:] or 'ref not found'
        except subprocess.TimeoutExpired:
            err = 'timeout'
        time.sleep(3 * (attempt + 1))
    return ('ERROR', path, f'{url} {rev}: {err}')

lines = [l for l in open(TOP + '/sources.lock') if l.strip()]
with ThreadPoolExecutor(16) as ex: res = list(ex.map(check, lines))
for kind in ('MOVED', 'ERROR'):
    for k, p, d in res:
        if k == kind: print(k, p, d)
n = {k: sum(r[0] == k for r in res) for k in ('SAME', 'MOVED', 'ERROR')}
print(n)
sys.exit(2 if n['ERROR'] else 1 if n['MOVED'] else 0)
