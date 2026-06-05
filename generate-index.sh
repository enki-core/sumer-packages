#!/usr/bin/env bash
# Copyright (C) 2026 Ameen Ali (Sumer OS)
# Licensed under the GNU Affero General Public License v3.0
#
# generate-index.sh — يولّد index.json من ملفات meta/
# الاستخدام: ./generate-index.sh
# الناتج:   index.json  (ارفعه على GitHub في الـ main branch)

set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
META_DIR="${SCRIPT_DIR}/meta"
INDEX_FILE="${SCRIPT_DIR}/index.json"
GITHUB_USER="enki-core"
REPO_NAME="sumer-packages"
RELEASE_TAG="packages"

# ── بيانات إضافية (الاسم + المؤلف) يُقرأ من dub.json في sumer-os ───────────
# المسار الافتراضي لمشروع sumer-os (يمكن تعديله)
SUMER_OS_DIR="$HOME/Desktop/Sumer-OS"

# ── التحقق من وجود ملفات meta ────────────────────────────────────────────────
if [[ ! -d "$META_DIR" ]]; then
    echo "❌ مجلد meta/ غير موجود."
    echo "   شغّل build.sh في أي برنامج أولاً لتوليد ملفات meta."
    exit 1
fi

META_FILES=( "${META_DIR}"/*.json )
if [[ ! -f "${META_FILES[0]}" ]]; then
    echo "❌ لا توجد ملفات في meta/ — شغّل build.sh أولاً."
    exit 1
fi

COUNT=${#META_FILES[@]}
UPDATED_AT=$(date -u +%Y-%m-%dT%H:%M:%SZ)

echo "══════════════════════════════════════════"
echo "  📋 توليد index.json من ${COUNT} حزمة"
echo "══════════════════════════════════════════"

# ── بداية كتابة index.json ────────────────────────────────────────────────────
cat > "$INDEX_FILE" << HEADER
{
  "schema_version": "1",
  "updated_at": "${UPDATED_AT}",
  "packages": [
HEADER

FIRST=true
for META_FILE in "${META_DIR}"/*.json; do
    # قراءة بيانات الحزمة من meta JSON
    PKG_ID=$(python3      -c "import json; d=json.load(open('${META_FILE}')); print(d['id'])")
    PKG_VER=$(python3     -c "import json; d=json.load(open('${META_FILE}')); print(d['version'])")
    PKG_SIZE=$(python3    -c "import json; d=json.load(open('${META_FILE}')); print(d['size_bytes'])")
    PKG_SHA=$(python3     -c "import json; d=json.load(open('${META_FILE}')); print(d['sha256'])")
    PKG_FILE=$(python3    -c "import json; d=json.load(open('${META_FILE}')); print(d['filename'])")

    # قراءة البيانات التفصيلية من dub.json في مشروع sumer-os
    DUB_JSON=""
    # البحث في كل مجلدات programs/ عن dub.json صاحب نفس الـ id
    while IFS= read -r -d '' f; do
        FILE_ID=$(python3 -c "import json; d=json.load(open('${f}')); print(d.get('id',''))" 2>/dev/null || echo "")
        if [[ "$FILE_ID" == "$PKG_ID" ]]; then
            DUB_JSON="$f"
            break
        fi
    done < <(find "${SUMER_OS_DIR}/programs" -name "dub.json" -print0 2>/dev/null)

    # قراءة الاسم والأيقونة والوصف من dub.json
    if [[ -n "$DUB_JSON" && -f "$DUB_JSON" ]]; then
        PKG_ICON=$(python3 -c "import json; d=json.load(open('${DUB_JSON}')); print(d.get('icon','📦'))")
        PKG_DESC=$(python3 -c "import json; d=json.load(open('${DUB_JSON}')); print(d.get('description','برنامج سومر OS'))")
    else
        PKG_ICON="📦"
        PKG_DESC="برنامج سومر OS"
    fi

    DOWNLOAD_URL="https://sumer-pkg.rvlb.org/packages/${PKG_ID}/${PKG_FILE}"

    # إضافة الفاصلة بين العناصر
    if [[ "$FIRST" == "true" ]]; then
        FIRST=false
    else
        printf '    ,\n' >> "$INDEX_FILE"
    fi

    cat >> "$INDEX_FILE" << ENTRY
    {
      "id": "${PKG_ID}",
      "version": "${PKG_VER}",
      "icon": "${PKG_ICON}",
      "description": "${PKG_DESC}",
      "author": "Sumer OS Team",
      "size_bytes": ${PKG_SIZE},
      "sha256": "${PKG_SHA}",
      "download_url": "${DOWNLOAD_URL}",
      "is_sumer": true
    }
ENTRY

    echo "  ✅ ${PKG_ICON} ${PKG_ID} (${PKG_VER})"
done

# ── إغلاق JSON ────────────────────────────────────────────────────────────────
cat >> "$INDEX_FILE" << FOOTER
  ]
}
FOOTER

echo ""
echo "══════════════════════════════════════════"
echo "  ✅ index.json جاهز! (${COUNT} حزمة)"
echo "  📁 ${INDEX_FILE}"
echo "══════════════════════════════════════════"
echo ""
echo "الخطوة التالية — للرفع على GitHub:"
echo "  1. افتح مجلد 'sumer-packages' في VS Code وارفع كامل المجلد بضغطة زر واحدة (Git Commit & Push)"
echo "  2. ستكون جميع حزم .spk وفهرس الحزم متاحة للتحميل فوراً على مستودعك."
echo "  3. شغّل: dub sync  لتحديث الكاش محلياً والتحقق من الاتصال."
