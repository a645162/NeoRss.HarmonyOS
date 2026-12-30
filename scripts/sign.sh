#!/usr/bin/env bash
# Local-sign a HarmonyOS HAP with hap-sign-tool + the SDK's OpenHarmony test materials.
# (OpenHarmony debug trust chain; DevEco Studio auto-sign is NOT required.)
#
# Usage: sign.sh <unsigned.hap> [out.hap]
#   bundleName is read from the HAP's module.json (override with BUNDLE_NAME=...)
# Env:   HOS_CLT         command-line-tools dir       (default /home/konghaomin/data/Dev/Huawei/command-line-tools)
#        HOS_SIGN_DIR    keys / profiles dir         (default /home/konghaomin/data/Dev/Huawei/signing)
#        HOS_KEY_ALIAS   app key alias               (default hosapp-key)
#        HOS_KEY_PWD     keystore/key password       (default 123456)
#        HOS_COMPATIBLE_VERSION  min API for the HAP (default 26)
set -euo pipefail

CLT="${HOS_CLT:-/home/konghaomin/data/Dev/Huawei/command-line-tools}"
LIB="$CLT/sdk/default/openharmony/toolchains/lib"
TOOL="$LIB/hap-sign-tool.jar"
JBIN="$CLT/tool/jre/bin"
JAVA="$JBIN/java"
export PATH="$JBIN:$PATH"
SIGN_DIR="${HOS_SIGN_DIR:-/home/konghaomin/data/Dev/Huawei/signing}"
ALIAS="${HOS_KEY_ALIAS:-hosapp-key}"
PWD_="${HOS_KEY_PWD:-123456}"
COMPATIBLE="${HOS_COMPATIBLE_VERSION:-26}"
KEYSTORE="$SIGN_DIR/app.p12"
APPCERT="$SIGN_DIR/app.cer"
OH_CA_SUBJECT="C=CN,O=OpenHarmony,OU=OpenHarmony Team,CN=OpenHarmony Application CA"

IN="${1:?usage: sign.sh <unsigned.hap> [out.hap]}"
[ -f "$IN" ] || { echo "no such file: $IN" >&2; exit 1; }
OUT="${2:-}"
if [ -z "$OUT" ]; then
  case "$IN" in
    *-unsigned.hap) OUT="${IN%-unsigned.hap}-signed.hap" ;;
    *.hap)          OUT="${IN%.hap}-signed.hap" ;;
    *)              OUT="$IN-signed.hap" ;;
  esac
fi
[ "$OUT" != "$IN" ] || { echo "output must differ from input" >&2; exit 1; }

mkdir -p "$SIGN_DIR/profiles"
LOG="$SIGN_DIR/.sign.log"
run() {
  if ! "$JAVA" -jar "$TOOL" "$@" >"$LOG" 2>&1; then
    cat "$LOG" >&2
    exit 1
  fi
}

# 1) one-time: app key pair + app cert chain issued by the SDK's OpenHarmony Application CA
if [ ! -f "$KEYSTORE" ] || [ ! -f "$APPCERT" ]; then
  if [ ! -f "$SIGN_DIR/rootCA.cer" ]; then
    keytool -exportcert -alias "OpenHarmony Application Root CA" -keystore "$LIB/OpenHarmony.p12" \
      -storepass 123456 -storetype PKCS12 -rfc -file "$SIGN_DIR/rootCA.cer" >/dev/null
  fi
  if [ ! -f "$SIGN_DIR/subCA.cer" ]; then
    keytool -exportcert -alias "OpenHarmony Application CA" -keystore "$LIB/OpenHarmony.p12" \
      -storepass 123456 -storetype PKCS12 -rfc -file "$SIGN_DIR/subCA.cer" >/dev/null
  fi
  rm -f "$KEYSTORE" "$APPCERT"
  run generate-keypair -keyAlias "$ALIAS" -keyPwd "$PWD_" -keyAlg ECC -keySize NIST-P-256 \
    -keystoreFile "$KEYSTORE" -keystorePwd "$PWD_"
  run generate-app-cert -keyAlias "$ALIAS" -keyPwd "$PWD_" \
    -issuer "$OH_CA_SUBJECT" \
    -issuerKeyAlias "OpenHarmony Application CA" -issuerKeyPwd 123456 \
    -subject "C=CN,O=OpenHarmony,OU=OpenHarmony Team,CN=$ALIAS" \
    -validity 3650 -signAlg SHA256withECDSA \
    -keystoreFile "$KEYSTORE" -keystorePwd "$PWD_" -outForm certChain \
    -rootCaCertFile "$SIGN_DIR/rootCA.cer" -subCaCertFile "$SIGN_DIR/subCA.cer" -outFile "$APPCERT" \
    -issuerKeystoreFile "$LIB/OpenHarmony.p12" -issuerKeystorePwd 123456
fi

# 2) bundleName from the HAP itself
BUNDLE="${BUNDLE_NAME:-}"
if [ -z "$BUNDLE" ]; then
  BUNDLE=$(python3 - "$IN" <<'PY'
import sys, zipfile, json
with zipfile.ZipFile(sys.argv[1]) as z:
    m = json.loads(z.read('module.json'))
print(m.get('app', {}).get('bundleName', ''))
PY
)
fi
[ -n "$BUNDLE" ] || { echo "cannot determine bundleName from $IN; set BUNDLE_NAME" >&2; exit 1; }

# 3) provisioning profile for this bundle (re-signed on every run so validity stays fresh)
PROFILE_JSON="$SIGN_DIR/profiles/$BUNDLE.json"
PROFILE_P7B="$SIGN_DIR/profiles/$BUNDLE.p7b"
python3 - "$LIB/UnsgnedDebugProfileTemplate.json" "$APPCERT" "$BUNDLE" "$PROFILE_JSON" <<'PY'
import sys, json, re, time, uuid
tmpl, certfile, bundle, out = sys.argv[1:5]
d = json.load(open(tmpl))
pem = re.search(r"-----BEGIN CERTIFICATE-----.*?-----END CERTIFICATE-----", open(certfile).read(), re.S).group(0) + "\n"
now = int(time.time())
d["uuid"] = str(uuid.uuid4())
d["validity"] = {"not-before": now - 86400, "not-after": now + 3650 * 86400}
d["bundle-info"]["bundle-name"] = bundle
d["bundle-info"]["development-certificate"] = pem
json.dump(d, open(out, "w"), indent=1)
PY
run sign-profile -mode localSign -keyAlias "OpenHarmony Application Profile Debug" -keyPwd 123456 \
  -profileCertFile "$LIB/OpenHarmonyProfileDebug.pem" -inFile "$PROFILE_JSON" -signAlg SHA256withECDSA \
  -keystoreFile "$LIB/OpenHarmony.p12" -keystorePwd 123456 -outFile "$PROFILE_P7B"

# 4) sign the HAP
rm -f "$OUT"
run sign-app -mode localSign -keyAlias "$ALIAS" -keyPwd "$PWD_" \
  -appCertFile "$APPCERT" -profileFile "$PROFILE_P7B" \
  -inFile "$IN" -keystoreFile "$KEYSTORE" -keystorePwd "$PWD_" \
  -signAlg SHA256withECDSA -outFile "$OUT" -signCode 1 -compatibleVersion "$COMPATIBLE"

# 5) verify
VERIFY="$SIGN_DIR/.verify.log"
"$JAVA" -jar "$TOOL" verify-app -inFile "$OUT" \
  -outCertChain "$SIGN_DIR/profiles/$BUNDLE.certchain.cer" \
  -outProfile "$SIGN_DIR/profiles/$BUNDLE.profile.p7b" >"$VERIFY" 2>&1 || true
if grep -q "verify-app success" "$VERIFY"; then
  echo "OK  signed: $OUT"
  echo "    bundle: $BUNDLE"
else
  cat "$VERIFY" >&2
  echo "verify-app failed" >&2
  exit 1
fi
