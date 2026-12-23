#!/bin/bash
# Creates private signing keys in keys/ if absent, and installs them into the source tree.
# keys/ is git-ignored. Back it up: updates must be signed with the same keys.
set -e
TOP=$(cd "$(dirname "$(readlink -f "$0")")/.." && pwd); cd "$TOP"; umask 077; mkdir -p keys
for k in releasekey platform shared media networkstack sdk_sandbox bluetooth nfc cts_uicc_2021; do
  [ -e keys/$k.pk8 ] && continue
  openssl genrsa -out keys/.t.pem 2048
  openssl req -new -x509 -sha256 -key keys/.t.pem -out keys/$k.x509.pem -days 10000 -subj "/O=eos-dumpling-unofficial/CN=$k"
  openssl pkcs8 -in keys/.t.pem -topk8 -outform DER -out keys/$k.pk8 -nocrypt; rm keys/.t.pem
done
# Each system module (APEX) has its own key. The list comes from the last build; tools/sign.sh uses the keys.
L=src/out/target/product/oneplus5/obj/PACKAGING/target_files_intermediates/lineage_oneplus5-target_files/META/apexkeys.txt
if [ -f $L ]; then
  mkdir -p keys/apex
  for k in $(grep -v PRESIGNED $L | sed -E 's/^name="([^"]+)\.apex".*/\1/'); do
    [ -e keys/apex/$k.pk8 ] && continue
    openssl genrsa -out keys/apex/$k.pem 4096
    openssl req -new -x509 -sha256 -key keys/apex/$k.pem -out keys/apex/$k.x509.pem -days 10000 -subj "/O=eos-dumpling-unofficial/CN=$k"
    openssl pkcs8 -in keys/apex/$k.pem -topk8 -outform DER -out keys/apex/$k.pk8 -nocrypt
  done
fi
# sepolicy maps the release certificate to the file name "testkey"
cp keys/releasekey.pk8 keys/testkey.pk8; cp keys/releasekey.x509.pem keys/testkey.x509.pem
D=src/vendor/lineage-priv/keys; mkdir -p $D; cp keys/*.pk8 keys/*.x509.pem $D/
echo 'PRODUCT_DEFAULT_DEV_CERTIFICATE := vendor/lineage-priv/keys/releasekey' > $D/keys.mk
