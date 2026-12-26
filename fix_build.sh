#!/bin/bash
set -e

echo "1. Updating .github/workflows/build-apk.yml..."
mkdir -p .github/workflows
cat << 'EOF' > .github/workflows/build-apk.yml
name: Build Android APK

on:
  push:
    branches: [ main ]
  workflow_dispatch:

jobs:
  build:
    runs-on: ubuntu-latest
    steps:
      - name: Checkout code
        uses: actions/checkout@v4
        with:
          ref: main
          fetch-depth: 0

      - name: Set up JDK 17
        uses: actions/setup-java@v4
        with:
          java-version: '17'
          distribution: 'temurin'

      - name: Setup Gradle
        uses: gradle/actions/setup-gradle@v4
        with:
          gradle-version: '8.7'

      - name: Build Debug APK
        working-directory: ./android_app
        run: gradle assembleDebug

      - name: Upload APK Artifact
        uses: actions/upload-artifact@v4
        with:
          name: Village-Auto-Layer-APK
          path: android_app/app/build/outputs/apk/debug/app-debug.apk
EOF

echo "2. Pushing fresh commit to GitHub..."
git add .github/workflows/build-apk.yml
git commit -m "Fix checkout ref for APK build" || git commit --allow-empty -m "Trigger fresh APK build"
git push origin main

echo "DONE! Ab GitHub Actions tab mein naya build run check karein."
