#!/bin/bash
# No API keys needed at build time — they all live server-side.
#
# ── One-time setup ────────────────────────────────────────────────────────────
# 1. Fill in lib/firebase_options.dart with your Firebase project values.
#    Get them from: Firebase Console → Project settings → Your apps → Web app
#
# 2. Store the Groq key in Firebase Secret Manager (never leaves the server):
#      cd functions && npm install
#      firebase functions:secrets:set GROQ_API_KEY
#      firebase deploy --only functions
#
# ── Daily use ─────────────────────────────────────────────────────────────────
# Run:   ./scripts/inject_key.sh
# Build: ./scripts/inject_key.sh build

case "${1:-run}" in
  build)
    flutter build web
    ;;
  *)
    flutter run -d chrome
    ;;
esac
