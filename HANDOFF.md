# HANDOFF — JD2-Logbook

> 交接文件（固定檔名滾動式）。前一版：`docs/handoff-archive/HANDOFF_2026-12-14.md`（再前：`HANDOFF_2026-11-14.md`）。

## 交接時間
2026-12-16（產生方式：/handoff skill，session JD2-lb_CC01；PM 週額度 96%，本 session 收工）

## 目前狀態
- **里程碑**：線上 **v1.4（5）** iOS＋macOS。**v1.5 開發中**（未排程送審）：評分邀請、macOS 工具列固定、潛水編號（補充一～九）、列表卡片 #N、新增頁灰字提示、12-16 外部稽核修正、殘氮前導鏈規則更正。細節 `CHANGELOG.md` [Unreleased]；送審前待辦 `docs/SUBMISSION_CHECK_NEXT.md` 最上段。
- **git**：程式最後一筆 `881e868`（稽核 R-01/06/07/08/09③＋殘氮前導鏈，已推送，HEAD＝origin/main）。本交接＋送審檢查為其後一筆文件變更（提交／推送狀態以 `git status`、`git log origin/main..HEAD` 為準）。
- **測試**：`run_tests.sh logbook` **299／0／1**（12-16，家族總指揮 JD2-Fami_03 重跑相符；唯一 skip＝StoreKit 價格測試）。inject（提交後乾淨樹）：`suffix→prefix` RED 297/2/1、拿掉 `isBreathHold` 排除 RED 296/3/1。
- **共用層**：DiveKit **v9.21.0**、DiveImportKit **v0.10.0**（12-16 `describe --tags` 核對）。
- **版號**：產物仍 1.4（5）；v1.5 送審時改 1.5（6）。
- **裝機**：PM Mac `~/Applications/JoyDive² Dev.app`＝`881e868` build（PM 正式資料）；PM 12-16 回報 Mac 4 項 OK（匯入編號提醒、清空編號擋存、改號提示、檢查編號順序）。PM iPhone 16 仍是 12-13 版 Debug（未含 12-14 之後修改）。備份：`~/Desktop/JD2-Logbook-backup-20261213/`。

## 12-16 外部稽核（`/Users/kevin/.gemini/antigravity/brain/2a30586a-fd9d-4d50-994c-e246d54c6838/JD2_Logbook_Audit_Report.md`）處置
- **已修**（`881e868`）：R-01 未驗證交易不解鎖、R-06 編輯存檔主動 save＋失敗提示、R-07 價格未載入重抓、R-08 選檔加 `.zip`／`.db`、R-09③ 只有「後續依序變動」也跳確認、R-03（殘氮前導鏈，PM 裁示①②；③不改）。
- **判定不成立**：R-02 觸發條件、R-04②、R-05①③、W-08①、W-09①（理由見 12-16 對話；NaN 被 `min`／`max` 吞掉）。
- **轉家族總指揮（DIK 下一批，App 不繞道、不做地圖座標過濾）**：R-04①（SubsurfaceXML／UDDF 座標未檢查）、R-02 相關。
- **待辦 第二組**：R-09①「#0」訊息、R-09④ 自動編號關閉時不檢查順序、R-09⑤ 負值／不足 1 分鐘、W-01、W-05、W-14（W／L 其餘項未逐一查證）。
- **待辦 第三組（翻譯，走 PM 審稿流程）**：R-11（ja／nl／id／ms／el／hr「Slight」＝「Calm」；zh-Hant／zh-Hans／ko「Sunny」＝「Clear」；zh-Hans Wetsuit、el Wetsuit；ja／fr／es／it／pt-PT／el「Time」用時刻字）、R-10 新鍵只有 4 語。
- R-12① 佛曆年份顯示需實機確認；R-12② 跟隨系統要重開（既有設計）。

## 進行中的決策（尚未定案）
- 🔴 **品牌（PM 12-16 裁示，經家族總指揮 JD2-Fami_03 轉達，家族一起改）**：對外只用「JD」「JoyDive」，不得出現 JD2／JoyDive²；App 名稱改 **JoyDive-lb**（另 -s／-i／-u）；內部文件與程式逐步對齊，**不開一次性全掃**。
  - App-lb 圖示：標誌改「JD」（移除上標 2），建議順便改 Icon Composer `.icon` 分層（`_App管理/APP_ICON_GUIDE.md`；非強制、無期限）。**奶油黃新用途等艦隊總指揮改 `COLOR_SYSTEM.md` §1／§6.1 才定**——之前只做結構與 JD 字樣，配色不定稿。開工前先交三欄給家族總指揮。
  - App 顯示名改 JoyDive-lb 的範圍（`CFBundleDisplayName`、ASC 名稱、App 內字串、隱私頁）未盤點；本 session 未動。
- 編輯時清空潛水時間那一刻，出水時間顯示等於入水時間——是否改顯示「–」，PM 未回覆。
- What's New v1.5、P23／A19 措辭、iOS 英文關鍵字——見 `SUBMISSION_CHECK_NEXT.md` 最上段。

## 下一步（按順序）
1. 開工先核：`git status`、`git log origin/main..HEAD`、兩個 Kit `describe --tags`、`run_tests.sh logbook` 對照 299/0/1。
2. 稽核第二組（上列），每項先填開工三欄＋④再動手。
3. 畫面補驗：`.zip`／`.db` 選檔、詳細頁「日期不明」說明句（csv-profile 匯入的紀錄）、大於後一筆擋存提示框、iPhone SE 版面；PM iPhone 重裝最新 build（`xcrun devicectl device install app`，不動資料）後真機重驗。
4. v1.5 新字串＋12-16 兩句＋R-10／R-11 補其餘語言草稿（`needs_review`，PM 審完才 `translated`）。
5. App Icon 改「JD」＋`.icon`（見上方品牌裁示；三欄先交家族總指揮）。
6. 送審前：版號 1.5（6）、What's New 定稿、iOS 關鍵字。
7. `CLAUDE.md` v1.5 行測試數仍寫 295/0/1（現為 299/0/1）——改 `CLAUDE.md` 要 PM 在本 session 同意，尚未改。

## 陷阱提醒
**12-16 新增**
- 前導鏈：`hasUnknownDateTime` 是計算屬性（看 `sourceFormat`＋`importExtras` 的 `dateTimeConfidence`），**不能進 `#Predicate`** ⇒ 詳細頁查詢取消 `fetchLimit`，全窗口抓回再排除、`suffix(64)`。改回 `fetchLimit` 會重現「取最早」錯誤。
- 舊測試 `TissueLoadingSupportTests.testWindowBoundariesAndCandidateLimit` 曾寫死舊規則；改規則時先找編碼舊行為的測試。
- `run_tests.sh` 吃掉測試內 `print` ⇒ 探測用 `XCTFail` 帶訊息，再 `xcrun xcresulttool get test-results tests --path <xcresult>` 讀。
- `inject.sh` 要乾淨工作樹 ⇒ 驗收前不准提交時，inject 只能排到提交後；回報時要寫明「未做＋原因」。
- 跨 session 訊息給總指揮：有兩個同名 JD2-Fami_03 ⇒ `to: "JD2-Fami_03 [671076]"`（以 `ListAgents` 為準）。
- DIK／DK 相關問題：PM 12-16 授權直接通知家族總指揮。

**沿用（細節與真實案例見 `docs/handoff-archive/HANDOFF_2026-12-14.md`）**
- 提交：`bash scripts/commit_gate.sh <路徑…>`（GATE_OK 才提交；INVALID 不是通過）、逐檔 `git add`、生產碼不得建構 `.trimix(`。提交／推送／電腦操作／改 `CLAUDE.md` 要 PM 在本 session 直接同意。
- xcstrings：round-trip 腳本＋JSON 對 HEAD 比對；Xcode 開著 build 可能整份改寫。
- macOS：自測只用 audit bundle；換 PM 的 Dev app 前 `pgrep`、舊版 `mv` 到 scratchpad、`ditto` 後 `diff -rq Contents/MacOS`；`TextField` 灰字放 `prompt:`。
- iOS 模擬器：文字輸入常進不了欄位、截圖慢一步、第一下點擊常被吃；用 `xcrun simctl io … screenshot`。
- 使用者沒有備份 UI ⇒ 真機資料備份用 `devicectl copy from`／複製 Mac container，讀回比 SHA-256。

## 專用模擬器與測試資料（可刪）
- iOS：`JD2-verify iPhone 17 iOS26.2`（`5341D41C-1DB1-43B9-8817-4FAA74962F66`，潛水編號驗證）、`JD2-LB-Audit`、`JD2-LB-B1-SE`、`JD2-LB-FreshInstall`、`JD2-LB-UpgradeTest`、`JD2-LB-Upgrade-v10／v12／v13`、`JD2-LB-Shots`。
- macOS：`~/Library/Containers/com.jd2logbook.JD2-Logbook.audit`。
- 截圖：`docs/screenshots/2026-12-12_dive-number/` 等。

## 開場指令建議（給下一個 session）
先讀本檔、`docs/decisions/D-2026-12-12-潛水編號規格.md`、`docs/decisions/D-2026-11-01-A3-列表篩選規格.md`（文末 12-16 更正）、`docs/SUBMISSION_CHECK_NEXT.md` 最上段；再跑「下一步 1」。
