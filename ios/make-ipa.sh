#!/bin/bash
# Builds an unsigned FieldCommand.ipa for SideStore / AltStore to sign.
# Run on your Mac from this folder:  ./make-ipa.sh
set -euo pipefail
cd "$(dirname "$0")"
rm -rf build Payload FieldCommand.ipa
xcodebuild -project FieldCommand.xcodeproj -target FieldCommand -configuration Release \
  -sdk iphoneos SYMROOT="$PWD/build" \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY="" \
  build | grep -E "error|warning: .*FieldCommand|BUILD" || true
APP="build/Release-iphoneos/FieldCommand.app"
[ -d "$APP" ] || { echo "Build failed, scroll up for the error."; exit 1; }
mkdir Payload && cp -R "$APP" Payload/
zip -qry FieldCommand.ipa Payload && rm -rf Payload
echo "Done: $(pwd)/FieldCommand.ipa  -> AirDrop it to your phone and open it in SideStore."
