#!/bin/bash
# usage: build.sh <target...>   Builds e/OS A17 for the unified OnePlus 5/5T product.
TOP=$(cd "$(dirname "$(readlink -f "$0")")/.." && pwd)
[ -f "$TOP/config.env" ] && . "$TOP/config.env"
echo $(ps -o pgid= $$) | tr -d ' ' > $TOP/state/.build.pgid
echo 600 > /proc/self/oom_score_adj           # OOM killer picks the build, not desktop apps
cd $TOP/src || exit 1
export TMPDIR=$TOP/src/.tmp OUT_DIR=out
export USE_CCACHE=0 RELEASE_TYPE=UNOFFICIAL
export BUILD_USERNAME=eos BUILD_HOSTNAME=build
export _JAVA_OPTIONS= 
export SOONG_INCREMENTAL_ANALYSIS=false        # saves memory; only speeds up repeated analysis
source build/envsetup.sh
lunch lineage_oneplus5-cp2a-${VARIANT:-user} || { echo "BUILD_RC=lunch"; exit 1; }
nice -n 10 ionice -c2 -n6 m -j${JOBS:-4} "$@"
echo "BUILD_RC=$?"
rm -f $TOP/state/.build.pgid
