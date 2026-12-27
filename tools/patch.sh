#!/bin/bash
# Applies patches/*.patch to src/; already-applied patches are skipped.
cd "$(dirname "$(readlink -f "$0")")/../src" || exit 1
for p in ../patches/*.patch; do
  if patch -p1 -R -F0 --dry-run -sf < "$p" >/dev/null; then echo "already applied: $p"; else patch -p1 < "$p" || exit 1; fi
done
install -D -m 755 ../tools/repo-manifest.py .repo/repo/repo
# siso resolves the nested symlink system/core/include/utils/Errors.h one level too high and then
# recompiles everything that includes it on every build. Give it a valid file at that path.
mkdir -p system/core/binder/include/utils
ln -sfn ../../../libutils/binder/include/utils/Errors.h system/core/binder/include/utils/Errors.h
