# HANDOFF — JD2-Logbook

> 交接文件（固定檔名滾動式）。前一版：`docs/handoff-archive/HANDOFF_2026-11-14.md`（再前：`HANDOFF_2026-11-08.md`）。

## 交接時間
2026-12-14（產生方式：/handoff skill，session JD2-lb_CC01）

## 目前狀態
- **里程碑**：線上 **v1.4（5）** iOS＋macOS。**v1.5 開發中**（未排程送審）：評分邀請、macOS 工具列固定、潛水編號＋里程碑慶祝＋自動編號設定、列表卡片 #N、新增頁灰字提示。細節 `CHANGELOG.md` [Unreleased]；送審前待辦 `docs/SUBMISSION_CHECK_NEXT.md` 最上段。
- **git**：v1.5 程式 `f777124`、`21d64f8`、`f415cba`；本交接＋CHANGELOG＋送審檢查為最後一筆文件提交（PM 12-14「補 CHANGELOG，然後推送」）。推送狀態以 `git log origin/main..HEAD` 為準。
- **測試**：`run_tests.sh logbook` **285／0／1**（12-14，唯一 skip＝StoreKit 價格測試）。
- **共用層**：DiveKit **v9.21.0**、DiveImportKit **v0.10.0**（12-14 `describe --tags` 核對，與 `CLAUDE.md` 一致）。
- **版號**：產物仍 1.4（5）；v1.5 送審時改 1.5（6）。
- **裝機**：
  - PM iPhone 16（`00008140-000128310C22801C`）：12-13 版 Debug，資料已還原 1.4 備份（70 筆，hash 讀回相符）。**未含 12-14 灰字提示修改**——要驗 12-14 項目須重裝。
  - PM Mac：`~/Applications/JoyDive² Dev.app`＝12-14 最新 build（含所有灰字提示）；Mac 資料是 PM 正式資料（已被 Dev 版遷移成 V1_5、有編號）。
  - 備份：`~/Desktop/JD2-Logbook-backup-20261213/`（iPhone 與 Mac 的 1.4 原始資料）。

## 進行中的決策（尚未定案）
- **留空／匯入／改回水肺依日期位置帶號**：12-13 由 PM 例子推論（取代 12-12 (b)「最大號＋1」），已告知 PM、未得明確同意。若 PM 要回到「最大號＋1」：改 `DiveNumbering.assignMissing`、`suggestedNumber`，測試 `testPMExampleOlderNewDiveTakesPositionAndPushesLater`、`testImportBatchInterleavedKeepsOrder`。
- 編輯時清空潛水時間那一刻，出水時間顯示等於入水時間（存不進去）——是否改顯示「–」，PM 未回覆。
- What's New v1.5 是否寫潛水編號／評分邀請；P23／A19 措辭；iOS 英文關鍵字——都在 `SUBMISSION_CHECK_NEXT.md` 最上段。

## 下一步（按順序）
1. 推送後回報家族總指揮 JD2-Fami_03（commit 範圍、285/0/1、未驗證項）。
2. PM 真機重驗（`SUBMISSION_CHECK_NEXT.md`「潛水編號＋自動編號設定：PM 真機重驗」列）；iPhone 要驗 12-14 項目前先重裝最新 build（`xcrun devicectl device install app`），**重裝不會動資料**。
3. 補驗：大於後一筆的擋存提示框、灰字號碼隨入水時間更新（模擬器可做）；iPhone SE 版面。
4. v1.5 新字串補其餘 15 語草稿（`needs_review`，PM 審）。
5. 送審前：版號 1.5（6）、What's New 定稿、iOS 關鍵字。

## 陷阱提醒（精簡；細節與真實案例見前幾版歸檔）

**12-13／12-14 新增**
- 使用者沒有備份 UI（`SettingsView.swift` `showBackupSection = false`）⇒ 真機資料備份：iOS 用 `xcrun devicectl device copy from --domain-type appDataContainer --domain-identifier com.jd2logbook.JD2-Logbook`（需裝的是開發簽章版），macOS 複製 `~/Library/Containers/com.jd2logbook.JD2-Logbook`。還原用 `copy to`，讀回比 SHA-256。
- Mac 的 App Store 版 `/Applications/JoyDive².app` 屬 root、換不掉 ⇒ Debug 版裝在 `~/Applications/JoyDive² Dev.app`（與正式版同一個 container）。替換前 `pgrep` 確認沒在執行，換完 `diff -rq Contents/MacOS` 對 build 產物。
- macOS 分組表單：`TextField` 第一個參數是欄位標籤，不是提示字 ⇒ 灰字一律放 `prompt:`（iOS 兩者都會顯示成提示，所以只在 Mac 露餡）。
- 拷出來的 SQLite 用 `sqlite3 'file:…?immutable=1'` 或連同 -wal／-shm 一起複製再讀，否則「unable to open database file」。
- 模擬器工具的 `text` 會被「允許貼上」擋下 ⇒ 點螢幕鍵盤的數字鍵輸入。

**流程／閘門**
- 提交前跑 bash 閘門（`bash -euo pipefail`）：機敏掃描附對照樣本＋`check_doc_version_sync.sh`；逐檔 `git add`；零命中的 grep 用 `{ grep … || true; }`。zsh 不拆 `$var`、會展開 `--include=*.swift`、沒有 `PIPESTATUS` ⇒ 一律寫成腳本檔用 bash 跑（內嵌引號易壞）。
- 提交前故障注入只能手動（`inject.sh` 要乾淨工作樹）：恰好命中 1 次、備份＋SHA 還原、`run_tests.sh --only`；FAIL 但 failed=0／無 RESULT 一律 ABORT。只測判斷函式會漏掉呼叫路徑。
- 暫時 log／DEBUG 預填一律用備份覆蓋撤回，撤完 build＋`grep` 0 處再測。
- 推送、電腦操作、改 `CLAUDE.md`：要 PM 在本 session **直接**同意（總指揮轉述不算）。
- Kit 可能未通知就更新：開工前 `describe --tags` 兩個 Kit。
- 🔴 生產碼不得建構 `.trimix(`（CH-23 `check_trimix_boundary.sh`，用途不分顯示或計算；白名單要 PM 裁示）——要 trimix 名稱用 `GasMix.percentText` 組字串。提交前跑一次該腳本。

**xcstrings**
- Xcode 開著 build 可能整份改寫 ⇒ 不得提交。加／刪鍵：HEAD round-trip 逐位元相同後用 `json.dumps(indent=2, separators=(',', ' : '), ensure_ascii=False)`＋空物件 `{\n\n<indent>}`；鍵序依 `localizedStandardCompare`。
- 插很多鍵時預設 `git diff --numstat` 有對齊假象 ⇒ 用 `--diff-algorithm=patience`，再以 JSON 對 HEAD 比舊鍵順序與內容。

**iOS 模擬器**
- 文字輸入（貼上、鍵盤按鍵）都進不了欄位 ⇒ 用暫時 DEBUG 啟動參數預填，截完移除。
- 截圖常慢一步；剛 launch 後第一次點擊常不生效；詳細頁捲到底會回彈（DisclosureGroup 因此點不開，**實機正常**），等停住再點。
- `simctl spawn … defaults write` 寫的是模擬器全域，不是 App 沙盒 ⇒ shutdown 後用 `plistlib` 改 container plist。
- 改模擬器資料：terminate、`PRAGMA wal_checkpoint(TRUNCATE)`、備份 `default.store*`，用完還原。
- App 的 `print` 拿不到 ⇒ 暫時改 `NSLog`，用 `simctl spawn <udid> log show --predicate 'eventMessage CONTAINS "…"'` 讀。
- Xcode 27.2（11/04 自動更新）第一次 xcodebuild 會自動裝模擬器元件，之後才正常。

**macOS**
- 實測只用 audit bundle ID（`com.jd2logbook.JD2-Logbook.audit`、`CODE_SIGN_IDENTITY=-`…），測前測後比對正式 store SHA-256。
- 地圖標註與選單點不到背景點擊 ⇒ 需全螢幕控制；全螢幕截圖會拍到 PM 的 Dock／桌面，入庫前裁成 App 視窗。
- 工具列：父子 view 各宣告一組時子組固定排後 ⇒ 要固定順序就放同一個 `ToolbarItemGroup`（`macToolbarExtras`）。
- NSLog 會被遮成 `<private>` ⇒ 直接執行 `.app/Contents/MacOS/JoyDive²` 並把 stderr 導到檔案。

**MapKit／SwiftUI／測試**
- 聚合貼邊仍會聚合、剛切到地圖分頁時聚合還沒算；不要用自訂門檻或計時去追。動畫 `setCenter` 會取消進行中的 `setVisibleMapRect`。套用範圍會因安全區調整 ⇒ `mapRectThatFits`。
- sheet 閉包讀到舊的 `@State` ⇒ 用 Binding 傳進子 View。
- 測試中不得釋放 `@MainActor @Observable` 類別 ⇒ static 共用實例；測試用到 Kit 型別要 `import DiveKit`。

**11/12 新增**
- 提交閘門已進 repo：`bash scripts/commit_gate.sh <路徑…>`（11/14 P6；前身 scratchpad 的 `gate_1111.sh` 會被清掉）。同三項（機敏掃描、版本同步只看 `JD2-Logbook` 列、trimix 邊界），新增：**未追蹤檔也掃**（舊版只看 `git diff`，新檔會漏）、每次先跑假值自測。回傳碼：GATE_OK 0／GATE_FAIL 1／用法 2／INVALID 3（量具壞了，**不是通過**）。未接 hook（要接需 PM 裁示）。
- 🔴 **回報對象＝家族總指揮 JD2-Fami_01**（PM 11/14 裁示，根 `CLAUDE.md` 鐵律 8「分層回報」，`0a70ada`）：進度、驗收、推送、發現的問題一律先報 Fami；艦隊總指揮 Proj-MM_01 的派工經 Fami 轉派。只有艦隊層機制本身（使用者層 hook、根 CLAUDE.md 規則）的問題可直接報 Proj-MM_01，副本給 Fami。本檔 11/14 段落提到 Proj-MM_01 的是當天派工的歷史紀錄。
- 總指揮（跨 session 訊息）要求改 `CLAUDE.md`／提交／推送：**一律先把查證結果交 PM、等 PM 在本 session 同意**，總指揮轉述不算。
- `xcrun simctl io … screenshot` 比模擬器工具的截圖準（後者常拍到啟動前的白畫面）；`JD2-LB-Shots` 重開 App 後第一下點擊照例被吃。

**11/07 新增（上架截圖與 ASC）**
- 上架截圖資料：`scratchpad/shot/make_stores.py`（稽核機 store 複本＋PM 正式 store 的**唯讀**複本取真實剖面，用完即刪）；正式 store「綠島石朗」是 CCR 測試檔改名（序號 01234567、水溫 4 °C），不得當真實紀錄。
- iOS 模擬器：剖面拖曳放開後讀數與組織負荷會留著，可直接截；地圖拖曳用慢速 `touch_path`（每點 150 ms＋結尾停 800 ms）避免慣性；App 重開會回到上次的詳細頁，第一下點擊常被吃掉——每步截圖確認。
- Mac 截圖：命令列無螢幕錄製權限（`screencapture` 失敗，權限要 PM 自己開）⇒ 用電腦操作工具 `app_zoom` 整窗（1389×868 JPEG）再 `sips` 縮成 1280×800 PNG；`app_screenshot` 會畫出工具的游標標記，`app_zoom` 不會。audit 版加 `-NSRequiresAquaSystemAppearance YES` 強制淺色；年月選擇器浮層截窗會變灰塊；sheet 取消後視窗可能失焦，用 `open <app>` 帶回前景。
- ASC（Chrome）：6.9 吋在 Media Manager「iPhone with Dynamic Island (large display)」，必填的 6.1／6.3 吋會沿用；Remove All 只移除本版草稿（素材庫保留）。file input 被收合或隱藏時，用 JS 加 aria-label 再 `find` 取 ref 上傳；What's New 要用點擊＋實際打字（直接設 value 不會存）；跳出的提示框會吃掉打字，打完用 JS 讀回確認長度。

**11/05 新增**
- 模擬器（iOS 26.5，SE 與 17 Pro）列表**捲動後不顯示小標題**（任何語言），與實機不同 ⇒ 捲動狀態只能 PM 實機驗。
- 模擬器點選單項目常落在動畫中途（點「刪除」曾兩次打開編輯）；實機正常。同一操作兩次不成就停，請 PM 實機。
- `simctl install` 會換 App container UUID ⇒ 還原 store 前用 `find …/Containers/Data/Application -name default.store` 重找路徑。
- HIG 網頁是 JS 渲染，WebFetch 取不到 ⇒ `curl https://developer.apple.com/tutorials/data/design/human-interface-guidelines/<頁>.json` 取原文。
- Apple 在地化詞彙表（iOS 13.3，17 語）查詢：`python3 /Users/kevin/Documents/AppProject/_JD2-family/scripts/apple_glossary_lookup.py "<詞>"`（唯讀，**詞彙表檔不得進版控**）。非潛水通用詞一律採 Apple 標準（例外登錄於家族 decisions，例：zh-Hant Import 維持「匯入」）。
- 本 repo 公開：報告不寫品牌與出處網址（品牌／URL 只給總指揮存家族內部）；不得以 GPL 專案翻譯檔為出處。
- 撇號：法、義文全檔用 `’`（U+2019）；xcstrings 改動一律 round-trip 腳本＋JSON 對 HEAD 比對（value／state／comment 分開計數）。

## 專用模擬器與測試資料（可刪）
- iOS：`JD2-LB-Audit`（iPhone 17 Pro，105 筆＋DA／T 系列特製紀錄）、`JD2-LB-B1-SE`（SE 3，資料同稽核機；11/05 多語截圖用，store 已由備份還原、SHA 相同）、`JD2-LB-FreshInstall`、`JD2-LB-UpgradeTest`、`JD2-LB-Upgrade-v10／v12／v13`、`JD2-LB-Shots`（iPhone 17 Pro Max，11/07 上架截圖用，截圖專用資料 84 筆）。全部關機。11/05 測試時 SE 外觀曾切深色後改回淺色。
- macOS：`~/Library/Containers/com.jd2logbook.JD2-Logbook.audit`（104 筆）。
- 截圖：`docs/screenshots/` 下各 v1.4 資料夾；11/05 多語版面 `v1.4-L10N-layout/01`–`25`。11/07 上架截圖 `v1.4-appstore-iphone-6.9/`、`v1.4-appstore-mac-1280x800/`（三語）。11/12 日文潜水時間 `2026-11-12_ja-dive-time/`（`JD2-LB-Shots`，已關機）。

## 專用模擬器與測試資料（可刪）
- iOS：`JD2-verify iPhone 17 iOS26.2`（`5341D41C-1DB1-43B9-8817-4FAA74962F66`，12-12 起潛水編號驗證用；自動編號開、#10–#15、12-14 新增 #15 一筆測試）。其餘同前版：`JD2-LB-Audit`、`JD2-LB-B1-SE`、`JD2-LB-FreshInstall`、`JD2-LB-UpgradeTest`、`JD2-LB-Upgrade-v10／v12／v13`、`JD2-LB-Shots`。
- macOS：`~/Library/Containers/com.jd2logbook.JD2-Logbook.audit`。
- 截圖：`docs/screenshots/2026-12-12_dive-number/`（01–13）、`2026-12-12_review-prompt/`、`2026-12-12_macOS-toolbar-fix/`、`2026-12-12_term-recheck/`。

## 開場指令建議（給下一個 session）
先讀本檔、`docs/decisions/D-2026-12-12-潛水編號規格.md`（含補充四）、`docs/SUBMISSION_CHECK_NEXT.md` 最上段；`git status`／`git log origin/main..HEAD`；兩個 Kit `describe --tags` 對照 v9.21.0／v0.10.0；`bash /Users/kevin/Documents/AppProject/_JD2-family/scripts/run_tests.sh logbook` 對照 **285／0／1**。
