#!/usr/bin/env bash
# Copyright (C) 2026 Ameen Ali (Sumer OS)
# Licensed under the GNU Affero General Public License v3.0
#
# generate-ext-index.sh — يولّد extensions-index.json من ملفات meta/ext/
# الاستخدام: ./generate-ext-index.sh
# الناتج:   extensions-index.json

set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
META_DIR="${SCRIPT_DIR}/meta/ext"
INDEX_FILE="${SCRIPT_DIR}/extensions-index.json"
GITHUB_USER="enki-core"
REPO_NAME="sumer-packages"
RELEASE_TAG="packages"

SUMER_OS_DIR="$HOME/Desktop/Sumer-OS"

# ── التحقق من وجود مجلد meta/ext ─────────────────────────────────────────────
if [[ ! -d "$META_DIR" ]]; then
    echo "❌ مجلد meta/ext/ غير موجود."
    echo "   شغّل build.sh في أي إضافة أولاً لتوليد ملفات meta."
    exit 1
fi

META_FILES=( "${META_DIR}"/*.json )
if [[ ! -f "${META_FILES[0]}" ]]; then
    echo "❌ لا توجد ملفات في meta/ext/ — شغّل build.sh في إضافة أولاً."
    exit 1
fi

COUNT=${#META_FILES[@]}
UPDATED_AT=$(date -u +%Y-%m-%dT%H:%M:%SZ)

echo "══════════════════════════════════════════"
echo "  📋 توليد extensions-index.json من ${COUNT} إضافة"
echo "══════════════════════════════════════════"

# ── بداية كتابة extensions-index.json ─────────────────────────────────────────
cat > "$INDEX_FILE" << HEADER
{
  "schema_version": "1",
  "updated_at": "${UPDATED_AT}",
  "extensions": [
HEADER

FIRST=true
for META_FILE in "${META_DIR}"/*.json; do
    PKG_ID=$(python3      -c "import json; d=json.load(open('${META_FILE}')); print(d['id'])")
    PKG_VER=$(python3     -c "import json; d=json.load(open('${META_FILE}')); print(d['version'])")
    PKG_TYPE=$(python3    -c "import json; d=json.load(open('${META_FILE}')); print(d.get('type', 'widget'))")
    PKG_SIZE=$(python3    -c "import json; d=json.load(open('${META_FILE}')); print(d['size_bytes'])")
    PKG_SHA=$(python3     -c "import json; d=json.load(open('${META_FILE}')); print(d['sha256'])")
    PKG_FILE=$(python3    -c "import json; d=json.load(open('${META_FILE}')); print(d['filename'])")

    # قراءة البيانات التفصيلية من dub.json في مشروع sumer-os
    DUB_JSON=""
    while IFS= read -r -d '' f; do
        FILE_ID=$(python3 -c "import json; d=json.load(open('${f}')); print(d.get('id',''))" 2>/dev/null || echo "")
        if [[ "$FILE_ID" == "$PKG_ID" ]]; then
            DUB_JSON="$f"
            break
        fi
    done < <(find "${SUMER_OS_DIR}/programs" -name "dub.json" -print0 2>/dev/null)

    # قراءة الاسم والأيقونة والوصف من dub.json
    if [[ -n "$DUB_JSON" && -f "$DUB_JSON" ]]; then
        PKG_ICON=$(python3 -c "import json; d=json.load(open('${DUB_JSON}')); print(d.get('icon','🔌'))")
        PKG_DESC=$(python3 -c "import json; d=json.load(open('${DUB_JSON}')); print(d.get('description','إضافة سومر OS'))")
    else
        PKG_ICON="🔌"
        PKG_DESC="إضافة سومر OS"
    fi

    DOWNLOAD_URL="https://sumer-pkg.rvlb.org/extensions/${PKG_ID}/${PKG_FILE}"

    # إضافة الفاصلة بين العناصر
    if [[ "$FIRST" == "true" ]]; then
        FIRST=false
    else
        printf '    ,\n' >> "$INDEX_FILE"
    fi

    cat >> "$INDEX_FILE" << ENTRY
    {
      "id": "${PKG_ID}",
      "name": "${PKG_ID}",
      "version": "${PKG_VER}",
      "type": "${PKG_TYPE}",
      "icon": "${PKG_ICON}",
      "description": "${PKG_DESC}",
      "author": "Sumer OS Team",
      "size_bytes": ${PKG_SIZE},
      "sha256": "${PKG_SHA}",
      "download_url": "${DOWNLOAD_URL}"
    }
ENTRY

    echo "  ✅ ${PKG_ICON} ${PKG_ID} (${PKG_VER}) [${PKG_TYPE}]"
done

# ── إغلاق JSON ────────────────────────────────────────────────────────────────
cat >> "$INDEX_FILE" << FOOTER
  ]
}
FOOTER

echo ""
echo "══════════════════════════════════════════"
echo "  ✅ extensions-index.json جاهز! (${COUNT} إضافة)"
echo "  📁 ${INDEX_FILE}"
echo "══════════════════════════════════════════"
