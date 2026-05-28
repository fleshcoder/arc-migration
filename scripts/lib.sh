#!/bin/bash
# 共用設定：路徑、Profile 清單、要打包的檔案清單
# 由 export.sh / import.sh source

set -euo pipefail

# ===== 路徑 =====
ARC_ROOT="${HOME}/Library/Application Support/Arc"
ARC_USER_DATA="${ARC_ROOT}/User Data"
ARC_PLIST="${HOME}/Library/Preferences/company.thebrowser.Browser.plist"

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BUNDLE_DIR="${REPO_ROOT}/bundle"

# ===== Profile 列表 =====
# Default = "Your Arc"（主要 Profile）
# Profile 1 = "wrok"
# Profile 2 = __ARC_SYSTEM_PROFILE（Arc 內部系統 Profile）
PROFILES=("Default" "Profile 1" "Profile 2")

# ===== 要打包的內容 =====
# 路徑 1：${ARC_ROOT}/<file>
ARC_NATIVE_FILES=(
  "StorableKeyBindings.json"
  "StorableLinkRouting.json"
)

# 路徑 2：${ARC_USER_DATA}/<file>
USER_DATA_GLOBAL_FILES=(
  "Local State"
)

# 路徑 3：${ARC_USER_DATA}/<Profile>/<file>
PROFILE_FILES=(
  "Preferences"
  "Secure Preferences"
  "Web Data"
  "Favicons"
  "BookmarkMergedSurfaceOrdering"
  # 注意：Arc 不用 Chromium 書籤系統，所有「書籤」都在 StorableSidebar.json
  # 由 Arc 雲端 sync，故此處不含 Bookmarks
)

# 路徑 4：${ARC_USER_DATA}/<Profile>/<dir>
PROFILE_DIRS=(
  "Extensions"
  "Local Extension Settings"
  "Sync Extension Settings"
  "Extension Rules"
  "Extension Scripts"
  "Extension State"
)

# 路徑 5：${ARC_PLIST}
# （獨立處理，因為它在 ~/Library/Preferences/ 不在 ~/Library/Application Support/Arc/）

# ===== 不打包的（由 Arc 雲端 sync 自己處理） =====
# - StorableSidebar.json（Spaces / Folders / Pinned Tabs）
# - StorableFirebaseEncryptionKey.json
# - firestore/Arc/
# - StorableHome / StorableLiveData / StorableArchive / StorableAuthState ...
#
# ===== 明確排除（隱私 / 狀態類） =====
# - Login Data（密碼）
# - Cookies / Extension Cookies（session token）
# - History / Sessions / Top Sites
# - Cache / Service Worker / IndexedDB / Local Storage / Session Storage

# ===== Helpers =====
log() { echo "==> $*"; }
warn() { echo "WARN: $*" >&2; }
err() { echo "ERROR: $*" >&2; exit 1; }

require_arc_quit() {
  if pgrep -x "Arc" >/dev/null 2>&1; then
    err "Arc is running. Please quit Arc completely (Cmd+Q) and re-run."
  fi
}

confirm() {
  local prompt="${1:-Continue?} [y/N] "
  read -r -p "$prompt" reply
  [[ "$reply" =~ ^[Yy]$ ]]
}

# 安全 copy：來源不存在不報錯，只警告
safe_cp() {
  local src="$1" dst="$2"
  if [[ -e "$src" ]]; then
    cp -R "$src" "$dst"
  else
    warn "Skipped (not found): $src"
  fi
}
