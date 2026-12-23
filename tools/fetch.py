#!/usr/bin/env python3
"""Shallow-fetch every manifest project into src/, dropping git objects afterwards.
Resumable: finished projects are recorded in state/.
Usage: fetch.py [jobs] [--locked]   --locked checks out the exact commits in sources.lock."""
import os, re, shutil, subprocess, sys, time, threading
import xml.etree.ElementTree as ET
from concurrent.futures import ThreadPoolExecutor

TOP = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC, STATE = TOP + '/src', TOP + '/state'
ARGS = [a for a in sys.argv[1:] if a != '--locked']
JOBS = int(ARGS[0]) if ARGS else 10
SSD = os.environ.get('SSD', TOP + '/storage')
# Optional copies of the ederevx repos, used when a pinned commit has vanished upstream, e.g. https://github.com/USER/
MIRROR = os.environ.get('EDEREVX_MIRROR', '')
LOCK = {}
if '--locked' in sys.argv:
    for line in open(TOP + '/sources.lock'):
        lpath, _, _, lsha = line.split()
        LOCK[lpath] = lsha
MIN_FREE = 12 << 30
SKIP = re.compile(r'^('
                  r'hardware/qcom-caf/(sm\d|msm8953)|hardware/qcom/sm\d)')
os.makedirs(STATE, exist_ok=True)
# The volume carries its own record, so it can move to another machine without a new download.
RECORD = SRC + '/.fetched'
if not [m for m in os.listdir(STATE) if not m.startswith('.')] and os.path.exists(RECORD):
    for line in open(RECORD):
        rpath = line.split()[0]
        if os.path.isdir(f'{SRC}/{rpath}'):
            with open(f'{STATE}/{rpath.replace("/", "__")}', 'w') as f: f.write(line)
    print('reusing', len(os.listdir(STATE)), 'projects already on the volume', flush=True)
root = ET.parse(TOP + '/resolved.xml').getroot()
remotes = {r.get('name'): r for r in root.iter('remote')}
dflt = root.find('default')
env = dict(os.environ, GIT_TERMINAL_PROMPT='0', GIT_LFS_SKIP_SMUDGE='1')
lock = threading.Lock()
done = [0]

def git(d, *a):
    r = subprocess.run(['git', '-C', d, *a], env=env, capture_output=True, text=True, timeout=5400)
    if r.returncode:
        raise RuntimeError(f'git {a[0]}: {r.stderr.strip()[-400:]}')
    return r.stdout

def fetch(p):
    name = p.get('name'); path = p.get('path') or name
    mark = f'{STATE}/{path.replace("/", "__")}'
    if os.path.exists(mark):
        have = open(mark).read().split()[3]
        if LOCK.get(path, have) != have:
            print(f'STALE {path}: have {have[:12]}, sources.lock wants {LOCK[path][:12]}. '
                  f'Remove src/{path} and {mark}, then rerun', flush=True)
            return path
        return None
    rem = remotes[p.get('remote') or dflt.get('remote')]
    rev = p.get('revision') or rem.get('revision') or dflt.get('revision')
    branch, rev = rev, LOCK.get(path, rev)
    url = rem.get('fetch').rstrip('/') + '/' + name
    if rem.get('name') in ('e', 'e-priv') : url += '.git'
    d = f'{SRC}/{path}'
    err = ''
    for attempt in range(7):
        while min(shutil.disk_usage(TOP).free, shutil.disk_usage(SSD).free) < MIN_FREE:
            print('LOW HOST DISK, paused', flush=True); time.sleep(60)
        try:
            use_mirror = MIRROR and attempt >= 2 and url.startswith('https://github.com/ederevx/')
            src_url = MIRROR + name + '.git' if use_mirror else url
            os.makedirs(d, exist_ok=True)
            shutil.rmtree(d + '/.git', ignore_errors=True)
            git(d, 'init', '-q')
            git(d, 'config', 'gc.auto', '0')
            git(d, 'remote', 'add', 'origin', src_url)
            git(d, 'fetch', '-q', '--depth', '1', '--no-tags', 'origin', rev)
            sha = git(d, 'rev-parse', 'FETCH_HEAD^{commit}').strip()
            git(d, '-c', 'advice.detachedHead=false', 'checkout', '-q', '-f', sha)
            attrs = [a for a in git(d, 'ls-files', '.gitattributes', '**/.gitattributes').split('\n') if a]
            if any('filter=lfs' in open(f'{d}/{a}', errors='replace').read() for a in attrs):
                git(d, 'lfs', 'install', '--local', '--skip-smudge')
                git(d, 'lfs', 'fetch', 'origin', sha)
                git(d, 'lfs', 'checkout')
            shutil.rmtree(d + '/.git')
            with open(mark, 'w') as f:
                f.write(f'{path} {url} {branch} {sha}\n')
            with lock:
                done[0] += 1
                if done[0] % 50 == 0:
                    print(f'{time.strftime("%T")} done {done[0]} hostfree {shutil.disk_usage(TOP).free >> 30}G', flush=True)
            return None
        except Exception as e:
            err = str(e)[-400:]
            time.sleep(min(15 * 2 ** attempt, 240))
    print(f'FAIL {path} {url} {rev}: {err}', flush=True)
    return path

projects = [p for p in root.iter('project') if not SKIP.match(p.get('path') or p.get('name'))]
print('projects', len(projects), flush=True)
with ThreadPoolExecutor(JOBS) as ex:
    bad = [b for b in ex.map(fetch, projects) if b]
for p in projects:
    path = p.get('path') or p.get('name')
    for t, dst in [('linkfile', None), ('copyfile', None)]:
        for l in p.findall(t):
            out = f'{SRC}/{l.get("dest")}'
            if SKIP.match(l.get('dest')): continue
            os.makedirs(os.path.dirname(out), exist_ok=True)
            if os.path.lexists(out): os.remove(out)
            s = f'{SRC}/{path}/{l.get("src")}'
            if t == 'linkfile': os.symlink(os.path.relpath(s, os.path.dirname(out)), out)
            else: shutil.copy2(s, out)
with open(RECORD + '.new', 'w') as f:
    for m in sorted(os.listdir(STATE)):
        if not m.startswith('.'): f.write(open(f'{STATE}/{m}').read())
os.replace(RECORD + '.new', RECORD)
print('fetched', done[0], flush=True)
print('FAILED' if bad else 'ALL OK', bad, flush=True)
sys.exit(1 if bad else 0)
