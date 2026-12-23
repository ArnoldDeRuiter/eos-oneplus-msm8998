#!/bin/bash
# usage: sign.sh DIR   Signs the last build's system modules with our keys and writes an installable zip to DIR.
set -eo pipefail
TOP=$(cd "$(dirname "$(readlink -f "$0")")/.." && pwd); OUT=$(realpath -m "${1:?usage: sign.sh DIR}")
[ -e "$OUT" ] && { echo "$OUT already exists"; exit 1; }
cd "$TOP/src"; K=$TOP/keys; H=out/host/linux-x86; P=out/target/product/oneplus5
T=$P/obj/PACKAGING/target_files_intermediates/lineage_oneplus5-target_files
export PATH=$PWD/$H/bin:$PWD/prebuilts/jdk/jdk21/linux-x86/bin:$PATH TMPDIR=$PWD/.tmp
W=$(mktemp -d "$TMPDIR/sign.XXXX"); trap 'rm -rf "$W"' EXIT
ARGS=()
for a in $(grep -v PRESIGNED $T/META/apexkeys.txt | sed -E 's/^name="([^"]+)\.apex".*/\1/'); do
  for f in pk8 x509.pem pem; do [ -s "$K/apex/$a.$f" ] || { echo "missing key for $a: run tools/keys.sh"; exit 1; }; done
  ARGS+=(--extra_apks "$a.apex=$K/apex/$a" --extra_apex_payload_key "$a.apex=$K/apex/$a.pem")
done
# Apps inside modules, same list as /e/OS's docker-lineage-cicd
for a in com.android.appsearch.apk AdServicesApk FederatedCompute HalfSheetUX HealthConnectBackupRestore HealthConnectController \
  OsuLogin SafetyCenterResources ServiceConnectivityResources ServiceUwbResources ServiceWifiResources \
  TelecomServiceResources TelecomUi WebAppService WifiDialog; do ARGS+=(--extra_apks "$a.apk=$K/releasekey"); done
soong_zip -d -o "$W/in.zip" -C $T -r $T.zip.list -sha256
sign_target_files_apks "${ARGS[@]}" "$W/in.zip" "$W/signed.zip"
NAME=$(basename "$(ls -t $P/e-*-oneplus5.zip | head -1)")
ota_from_target_files --path $H --backup=true -k "$K/releasekey" "$W/signed.zip" "$W/$NAME"
mkdir -p "$OUT"; unzip -qj "$W/signed.zip" IMAGES/boot.img IMAGES/recovery.img -d "$OUT"
mv "$W/$NAME" "$OUT/"; mv "$W/signed.zip" "$OUT/target_files.zip"
cd "$OUT"; sha256sum -- *.img e-*.zip | tee SHA256SUMS
