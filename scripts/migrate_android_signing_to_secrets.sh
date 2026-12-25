#!/usr/bin/env bash
set -euo pipefail

REPO="${1:-Arvinkheradmand/NoorZekr}"
ARTIFACT_NAME="NoorZekr-Release-Signing-Key-BACKUP"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

command -v gh >/dev/null 2>&1 || { echo "GitHub CLI (gh) is required." >&2; exit 1; }
gh auth status --hostname github.com >/dev/null

ARTIFACT_INFO="$(gh api "repos/$REPO/actions/artifacts?per_page=100" --jq ".artifacts | map(select(.name == \"$ARTIFACT_NAME\" and .expired == false)) | sort_by(.created_at) | last | [.id, .workflow_run.id] | @tsv")"
if [ -z "$ARTIFACT_INFO" ] || [ "$ARTIFACT_INFO" = "null\tnull" ]; then
  echo "No active signing backup artifact was found for $REPO." >&2
  exit 1
fi

IFS=$'\t' read -r ARTIFACT_ID RUN_ID <<< "$ARTIFACT_INFO"
gh run download "$RUN_ID" --repo "$REPO" --name "$ARTIFACT_NAME" --dir "$TMP_DIR" >/dev/null

KEYSTORE="$TMP_DIR/NoorZekr-Release-Key.jks"
META="$TMP_DIR/KEEP-THIS-KEY.txt"
test -s "$KEYSTORE"
test -s "$META"

STORE_PASS="$(sed -n 's/^Keystore password: //p' "$META")"
KEY_PASS="$(sed -n 's/^Key password: //p' "$META")"
KEY_ALIAS="$(sed -n 's/^Alias: //p' "$META")"
test -n "$STORE_PASS"
test -n "$KEY_PASS"
test -n "$KEY_ALIAS"

keytool -list -keystore "$KEYSTORE" -storepass "$STORE_PASS" -alias "$KEY_ALIAS" >/dev/null

base64 "$KEYSTORE" | tr -d '\n' | gh secret set NOORZEKR_RELEASE_KEYSTORE_BASE64 --repo "$REPO"
printf '%s' "$STORE_PASS" | gh secret set NOORZEKR_RELEASE_STORE_PASSWORD --repo "$REPO"
printf '%s' "$KEY_ALIAS" | gh secret set NOORZEKR_RELEASE_KEY_ALIAS --repo "$REPO"
printf '%s' "$KEY_PASS" | gh secret set NOORZEKR_RELEASE_KEY_PASSWORD --repo "$REPO"

SECRET_NAMES="$(gh secret list --repo "$REPO" --json name --jq '.[].name')"
for name in \
  NOORZEKR_RELEASE_KEYSTORE_BASE64 \
  NOORZEKR_RELEASE_STORE_PASSWORD \
  NOORZEKR_RELEASE_KEY_ALIAS \
  NOORZEKR_RELEASE_KEY_PASSWORD; do
  printf '%s\n' "$SECRET_NAMES" | grep -Fxq "$name" || {
    echo "Secret verification failed for $name; backup artifact was not deleted." >&2
    exit 1
  }
done

gh api --method DELETE "repos/$REPO/actions/artifacts/$ARTIFACT_ID" >/dev/null
echo "Signing identity moved to GitHub Actions secrets and the unencrypted backup artifact was deleted."
echo "No key material or passwords were printed."
