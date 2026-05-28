# arc-migration

Arc 瀏覽器設定遷移工具。本 repo 只管腳本，**任何個人資料都不進 git** — 全部打包進單一 tar.gz，靠 AirDrop / scp 在裝置間傳輸。

## 範圍

**會打包進 tar.gz**：
- Arc 原生設定：自訂快捷鍵 (`StorableKeyBindings.json`)、Link Routing 規則 (`StorableLinkRouting.json`)
- Arc UI 偏好：`company.thebrowser.Browser.plist`
- 每個 Profile 的 `Preferences`、`Secure Preferences`、`Web Data`（自動填入）、`Favicons`
- 擴充功能：`Extensions/` 本體 + `Local Extension Settings/` 等執行設定
- 全域 `Local State`（Profile 對應）

**不會處理**（由 Arc 雲端 sync 自動同步）：
- Spaces / Folders / Pinned Tabs / Boosts / Easels

**明確排除**：
- `Login Data`（密碼）— 用 1Password / iCloud Keychain 管理較安全
- `Cookies` / `Extension Cookies`（session token，搬移會觸發網站安全警報）
- `History` / `Cache` / `IndexedDB` / `Service Worker` / `Sessions`（純狀態）

## 目錄結構

```
arc-migration/
├── scripts/
│   ├── lib.sh             # 共用：路徑、Profile 清單、要打包的檔案清單
│   ├── export.sh          # 舊機：打包成 bundle/arc-bundle-YYYYMMDD.tar.gz
│   └── import.sh          # 新機：解壓 + 自動備份
├── bundle/                # gitignored — tar.gz 存放處
└── README.md
```

## 使用流程

### 舊機（匯出）

```bash
# 1. 完全關閉 Arc（Cmd+Q，不是只關視窗）
# 2. clone 本 repo（如果還沒 clone）
git clone <your-private-repo-url> ~/projects/arc-migration

# 3. 執行 export
cd ~/projects/arc-migration
./scripts/export.sh

# 4. AirDrop bundle/arc-bundle-YYYYMMDD.tar.gz 到新機
```

### 新機（匯入）

```bash
# 1. 完全關閉 Arc（Cmd+Q）
# 2. clone 本 repo
git clone <your-private-repo-url> ~/projects/arc-migration

# 3. 把 AirDrop 收到的 tar.gz 放進 bundle/
mkdir -p ~/projects/arc-migration/bundle
mv ~/Downloads/arc-bundle-*.tar.gz ~/projects/arc-migration/bundle/

# 4. 執行 import
cd ~/projects/arc-migration
./scripts/import.sh
```

### 完成驗證

開 Arc 後檢查：

1. **Spaces / Pinned Tabs** — 等 Arc 雲端 sync 完成（通常 30 秒以內）
2. **擴充功能** — 部分可能需要手動 re-enable（Secure Preferences 簽章在不同 Mac 失效）
3. **自訂快捷鍵 / Link Routing** — 應該直接生效
4. **自動填入** — 開 `arc://settings/autofill` 確認

確認穩定後（建議 1-2 週）清理：

```bash
rm -rf ~/Library/Application\ Support/Arc.backup-*
rm ~/projects/arc-migration/bundle/arc-bundle-*.tar.gz
```

## 設計考量

### 為什麼不用 git 管設定？

1. **大部分檔案是 binary（SQLite、LevelDB、binary plist）** — git diff 看不懂，history 膨脹快
2. **含 OAuth token 等 bearer credentials** — 即使 private repo 也不該擴大攻擊面
3. **單向遷移不需要版本歷史** — 失敗時用 `Arc.backup-<timestamp>` 復原即可
4. **未來再遷移時直接 re-run export** — 不需要追蹤每次設定變動

### 為什麼不覆蓋整個 Arc 目錄？

新機透過 Arc 帳號雲端同步來的：
- `StorableSidebar.json`（Spaces 結構）
- `StorableFirebaseEncryptionKey.json`
- `firestore/Arc/`

這些是新機的 sync 狀態，**不能被舊機資料覆蓋**，否則同步會混亂。所以 tar 只含白名單檔案，import 時用 `tar xzf` 直接覆寫對應路徑，不會動到 sync 相關檔案。

## 注意事項

1. **執行任何腳本前完全關閉 Arc**（Cmd+Q，確認 dock 圖示消失）
2. **import.sh 會自動備份**到 `~/Library/Application Support/Arc.backup-<timestamp>`
3. **tar.gz 不要進 git** — 已在 `.gitignore`
4. **不要用 iCloud Drive / Dropbox 同步整個 Arc 目錄** — SQLite 不能多端並發寫入
5. **擴充功能授權**：`Secure Preferences` 用舊機 Keychain 簽名，新機簽章會失效，部分擴充功能需手動 re-enable
