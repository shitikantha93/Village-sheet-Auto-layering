#!/bin/bash
set -e

echo "1. Creating Android App folder structure..."
mkdir -p android_app/app/src/main/java/com/village/autolayering
mkdir -p android_app/app/src/main/assets
mkdir -p android_app/app/src/main/res/values
mkdir -p .github/workflows

echo "2. Creating Gradle build files..."
cat << 'EOF' > android_app/settings.gradle
pluginManagement {
    repositories {
        google()
        mavenCentral()
        gradlePluginPortal()
    }
}
dependencyResolutionManagement {
    repositoriesMode.set(RepositoriesMode.FAIL_ON_PROJECT_REPOS)
    repositories {
        google()
        mavenCentral()
    }
}
rootProject.name = "VillageSheetAutoLayering"
include ':app'
EOF

cat << 'EOF' > android_app/build.gradle
plugins {
    id 'com.android.application' version '8.4.2' apply false
}
EOF

cat << 'EOF' > android_app/gradle.properties
org.gradle.jvmargs=-Xmx2048m -Dfile.encoding=UTF-8
android.useAndroidX=false
EOF

cat << 'EOF' > android_app/app/build.gradle
plugins {
    id 'com.android.application'
}

android {
    namespace 'com.village.autolayering'
    compileSdk 34

    defaultConfig {
        applicationId "com.village.autolayering"
        minSdk 24
        targetSdk 34
        versionCode 1
        versionName "1.0"
    }

    buildTypes {
        release {
            minifyEnabled false
        }
    }
    compileOptions {
        sourceCompatibility JavaVersion.VERSION_17
        targetCompatibility JavaVersion.VERSION_17
    }
}
EOF

echo "3. Creating AndroidManifest.xml and resources..."
cat << 'EOF' > android_app/app/src/main/AndroidManifest.xml
<?xml version="1.0" encoding="utf-8"?>
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
    <uses-permission android:name="android.permission.INTERNET" />
    <application
        android:label="Village Auto-Layer"
        android:theme="@android:style/Theme.DeviceDefault.NoActionBar"
        android:hardwareAccelerated="true">
        <activity
            android:name=".MainActivity"
            android:exported="true"
            android:configChanges="orientation|screenSize|keyboardHidden">
            <intent-filter>
                <action android:name="android.intent.action.MAIN" />
                <category android:name="android.intent.category.LAUNCHER" />
            </intent-filter>
        </activity>
    </application>
</manifest>
EOF

echo "4. Creating MainActivity.java..."
cat << 'EOF' > android_app/app/src/main/java/com/village/autolayering/MainActivity.java
package com.village.autolayering;

import android.app.Activity;
import android.content.Intent;
import android.net.Uri;
import android.os.Bundle;
import android.os.Environment;
import android.webkit.JavascriptInterface;
import android.webkit.ValueCallback;
import android.webkit.WebChromeClient;
import android.webkit.WebSettings;
import android.webkit.WebView;
import android.webkit.WebViewClient;
import android.widget.Toast;

import java.io.File;
import java.io.FileOutputStream;
import java.nio.charset.StandardCharsets;

public class MainActivity extends Activity {
    private WebView webView;
    private ValueCallback<Uri[]> filePathCallback;
    private static final int FILE_CHOOSER_REQUEST = 101;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        webView = new WebView(this);
        setContentView(webView);

        WebSettings settings = webView.getSettings();
        settings.setJavaScriptEnabled(true);
        settings.setDomStorageEnabled(true);
        settings.setAllowFileAccess(true);
        settings.setAllowContentAccess(true);

        webView.addJavascriptInterface(new AndroidBridge(), "AndroidBridge");
        webView.setWebViewClient(new WebViewClient());
        webView.setWebChromeClient(new WebChromeClient() {
            @Override
            public boolean onShowFileChooser(WebView webView, ValueCallback<Uri[]> filePathCallback, FileChooserParams fileChooserParams) {
                if (MainActivity.this.filePathCallback != null) {
                    MainActivity.this.filePathCallback.onReceiveValue(null);
                }
                MainActivity.this.filePathCallback = filePathCallback;
                Intent intent = new Intent(Intent.ACTION_GET_CONTENT);
                intent.addCategory(Intent.CATEGORY_OPENABLE);
                intent.setType("image/*");
                startActivityForResult(Intent.createChooser(intent, "Select Village Sheet"), FILE_CHOOSER_REQUEST);
                return true;
            }
        });

        webView.loadUrl("file:///android_asset/index.html");
    }

    @Override
    protected void onActivityResult(int requestCode, int resultCode, Intent data) {
        if (requestCode == FILE_CHOOSER_REQUEST && filePathCallback != null) {
            Uri[] results = null;
            if (resultCode == Activity.RESULT_OK && data != null && data.getData() != null) {
                results = new Uri[]{data.getData()};
            }
            filePathCallback.onReceiveValue(results);
            filePathCallback = null;
        }
        super.onActivityResult(requestCode, resultCode, data);
    }

    public class AndroidBridge {
        @JavascriptInterface
        public void saveDxf(String fileName, String dxfContent) {
            try {
                File dir = Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS);
                if (!dir.exists()) dir.mkdirs();
                File file = new File(dir, fileName);
                try (FileOutputStream fos = new FileOutputStream(file)) {
                    fos.write(dxfContent.getBytes(StandardCharsets.UTF_8));
                }
                runOnUiThread(() -> Toast.makeText(MainActivity.this, "Saved in Downloads: " + fileName, Toast.LENGTH_LONG).show());
            } catch (Exception e) {
                runOnUiThread(() -> Toast.makeText(MainActivity.this, "Save failed: " + e.getMessage(), Toast.LENGTH_LONG).show());
            }
        }
    }
}
EOF

echo "5. Creating Mobile UI (index.html)..."
cat << 'EOF' > android_app/app/src/main/assets/index.html
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0">
<title>Village Sheet Auto-Layering</title>
<style>
  body { font-family: sans-serif; margin: 0; background: #121212; color: #f1f1f1; }
  header { background: #1f2937; padding: 14px; text-align: center; font-size: 18px; font-weight: bold; }
  .panel { padding: 12px; display: flex; flex-direction: column; gap: 10px; }
  .btn { background: #2563eb; color: #fff; border: none; padding: 12px; border-radius: 8px; font-size: 15px; font-weight: bold; }
  .btn.green { background: #16a34a; }
  .card { background: #1e1e1e; padding: 12px; border-radius: 8px; border: 1px solid #333; }
  .row { display: flex; align-items: center; justify-content: space-between; margin: 6px 0; }
  canvas { width: 100%; background: #000; border: 1px solid #444; border-radius: 6px; }
  #status { font-size: 13px; color: #93c5fd; text-align: center; }
</style>
</head>
<body>
<header>Village Sheet Auto-Layering</header>
<div class="panel">
  <input type="file" id="fileInput" accept="image/*" style="display:none">
  <button class="btn" onclick="document.getElementById('fileInput').click()">1. Select Village Sheet (PNG/JPG)</button>

  <div class="card">
    <div class="row"><span>Line Sensitivity</span><span id="threshVal">160</span></div>
    <input type="range" id="thresh" min="60" max="240" value="160" style="width:100%" oninput="document.getElementById('threshVal').innerText=this.value; processImage();">
    <div class="row"><label><input type="checkbox" id="chkBase" checked onchange="renderLayers()"> C-SITE-BASE-VILLAGE (Red)</label></div>
    <div class="row"><label><input type="checkbox" id="chkParc" checked onchange="renderLayers()"> C-PARC-VECT-VILLAGE (Green)</label></div>
    <div class="row"><label><input type="checkbox" id="chkOrig" checked onchange="renderLayers()"> Original Sheet Background</label></div>
  </div>

  <div id="status">Koi village sheet select karein...</div>
  <canvas id="canvas"></canvas>

  <button class="btn green" onclick="exportDXF()">2. Export Layered DXF (Downloads)</button>
</div>

<script>
let origImg = null;
let edgePoints = [];
let imgW = 0, imgH = 0;

document.getElementById('fileInput').addEventListener('change', function(e) {
  const file = e.target.files[0];
  if (!file) return;
  const reader = new FileReader();
  reader.onload = function(ev) {
    const img = new Image();
    img.onload = function() {
      origImg = img;
      const maxDim = 900;
      const scale = Math.min(1, maxDim / Math.max(img.width, img.height));
      imgW = Math.round(img.width * scale);
      imgH = Math.round(img.height * scale);
      const canvas = document.getElementById('canvas');
      canvas.width = imgW;
      canvas.height = imgH;
      processImage();
    };
    img.src = ev.target.result;
  };
  reader.readAsDataURL(file);
});

function processImage() {
  if (!origImg) return;
  const off = document.createElement('canvas');
  off.width = imgW; off.height = imgH;
  const octx = off.getContext('2d');
  octx.drawImage(origImg, 0, 0, imgW, imgH);
  const data = octx.getImageData(0, 0, imgW, imgH).data;
  const t = parseInt(document.getElementById('thresh').value, 10);

  edgePoints = [];
  for (let y = 1; y < imgH - 1; y += 2) {
    let runStart = -1;
    for (let x = 1; x < imgW - 1; x++) {
      const idx = (y * imgW + x) * 4;
      const gray = 0.299 * data[idx] + 0.587 * data[idx+1] + 0.114 * data[idx+2];
      if (gray < t) {
        if (runStart === -1) runStart = x;
      } else if (runStart !== -1) {
        if (x - runStart >= 3) {
          edgePoints.push({x1: runStart, y1: y, x2: x, y2: y});
        }
        runStart = -1;
      }
    }
  }
  document.getElementById('status').innerText = "Detected vector segments: " + edgePoints.length;
  renderLayers();
}

function renderLayers() {
  if (!origImg) return;
  const canvas = document.getElementById('canvas');
  const ctx = canvas.getContext('2d');
  ctx.clearRect(0, 0, imgW, imgH);

  if (document.getElementById('chkOrig').checked) {
    ctx.globalAlpha = 0.45;
    ctx.drawImage(origImg, 0, 0, imgW, imgH);
    ctx.globalAlpha = 1.0;
  }

  if (document.getElementById('chkParc').checked) {
    ctx.strokeStyle = "#22c55e";
    ctx.lineWidth = 1;
    ctx.beginPath();
    for (const s of edgePoints) {
      ctx.moveTo(s.x1, s.y1);
      ctx.lineTo(s.x2, s.y2);
    }
    ctx.stroke();
  }

  if (document.getElementById('chkBase').checked) {
    ctx.strokeStyle = "#ef4444";
    ctx.lineWidth = 2;
    ctx.strokeRect(4, 4, imgW - 8, imgH - 8);
  }
}

function exportDXF() {
  if (!edgePoints.length) {
    alert("Pehle koi village sheet select karein.");
    return;
  }
  let dxf = "0\nSECTION\n2\nENTITIES\n";
  // Outer base boundary
  const bx1 = 0, by1 = 0, bx2 = imgW, by2 = imgH;
  const border = [[bx1,by1,bx2,by1],[bx2,by1,bx2,by2],[bx2,by2,bx1,by2],[bx1,by2,bx1,by1]];
  for (const b of border) {
    dxf += `0\nLINE\n8\nC-SITE-BASE-VILLAGE\n10\n${b[0]}\n20\n${b[1]}\n11\n${b[2]}\n21\n${b[3]}\n`;
  }
  // Plot segments
  for (const s of edgePoints) {
    dxf += `0\nLINE\n8\nC-PARC-VECT-VILLAGE\n10\n${s.x1}\n20\n${imgH - s.y1}\n11\n${s.x2}\n21\n${imgH - s.y2}\n`;
  }
  dxf += "0\nENDSEC\n0\nEOF\n";

  if (window.AndroidBridge && window.AndroidBridge.saveDxf) {
    window.AndroidBridge.saveDxf("C-CADA-MAP-VILLAGE.dxf", dxf);
  } else {
    const blob = new Blob([dxf], {type: "application/dxf"});
    const a = document.createElement("a");
    a.href = URL.createObjectURL(blob);
    a.download = "C-CADA-MAP-VILLAGE.dxf";
    a.click();
  }
}
</script>
</body>
</html>
EOF

echo "6. Creating GitHub Actions workflow to auto-build APK..."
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

echo "7. Pushing to GitHub..."
git add android_app .github
git commit -m "Add Android app and GitHub Actions APK auto-build" || echo "Nothing new to commit."
git push

echo "DONE! Ab GitHub ke 'Actions' tab mein jaa kar 2 minute baad APK download kar lein."
