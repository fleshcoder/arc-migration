#!/bin/bash
# 在「新機」執行：解壓 bundle/arc-bundle-*.tar.gz 到正確位置
#
# 行為：
#   1. 備份新機原本將被覆寫的檔案
#   2. 解壓 tar.gz 到 ~/Library/...
#
# 重要：本腳本只覆寫 tar 內含的檔案。新機透過 Arc 帳號 sync 來的
#   StorableSidebar.json / StorableFirebaseEncryptionKey.json / firestore/Arc/
#   不會被動到 — 它們不在 tar 裡。

source "$(dirname "$0")/lib.sh"

require_arc_quit

# ----- 0. 找到 tar -----
ARCHIVE=$(ls -t "${BUNDLE_DIR}"/arc-bundle-*.tar.gz 2>/dev/null | head -1 || true)
if [[ -z "${ARCHIVE:-}" ]]; then
  err "No archive found in ${BUNDLE_DIR}/. AirDrop arc-bundle-*.tar.gz from old Mac first."
fi

log "Found archive: ${ARCHIVE}"
echo "  Size:  $(du -sh "${ARCHIVE}" | cut -f1)"
echo "  Files: $(tar tzf "${ARCHIVE}" | wc -l | tr -d ' ')"
echo ""
echo "This will:"
echo "  - Back up files that are about to be overwritten"
echo "  - Extract archive over ~/Library/"
echo "  - NOT touch StorableSidebar.json / Firebase keys / firestore/Arc/ (cloud sync handles these)"
echo ""
confirm "Proceed?" || { log "Aborted."; exit 0; }

# ----- 1. 備份即將被覆蓋的檔案 -----
BACKUP_DIR="${ARC_ROOT}.backup-$(date +%Y%m%d-%H%M%S)"
log "Backing up overwritten files to: ${BACKUP_DIR}"
mkdir -p "${BACKUP_DIR}"

# 從 tar 內列出實際要覆蓋的路徑，逐一備份
while IFS= read -r entry; do
  # 略過目錄條目
  [[ "${entry}" == */ ]] && continue
  src="${HOME}/${entry}"
  if [[ -e "$src" ]]; then
    dst="${BACKUP_DIR}/${entry}"
    mkdir -p "$(dirname "$dst")"
    cp -R "$src" "$dst"
  fi
done < <(tar tzf "${ARCHIVE}")

log "Backup complete."

# ----- 2. 解壓 -----
log "Extracting archive to \$HOME..."
mkdir -p "${ARC_ROOT}/User Data"
tar xzf "${ARCHIVE}" -C "${HOME}"

echo ""
log "Done."
echo "  Backup: ${BACKUP_DIR}"
echo ""
echo "Next steps:"
echo "  1. Open Arc"
echo "  2. Some extensions may need to be re-enabled (Secure Preferences signature mismatch)"
echo "  3. Verify Spaces / Pinned Tabs sync from cloud (may take a minute)"
echo "  4. After confirming everything works, clean up:"
echo "     rm '${ARCHIVE}'"
echo "  5. After 1-2 weeks of stability, remove the backup:"
echo "     rm -rf '${BACKUP_DIR}'"
