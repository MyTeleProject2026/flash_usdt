#!/usr/bin/env bash
set -euo pipefail

# Render Static Site build script.
# The service root directory should be set to "frontend".
FLUTTER_DIR="${HOME}/flutter-sdk"
if [ ! -x "${FLUTTER_DIR}/bin/flutter" ]; then
  git clone --depth 1 --branch stable https://github.com/flutter/flutter.git "${FLUTTER_DIR}"
fi

export PATH="${FLUTTER_DIR}/bin:${PATH}"
flutter config --enable-web
cd my_app
flutter pub get
flutter build web --release
