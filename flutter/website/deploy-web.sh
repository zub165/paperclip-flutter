#!/usr/bin/env bash
# Publishes the marketing/legal pages and the paywalled Flutter web build to
# https://zub165.github.io/paperclip/ (app at /paperclip/app/).
#   ./website/deploy-web.sh                  # build web + publish everything
#   DEPLOY_WEB_APP=0 ./website/deploy-web.sh # pages/config only, keep existing /app/
set -euo pipefail

cd "$(dirname "$0")/.."
SLUG=paperclip
PAGES_REPO=${PAGES_REPO:-$HOME/Desktop/Applications/GithubAI/AI-Agent-/zub165.github.io}
DEPLOY_WEB_APP=${DEPLOY_WEB_APP:-1}
VERSION=$(sed -n 's/^version: //p' pubspec.yaml)

if [[ ! -d "$PAGES_REPO/.git" ]]; then
  echo "Pages repo not found at $PAGES_REPO (set PAGES_REPO)." >&2
  exit 1
fi

if [[ "$DEPLOY_WEB_APP" == "1" ]]; then
  flutter build web --release --base-href="/$SLUG/app/"
fi

git -C "$PAGES_REPO" pull --rebase --quiet
DEST="$PAGES_REPO/$SLUG"
mkdir -p "$DEST"
cp website/index.html website/privacy.html website/support.html website/delete.html \
   website/pay.html website/paypal-config.js website/site.css \
   website/flyer.html website/flyer.jpg "$DEST/"
cp web/favicon.png "$DEST/favicon.png"
touch "$PAGES_REPO/.nojekyll"

if [[ "$DEPLOY_WEB_APP" == "1" ]]; then
  rm -rf "$DEST/app"
  cp -R build/web "$DEST/app"
fi

cd "$PAGES_REPO"
git add .nojekyll "$SLUG"
if git diff --cached --quiet; then
  echo "Nothing changed on GitHub Pages."
else
  git commit -m "Deploy Paperclip web $VERSION" --quiet
  git push --quiet
  echo "Deployed https://zub165.github.io/$SLUG/ ($VERSION)"
fi
