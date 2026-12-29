#!/usr/bin/env bash
# Build Flutter web di Vercel. Butuh variabel API_URL, mis. https://nama-backend.vercel.app/api
set -euo pipefail

if [ -z "${API_URL:-}" ]; then
  echo "API_URL belum diisi di Environment Variables Vercel." >&2
  exit 1
fi

FLUTTER_VERSION=3.44.6
git clone --depth 1 --branch "$FLUTTER_VERSION" https://github.com/flutter/flutter.git /tmp/flutter
git config --global --add safe.directory /tmp/flutter
export PATH="/tmp/flutter/bin:$PATH"

flutter config --no-analytics
flutter pub get
flutter build web --release --dart-define=API_URL="$API_URL"
