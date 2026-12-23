#!/usr/bin/env python3
"""Stand-in for `repo manifest -o - -r`, which the build runs to embed build-manifest.xml.
Installed as src/.repo/repo/repo by patch.sh. Prints resolved.xml pinned to sources.lock."""
import os, sys
import xml.etree.ElementTree as ET

TOP = os.path.dirname(os.path.realpath(__file__))
while not os.path.exists(TOP + '/sources.lock'):
    if TOP == '/': sys.exit('sources.lock not found')
    TOP = os.path.dirname(TOP)
lock = {}
for line in open(TOP + '/sources.lock'):
    path, _, _, sha = line.split()
    lock[path] = sha
tree = ET.parse(TOP + '/resolved.xml')
root = tree.getroot()
for p in list(root.iter('project')):
    path = p.get('path') or p.get('name')
    if path in lock: p.set('revision', lock[path])
    else: root.remove(p)          # not fetched, so not part of the build
sys.stdout.write(ET.tostring(root, encoding='unicode') + '\n')
