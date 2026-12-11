#!/usr/bin/env bash
# flutter create が作った android/・web/ を、このアプリ用に調整する
#  - アプリ名「ちかトク」、アイコン、起動直後の画面（スプラッシュ）の色
#  - Web版の読み込み中にもスプラッシュを表示
set -euo pipefail
cd "$(dirname "$0")/.."

# ── Android ──
M=android/app/src/main/AndroidManifest.xml
sed -i -E 's/android:label="[^"]*"/android:label="ちかトク"/' "$M"
G=android/app/build.gradle.kts
[ -f "$G" ] || G=android/app/build.gradle
sed -i -E 's/minSdk *= *flutter\.minSdkVersion/minSdk = 24/; s/minSdkVersion +flutter\.minSdkVersion/minSdkVersion 24/' "$G"
for d in tool/icons/android/mipmap-*; do
  cp "$d/ic_launcher.png" "android/app/src/main/res/$(basename "$d")/ic_launcher.png"
done
RES=android/app/src/main/res
LB='<?xml version="1.0" encoding="utf-8"?>
<layer-list xmlns:android="http://schemas.android.com/apk/res/android">
    <item><shape><solid android:color="#FF0E9F6E"/></shape></item>
    <item><bitmap android:gravity="center" android:src="@mipmap/ic_launcher"/></item>
</layer-list>'
for f in "$RES/drawable/launch_background.xml" "$RES/drawable-v21/launch_background.xml"; do
  [ -d "$(dirname "$f")" ] && printf '%s\n' "$LB" > "$f"
done
mkdir -p "$RES/values-v31"
cat > "$RES/values-v31/styles.xml" <<'XML'
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <style name="LaunchTheme" parent="@android:style/Theme.Light.NoTitleBar">
        <item name="android:windowBackground">@drawable/launch_background</item>
        <item name="android:windowSplashScreenBackground">#FF0E9F6E</item>
        <item name="android:windowSplashScreenAnimatedIcon">@mipmap/ic_launcher</item>
    </style>
    <style name="NormalTheme" parent="@android:style/Theme.Light.NoTitleBar">
        <item name="android:windowBackground">?android:colorBackground</item>
    </style>
</resources>
XML

# ── Web ──
W=web/index.html
python3 - "$W" <<'PY'
import sys, re
p = sys.argv[1]
s = open(p, encoding='utf-8').read()
s = re.sub(r'<title>.*?</title>', '<title>ちかトク（モック）</title>', s, flags=re.S)
s = re.sub(r'<meta name="apple-mobile-web-app-title" content="[^"]*">', '<meta name="apple-mobile-web-app-title" content="ちかトク">', s)
s = s.replace('<meta name="description" content="A new Flutter project.">', '<meta name="description" content="値下げ通知アプリ ちかトク のモック（架空データ）">')
if 'id="splash"' not in s:
    splash = '''
  <style>
    html,body{margin:0;background:#0E9F6E}
    #splash{position:fixed;inset:0;z-index:9999;display:flex;flex-direction:column;align-items:center;justify-content:center;background:#0E9F6E;color:#fff;font-family:system-ui,sans-serif;transition:opacity .4s}
    #splash img{width:108px;height:108px;border-radius:26px;box-shadow:0 8px 24px #0003;animation:pop .7s cubic-bezier(.2,1.6,.4,1) both}
    #splash b{font-size:30px;letter-spacing:4px;margin-top:20px}
    #splash small{opacity:.8;margin-top:6px}
    @keyframes pop{from{transform:scale(.4);opacity:0}}
  </style>
  <div id="splash"><img src="icons/Icon-192.png" alt=""><b>ちかトク</b><small>近くのお店の値下げが、いちばんに届く</small></div>
  <script>
    window.addEventListener('flutter-first-frame', function () {
      var e = document.getElementById('splash');
      if (e) { e.style.opacity = '0'; setTimeout(function () { e.remove(); }, 450); }
    });
  </script>
'''
    s = s.replace('<body>', '<body>' + splash, 1)
open(p, 'w', encoding='utf-8').write(s)
PY
echo "patched"
