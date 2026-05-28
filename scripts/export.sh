#!/bin/bash
# 在「舊機」執行：把所有要遷移的 Arc 設定 + 擴充功能 + 個人資料打包成單一 tar.gz
#
# 產出：bundle/arc-bundle-YYYYMMDD.tar.gz
# 接著用 AirDrop / scp 傳到新機，在新機跑 import.sh

source "$(dirname "$0")/lib.sh"

require_arc_quit

mkdir -p "${BUNDLE_DIR}"

# Staging dir：內部結構鏡像 $HOME，方便 import 直接 tar xzf -C $HOME
STAGE="$(mktemp -d)"
trap 'rm -rf "$STAGE"' EXIT

STAGE_ARC="${STAGE}/Library/Application Support/Arc"
STAGE_PREFS="${STAGE}/Library/Preferences"
mkdir -p "${STAGE_ARC}/User Data" "${STAGE_PREFS}"

# ----- 1. Arc plist（~/Library/Preferences/） -----
log "Staging Arc plist..."
safe_cp "${ARC_PLIST}" "${STAGE_PREFS}/$(basename "${ARC_PLIST}")"

# ----- 2. Arc 原生設定（${ARC_ROOT}/） -----
log "Staging Arc native settings..."
for f in "${ARC_NATIVE_FILES[@]}"; do
  safe_cp "${ARC_ROOT}/${f}" "${STAGE_ARC}/${f}"
done

# ----- 3. Chromium 全域（${ARC_USER_DATA}/） -----
log "Staging User Data global files..."
for f in "${USER_DATA_GLOBAL_FILES[@]}"; do
  safe_cp "${ARC_USER_DATA}/${f}" "${STAGE_ARC}/User Data/${f}"
done

# ----- 4. 每個 Profile 內的檔案與目錄 -----
log "Staging per-profile data..."
for profile in "${PROFILES[@]}"; do
  dest="${STAGE_ARC}/User Data/${profile}"
  mkdir -p "$dest"

  for f in "${PROFILE_FILES[@]}"; do
    safe_cp "${ARC_USER_DATA}/${profile}/${f}" "${dest}/${f}"
  done

  for d in "${PROFILE_DIRS[@]}"; do
    safe_cp "${ARC_USER_DATA}/${profile}/${d}" "${dest}/${d}"
  done
done

# ----- 5. 打包 -----
DATE=$(date +%Y%m%d)
ARCHIVE="${BUNDLE_DIR}/arc-bundle-${DATE}.tar.gz"
log "Creating archive: ${ARCHIVE}"
tar czf "${ARCHIVE}" -C "${STAGE}" Library

echo ""
log "Done."
echo "  Archive: ${ARCHIVE}"
echo "  Size:    $(du -sh "${ARCHIVE}" | cut -f1)"
echo "  Files:   $(tar tzf "${ARCHIVE}" | wc -l | tr -d ' ')"
echo ""
echo "Next steps:"
echo "  1. AirDrop ${ARCHIVE} to the new Mac"
echo "  2. On the new Mac, place it under bundle/ and run: ./scripts/import.sh"
