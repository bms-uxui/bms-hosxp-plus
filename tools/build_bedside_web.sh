#!/bin/bash
# build เว็บป้ายสถานะผู้ป่วยประจำเตียง ER → โฟลเดอร์ $1 (พร้อม push ขึ้น GitHub Pages ของ repo er-bedside-display)
# คัดเฉพาะไฟล์ที่หน้าป้ายใช้ (แอปหลักมีภาพ ~270 MB ที่หน้านี้ไม่ใช้)
set -e
OUT=${1:?usage: tools/build_bedside_web.sh <out-dir>}
cd "$(dirname "$0")/.."
flutter build web --release -t lib/main_bedside.dart --base-href /er-bedside-display/ --no-wasm-dry-run
rm -rf "$OUT"; mkdir -p "$OUT"
rsync -a --exclude 'assets/assets/' --exclude 'ChatGPT_*' --exclude 'index.html' --exclude 'manifest.json' build/web/ "$OUT/"
mkdir -p "$OUT/assets/assets/images" "$OUT/assets/assets/fonts"
# ไอคอนประเภทงาน (ชุดเดียวกับแอปหลัก)
for f in med lab xray proc_cap other; do cp "build/web/assets/assets/images/er_os_$f.png" "$OUT/assets/assets/images/"; done
# รูปเตียง 3D หน้าเตียงว่าง (ชุดเดียวกับแอปหลัก)
# เตียงจาง ๆ หลังเลขเตียง (แยกจากไอคอนแอป bedboard)
cp build/web/assets/assets/images/er_bedside_bed_bg.png "$OUT/assets/assets/images/"
cp build/web/assets/assets/images/er_obs_bed.png "$OUT/assets/assets/images/"
cp build/web/assets/assets/fonts/GoogleSans.ttf build/web/assets/assets/fonts/NotoSansThai.ttf "$OUT/assets/assets/fonts/"
python3 - "$OUT/assets/FontManifest.json" <<'PY'
import json, sys
p = sys.argv[1]
keep = {'GoogleSans', 'NotoSansThai', 'MaterialIcons', 'packages/cupertino_icons/CupertinoIcons'}
json.dump([f for f in json.load(open(p)) if f['family'] in keep], open(p, 'w'))
PY
cp web_bedside/index.html web_bedside/manifest.json "$OUT/"
# ไอคอนของจอข้างเตียง แทนไอคอนแอปหลัก (icon-1024 = ต้นฉบับ ไม่ต้องขึ้นเว็บ)
rm -rf "$OUT/icons" "$OUT/favicon.png"; mkdir -p "$OUT/icons"
rsync -a --exclude 'icon-1024.png' web_bedside/icons/ "$OUT/icons/"
touch "$OUT/.nojekyll"
du -sh "$OUT"
