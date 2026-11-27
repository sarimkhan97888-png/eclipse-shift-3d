#!/data/data/com.termux/files/usr/bin/bash
# Run from the project folder in Termux after pushing it to GitHub.
set -euo pipefail

REPO="${1:-}"
if [ -z "$REPO" ]; then
  echo "Usage: ./termux/build.sh OWNER/REPOSITORY"
  exit 1
fi

pkg install -y curl jq termux-api
TOKEN="${GH_TOKEN:-}"
if [ -z "$TOKEN" ]; then
  read -rsp "GitHub Personal Access Token (repo/actions read-write): " TOKEN
  echo
fi

API="https://api.github.com/repos/$REPO/actions/workflows/build.yml/dispatches"
curl -fsS -X POST "$API" \
  -H "Accept: application/vnd.github+json" \
  -H "Authorization: Bearer $TOKEN" \
  -H "X-GitHub-Api-Version: 2022-11-28" \
  -d '{"ref":"main"}'

echo "Workflow triggered. Waiting for latest run..."
sleep 8
RUN_ID=""
for i in $(seq 1 40); do
  RUN_ID=$(curl -fsS "https://api.github.com/repos/$REPO/actions/workflows/build.yml/runs?branch=main&per_page=1" \
    -H "Authorization: Bearer $TOKEN" | jq -r '.workflow_runs[0].id // empty')
  STATUS=$(curl -fsS "https://api.github.com/repos/$REPO/actions/runs/$RUN_ID" \
    -H "Authorization: Bearer $TOKEN" | jq -r '.status // empty')
  [ "$STATUS" = "completed" ] && break
  sleep 15
done

if [ -z "$RUN_ID" ] || [ "$STATUS" != "completed" ]; then
  echo "Build is still running or run lookup failed. Check GitHub Actions."
  exit 2
fi

CONCLUSION=$(curl -fsS "https://api.github.com/repos/$REPO/actions/runs/$RUN_ID" \
  -H "Authorization: Bearer $TOKEN" | jq -r '.conclusion')
if [ "$CONCLUSION" != "success" ]; then
  echo "Build failed. Open the Actions run logs: https://github.com/$REPO/actions"
  exit 3
fi

mkdir -p /sdcard/Download
ARTIFACTS=$(curl -fsS "https://api.github.com/repos/$REPO/actions/runs/$RUN_ID/artifacts" \
  -H "Authorization: Bearer $TOKEN")
ARTIFACT_ID=$(echo "$ARTIFACTS" | jq -r '.artifacts[] | select(.name=="Eclipse-Shift-Android-APK") | .id' | head -n1)
curl -fL "https://api.github.com/repos/$REPO/actions/artifacts/$ARTIFACT_ID/zip" \
  -H "Authorization: Bearer $TOKEN" -o "$PREFIX/tmp/eclipse-shift-artifact.zip"
unzip -o "$PREFIX/tmp/eclipse-shift-artifact.zip" -d "$PREFIX/tmp/eclipse-shift-apk" >/dev/null
cp "$PREFIX/tmp/eclipse-shift-apk/EclipseShift.apk" /sdcard/Download/Unrealia.apk
echo "Saved: /sdcard/Download/Unrealia.apk"
termux-open /sdcard/Download/Unrealia.apk
