#!/usr/bin/env bash
# Create a new Android app from this template.
#
#   scripts/new-app.sh <repo-slug> "<App Name>" <package.id> [--private] [--no-github]
#   e.g. scripts/new-app.sh thermal-fusion "Thermal Fusion" com.mohit.thermal
#
# Does:
#   1. copies the template to ../<repo-slug> (no git history), renames package/app name
#   2. creates a signing key in ~/.config/<repo-slug>/release.p12 (+ release.pass), reused if present
#   3. git init, creates the GitHub repo (public by default), sets ANDROID_KEYSTORE_B64/PASS secrets, pushes
# The first push to main makes CI publish release build-1; installed apps then self-update.
set -euo pipefail

usage() { sed -n '2,12p' "$0"; exit 1; }
[ $# -ge 3 ] || usage
SLUG=$1; NAME=$2; PKG=$3; shift 3
VIS=--public; GITHUB=1
for a in "$@"; do
  case $a in --private) VIS=--private ;; --no-github) GITHUB=0 ;; *) usage ;; esac
done
[[ $SLUG =~ ^[a-z0-9][a-z0-9-]*$ ]] || { echo "slug must be lowercase-dashes: $SLUG"; exit 1; }
[[ $PKG =~ ^[a-z][a-z0-9_]*(\.[a-z][a-z0-9_]*)+$ ]] || { echo "bad package id: $PKG"; exit 1; }

TPL=$(cd "$(dirname "$0")/.." && pwd)
DEST=$(dirname "$TPL")/$SLUG
[ -e "$DEST" ] && { echo "$DEST already exists"; exit 1; }
OWNER=$(gh api user -q .login 2>/dev/null || echo MohitBurkule)

echo "==> Copying template to $DEST"
mkdir -p "$DEST"
tar -C "$TPL" --exclude=.git --exclude='*/build' --exclude='.gradle' --exclude='scripts/new-app.sh' -cf - . | tar -C "$DEST" -xf -
cd "$DEST"

echo "==> Renaming com.mohit.template -> $PKG, 'Template App' -> '$NAME'"
SRC=android/app/src/main/java
NEWDIR=$SRC/$(echo "$PKG" | tr . /)
mkdir -p "$(dirname "$NEWDIR")"
mv $SRC/com/mohit/template "$NEWDIR.tmp" && rm -rf $SRC/com/mohit 2>/dev/null || true
mkdir -p "$(dirname "$NEWDIR")" && mv "$NEWDIR.tmp" "$NEWDIR"
find android -type f \( -name '*.kt' -o -name '*.kts' -o -name '*.xml' \) -print0 |
  xargs -0 sed -i -e "s/com\.mohit\.template/$PKG/g" -e "s/Template App/$NAME/g" \
                  -e "s#MohitBurkule/android-app-template#$OWNER/$SLUG#g"
sed -i "s/rootProject.name = \"TemplateApp\"/rootProject.name = \"$(echo "$NAME" | tr -d ' ')\"/" android/settings.gradle.kts
cat > README.md <<EOF
# $NAME

Android app (Kotlin + Jetpack Compose). Every push to \`main\` builds a signed APK and publishes
release \`build-N\`; the installed app updates itself from the latest release.

**Install:** open the newest APK from [Releases](https://github.com/$OWNER/$SLUG/releases/latest) on the phone.

Created from [android-app-template](https://github.com/$OWNER/android-app-template).
EOF

echo "==> Signing key"
KDIR=~/.config/$SLUG
if [ -f "$KDIR/release.p12" ]; then
  echo "    reusing $KDIR/release.p12"
else
  mkdir -p "$KDIR" && chmod 700 "$KDIR"
  openssl rand -hex 16 > "$KDIR/release.pass" && chmod 600 "$KDIR/release.pass"
  TMP=$(mktemp -d)
  openssl req -x509 -newkey rsa:4096 -nodes -days 36500 -subj "/CN=$NAME/O=$OWNER" \
    -keyout "$TMP/key.pem" -out "$KDIR/cert.pem" 2>/dev/null
  # 3DES/SHA1 PKCS12 is readable by every apksigner/JDK version
  openssl pkcs12 -export -name release -inkey "$TMP/key.pem" -in "$KDIR/cert.pem" \
    -keypbe PBE-SHA1-3DES -certpbe PBE-SHA1-3DES -macalg sha1 \
    -passout file:"$KDIR/release.pass" -out "$KDIR/release.p12"
  rm -rf "$TMP"; chmod 600 "$KDIR/release.p12"
  echo "    created $KDIR/release.p12 — BACK THIS UP: losing it means users must reinstall"
fi

git init -q -b main
# use the template checkout's identity if git has no global one
git config user.name >/dev/null || git config user.name "$(git -C "$TPL" config user.name || echo "$OWNER")"
git config user.email >/dev/null || git config user.email "$(git -C "$TPL" config user.email || echo "$OWNER@users.noreply.github.com")"
git add -A && git commit -qm "Initial commit from android-app-template"

if [ $GITHUB = 1 ]; then
  echo "==> Creating github.com/$OWNER/$SLUG ($VIS)"
  gh repo create "$OWNER/$SLUG" $VIS --source . --remote origin --description "$NAME — Android app"
  base64 -w0 "$KDIR/release.p12" | gh secret set ANDROID_KEYSTORE_B64 -R "$OWNER/$SLUG"
  gh secret set ANDROID_KEYSTORE_PASS -R "$OWNER/$SLUG" < "$KDIR/release.pass"
  git push -q -u origin main
  echo "==> Pushed. CI will publish build-1: https://github.com/$OWNER/$SLUG/actions"
fi
echo "Done: $DEST"
