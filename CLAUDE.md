# CLAUDE.md — JD2-Logbook 工作指引

> Claude agent 接手前必讀。快速定位專案狀態與文件。

---

## 🏛️ 家族層（2026-07-17 起，必讀）

> 艦隊憲法 `../CLAUDE.md` 的「JD2 家族鐵律」凌駕本檔。開場先讀 `../_JD2-family/`。

- **F5 已完成（2026-07-18）**：`JD2Core/Algorithm/` 的 DiveKit-fork（`Buhlmann`／
  `DiveEngine`／`AlgorithmConstants`／`GasMix`／`DiveEnvironment` 等）已整包刪除，
  改用統一 DiveKit 外部引用（`../../_JD2-family/DiveKit`，SPM local path、無版本鎖定；v1.3 (Build 4) 以 v9.3.0 送審，**目前 Kit 現況 v9.21.0**（總指揮 2026-12-01 以 v9.21.0 重跑 249/0/1，不受影響——v9.21.0 水面組織一律以空氣推進只改即時引擎，Logbook 重放的水面間隔本來就是空氣；總指揮 2026-11-30 以 v9.20.0 重跑 249/0/1，不受影響——v9.20.0 自由潛水資料中斷計時（App-lb 不呼叫 `FreeDiveEngine`）；v9.19.0 自由潛水平台深度上限＋深度上限判定抽成共用（水肺差分閘門逐位元相同）；v9.18.0 單位符號緊接數值〔formatPressure／formatWeight／formatAscentRate／altitudeOptionLabel／longDurationString〕、v9.17.1 `histTime` 改「Xmin」，App-lb 皆不呼叫；v9.17.0 改水面閒置排氮（App-lb 原始碼無 `restore`／`syncSurfaceClock` 呼叫，Kit 差分閘門對 v9.16.0 兩格皆零差異）；v9.16.0 只新增水面 `…(now:)` 查詢；v9.15.0 只改即時自由潛水結算與模式切換，App-lb 不做即時潛水；v9.7.0 `environmentUntrusted`＝v1.4 D-A 已採用；v9.8.0 `implausibleEnvironment`＝F14；v1.4 以 v9.8.0 送審；`run_tests.sh logbook` 249/0/1——App-lb 2026-11-15 以 DiveKit v9.14.0／DiveImportKit v0.9.0 量測，唯一 skip＝StoreKit 價格測試 `PurchasePriceDisplayTests.testPremiumPriceStringIsNilWhenProductNotYetLoaded`），2026-10-28）。
  **本 repo 已無任何演算法拷貝**。**2026-09-02修正**：本條原寫「`JD2Core/Algorithm/`
  僅留`DiveReplayEngine.swift`」——該檔已不存在，DiveKit v1.9.0（2026-08-22）把
  剖面重放引擎本體上收為`DiveReplay.swift`後，本repo已改用DiveKit的版本，
  `JD2Core/Algorithm/`現在只剩`DiveReplayInput.swift`（純輸入轉接，非重放邏輯
  本身）。發現演算法問題→回統一 DiveKit修（單一戰場），不得在本 repo 繞道；
  `SYNC_TO_JD2-ULTRA.md` 仍是 Logbook↔ultra單向記錄機制（非 DiveKit 相關問題才用）。
- **F6/F8/B組已完成（2026-07-19）**：Importers 全部（15 種格式）搬遷至獨立的
  `DiveImportKit`（`../../_JD2-family/DiveImportKit`，**v1.3 (Build 4) 以 v0.7.8 送審，目前 Kit 現況 v0.10.0**（v0.8.2＝F15 Subsurface XML 水面氣壓合理範圍；v0.8.3＝Diving Log 備註 RTF 轉純文字修正；v1.4 以 v0.8.3 送審；v0.9.0 於 2026-11-09 核對 tag；v0.10.0＝簽章納入 `algorithmInfoHiddenReasons`，App-lb 不用；總指揮 2026-11-15 重跑 `run_tests.sh logbook` 249/0/1）），本 repo 已無任何本地
  解析器/去重邏輯拷貝，只剩 `JD2Core/Importers/DiveImportKitAdapter.swift`
  （全 App 唯一 import 點）。**解析器 bug 同樣回統一 DiveImportKit 修**。
  **本地複製的 `DiveLogImportError`（`JD2Core/Importers/DiveLogImporter.swift`）
  樣板文字必須跟 Kit 保持一致**（2026-07-25 Kit 改英文時本地版沒同步，
  2026-07-26 已修正，見 `SYNC_TO_JD2-ULTRA.md` #8）——Kit 樣板文字再異動時
  記得同步檢查這裡，這個模式本身沒有機制防止兩邊漂移。
- Logbook 專屬層（SwiftData 模型、`DiveReplayInput` 映射、UI）正常開發；剖面重放引擎
  `DiveReplayEngine` 屬 DiveKit（見上），不在本 repo（2026-10-10 修正：原寫成本 repo 專屬層）。
  排程與決策見 `../_JD2-family/F-01-FAMILY_ROADMAP.md` 與
  `../_JD2-family/decisions/`。

---

## 現況速覽

> ⚠️ 2026-09-13 修正：本節原停在 v1.1 開發階段（2026-07-17），落後**兩個里程碑**
> （v1.2 已送審、已上架），且「目標上線」日期早已過期失效——文件債，發現後
> 立即修正，不等下一輪。v1.1 階段紀錄本身沒有錯，移到下方「v1.1 開發」小節
> 保留為歷史紀錄。

- **狀態（2026-11-08）**：線上版本 **v1.4 (Build 5)**（2026-11-07 送審，**已上架，PM 2026-11-08 通知**，iOS + macOS）；
  v1.4 工作紀錄見 `docs/V1_4_WORK_PLAN.md`，送審檢查見 `docs/SUBMISSION_CHECK_NEXT.md`（v1.4 段），
  變更見 `CHANGELOG.md` [v1.4.0]。⏰ **下一版送審必改 iOS 英文關鍵字**（1.4 只有 macOS 換成新組，見
  `docs/SUBMISSION_CHECK_NEXT.md` 最上段）。
  前版 v1.3 (Build 4) 2026-10-10 送審、PM 2026-10-14 通知上架；再前 v1.2 (Build 3) 2026-07-29 上架。
  v1.3 工作紀錄見 `docs/V1_3_WORK_PLAN.md`，送審檢查見 `docs/SUBMISSION_CHECK_NEXT.md`
  （10/10 段），上架文案見 `docs/APPSTORE_COPY.md`，變更見 `CHANGELOG.md` [v1.3.0]。
  v1.1／v1.0 為已完成的歷史階段，見下方小節與 `V1_1_BACKLOG.md`。
- **目標上線**：v1.4 已上架（以 Kit v9.8.0／v0.8.3 送審）；下一版未排程（待辦見 `HANDOFF.md`）。
- **v1.5 開發中（2026-12-12 起，未排程送審；PM 2026-12-14 同意補記）**：系統評分邀請、macOS 日誌工具列固定、
  潛水編號＋里程碑慶祝＋自動編號設定（schema V1_4 → V1_5，新增 `DiveLog.diveNumber`；規格
  `docs/decisions/D-2026-12-12-潛水編號規格.md`）、列表卡片 #N、新增頁灰字提示、12-16 外部稽核修正與殘氮前導鏈更正、
  12-19 App Icon 改「JD」（Icon Composer `.icon`）、稽核第二／三組（輸入範圍防呆、重編號提示、多語修正）、自潛時間分＋秒。
  變更見 `CHANGELOG.md` [Unreleased]，送審前待辦見 `docs/SUBMISSION_CHECK_NEXT.md` 最上段；`run_tests.sh logbook`
  **308/0/1**（2026-12-19，DiveKit v9.21.0／DiveImportKit v0.10.0；經總指揮 JD2-Fami_03 獨立重跑相符；
  前次 12-14 晚 295/0/1）。版號仍 1.4（5），送審時改 1.5（6）。
- **App 類別**：運動（`LSApplicationCategoryType = public.app-category.sports`，PM 2026-10-10；
  ASC 主類別已於 2026-10-10 改為 Sports——由 App-lb 在建立 1.3 版本草稿後自動化操作，PM 10/18 確認）。
- **平台**：iOS 17.0+ / macOS 14.0+，Swift 6
- **Bundle ID**：`com.jd2logbook.JD2-Logbook`
- **Apple Team**：HUA SHENG Huang（77UHM3NN7J）
- **最新 commit**：以 `git log` 為準（本檔不寫死 commit 資訊）

### 審核狀態（v1.2 2026-07-29 通過；v1.3 已上架；v1.4 2026-11-08 PM 通知已上架）
- **iOS App 1.2 (Build 3)**：✅ **已通過審核並上架**（2026-07-29，修正 2.3.6/5.1.2(i) 兩項拒絕理由後過關）
- **macOS App 1.2 (Build 3)**：✅ **已通過審核並上架**（2026-07-29）
- **IAP**：`com.jd2logbook.premium`，Non-Consumable，$1.99，隨 v1.2 版本上架
- **關鍵字策略（v1.2 上架後發現非品牌詞搜不到）**：✅ **v1.3 已處理**——PM 2026-10-03
  裁示移除品牌、台灣／日本在地化；2026-10-10 再改英文組為只放各國「潛水日誌」用詞
  （100 字元）。現行三組見 `docs/APPSTORE_COPY.md`。✅ ASC 關鍵字上限以**字元**計
  （2026-10-10 實測：英文組 100 字元／114 bytes 完整接受）。

### v1.1 開發（2026-07-14 啟動，2026-07-17 完工 13/14 項）
- 詳細紀錄見 `V1_1_BACKLOG.md`、`CHANGELOG.md` 2026-07-17 條目
- 已完成：#1–8、#11–14（技術債 3 項 + importExtrasJSON/avgDepth/裝置欄位 + DiveKit 互動剖面圖/組織艙飽和度 + Garmin Connect JSON + 測試覆蓋率 89.1% + Export/Import 備份 + 地圖 recenter + 語言切換）
  - ⚠️ **Export/Import 備份 UI 自 v1.2 起隱藏，使用者看不到**（`SettingsView.swift` `showBackupSection = false`，理由：尚未完整測試；程式碼保留）。真機驗證、資料備份不能寫「用 App 匯出」——iOS 用 Xcode「Download Container」，macOS 複製 App 容器資料夾（2026-12-13 PM 指正後補註）
- **#9/#10（iOS 18 Widget）PM 確認不需要，終止規劃**，不會排入後續版本
- **重要架構變更**：本地 `JD2Core/Algorithm/{Buhlmann,DiveEngine}.swift`、`Constants/AlgorithmConstants.swift`、`Models/{GasMix,DiveEnvironment}.swift` 已整包替換為 Ultra 的 `DiveKit` 版本（原本是零呼叫端的死碼，含 9 項已知安全問題）；`JD2Core/Algorithm/` 新增 `DecoCalculator`/`DivePlanner`/`FreeDive`/`GuidanceBanner`/`OxygenToxicity`/`DiveReplayEngine`，`JD2Core/State/` 為新資料夾（`DiveComputerState`/`LogSummary`/`SurfaceStatus`）
- ~~**待決策**：macOS `LSApplicationCategoryType` 誤觸發遊戲模式~~——2026-07-25 已改 healthcare-fitness 解決；2026-10-10 v1.3 再改 `sports`（見 `docs/KNOWN_ISSUES.md`）
- 解法參考：`docs/reports/V1_1_BACKLOG_解法參考_from_JD2-Ultra.md`（Ultra 單向提供，不會再更新，2026-07-18 歸檔）

### 匯入格式擴充（2026-07-17，`/file_format_research` 18 格式盤點）
- PM 指示全面支援，不接受「叫使用者自己轉檔」的退讓方案；詳細紀錄見 `file_format_research/format_inventory.md`、`CHANGELOG.md` 2026-07-17 條目
- 新增 10 個格式解析器（Suunto DM5/SML/SDE、Shearwater XML 真實實作、DAN DL7、Divesoft DLF、Reefnet Sensus、Diving Log 6.0、Garmin Connect JSON、Deepblu COSMIQ+），皆用真實樣本或開源參考實作交叉驗證，非憑空臆測
- 新增 `MinimalZipReader.swift`（純 Swift 跨平台 ZIP 讀取器），順便修正 UDDF 的 ZIP 包裝格式原本在 iOS 完全無法匯入的既有缺口
- 修正 `PeregrineParser`/`OceanicParser` 用預設 canHandle 誤攔截所有 `.xml` 的舊 bug
- **8 個格式確認目前無法安全實作**（Scubapro LogTRAK、Mares Dive Organizer、HW OSTC、Cressi、Ratio iDive、Cochran CAN、Aqualung i-Trak、APD LogViewer）：逐一查證後證實為專有二進位資料庫無公開規格、或研究樣本僅為文字佔位符無真實資料可驗證，非偷懶跳過，具體理由見 `format_inventory.md`「無法實作的格式」章節
- 後續（同日）：Import tab「Supported Formats」改依品牌分組＋單欄列表列，Dive Profile 剖面圖的組織艙資訊列改為與 Ultra companion `DiveAnalysisView.calloutRow` 一致的五欄排版，詳見 `CHANGELOG.md` 同日第二條

### 外部稽核報告修復（2026-07-17）
- 外部稽核報告 `docs/reports/R-2026-07-17-audit_report.md`（原根目錄 `audit_report-0717.md`）提出 4 項風險，逐項核對程式碼後確認全數屬實並修復：`Buhlmann` chunking 迴圈 pRate 歸零 bug、匯入批次去重漏洞（同批次內部重複互相漏檢）、匯入解析阻塞 `@MainActor`（大檔案/批次匯入 UI 凍結）、OTU 跨日未主動重置。新增 `DiveEngineTests.swift` + `ImportCoordinatorTests.swift` 回歸測試，詳見 `CHANGELOG.md` 同日條目
- ⚠️ 風險 #3（阻塞主執行緒）的修復目前僅為 `Task.detached` workaround，因專案 `-default-isolation=MainActor` 且 `DiveLogImporter`/`DiveLog` 非 `nonisolated`/`Sendable`，編譯僅產生 warning（明確標註 Swift 6 language mode 下會是 error），非徹底修復，細節見 `SYNC_TO_JD2-ULTRA.md`
- 已核對 [JD2-ultra](../JD2-ultra) 對應程式碼，確認 4 項風險同樣存在、尚未修復（不同專案，僅評估未修改）；新增 `SYNC_TO_JD2-ULTRA.md` 追蹤文件（P-03，方向與 P-02 相反），供 Ultra 端未來參考同步

---

## 關鍵文件

| 文件 | 用途 |
|------|------|
| `P0-00-文件登錄表_v1.10.md` | **全專案文件唯一索引**（狀態、版本、里程碑對照；編碼制），新增/更新文件時同步維護。舊版 `JD2-Logbook_文件登錄表_v1.7.md` 留存為歷史版本 |
| `SYNC_TO_JD2-ULTRA.md` | **JD2-Logbook → Ultra 單向問題追蹤**：發現「程式碼可追溯到 Ultra」的問題就記一筆，供 Ultra 端參考同步 |
| `README.md` | 專案介紹、編譯方式、結構說明 |
| `ARCHITECTURE.md` | 模組設計、SwiftData schema、解析器一覽 |
| `CHANGELOG.md` | 版本異動紀錄 |
| `V1_RELEASE_CHECKLIST.md` | **上線前驗證清單**（逐項確認） |
| `logbook/privacy.md` | 隱私政策正文（EN / 繁中 / 日文），同時為 GitHub Pages 線上版本的唯一來源 |
| `UI_UX_SPEC.md` | UI/UX 規格 |
| `WCAG_2.1_AA_AUDIT_CHECKLIST.md` | 可達性合規查核表 |
| `docs/ADMOB_IAP_SETUP.md` | AdMob App ID / Ad Unit ID / IAP 設定 |
| `docs/LOCALIZATION_GUIDE.md` | 多語系維護流程、用詞規範 |
| `docs/KNOWN_ISSUES.md` | 已知問題、技術雷區 |
| `HANDOFF.md` | 交接文件（最新狀態、待辦、陷阱） |
| `docs/V1_3_WORK_PLAN.md` | v1.3 工作計劃與完成紀錄 |
| `docs/V1_4_WORK_PLAN.md` | v1.4 優先順序、工時估計與裁示（2026-10-26 起；2026-11-04 功能面全部完成：A1／A2／A3、B1／B2／B1-A、搜尋收合、C 組；GDPR 延下一版；送審前待辦見 `docs/SUBMISSION_CHECK_NEXT.md`） |
| `docs/V1_4_AUDIT_TEST_PLAN.md` | v1.4 全盤稽核與邊界測試計劃（31 項＋發現 F1–F21；逐項狀態） |
| `docs/SUBMISSION_CHECK_NEXT.md` | 送審前檢查（依日期分段，最上面一段為最新） |
| `docs/APPSTORE_COPY.md` | App Store 上架文案（三語：說明、副標、關鍵字、What's New） |

---

## 重要慣例

- **勿手動腳本編輯 `project.pbxproj`**
- `fileSystemSynchronizedGroups`：新增/刪除 `.swift` 自動進出 build
- `git index.lock` 殘留：`rm -f .git/index.lock .git/HEAD.lock`（在 Mac 端執行）
- 改 code 後先停下，等 PM build 確認再 commit
- 雙平台改動需明確標註
- Settings 頁「Developer Tools」區塊（Inject Mock Dives / Clear All Dives / Simulate Premium）包在 `#if DEBUG`，Release build 不會出現，不需移除

## SwiftData 雷區

- `buddy` 欄位已移除，模擬器舊資料需 Erase All Content
- 未來 schema 變更需處理 migration

---

## 下次發布流程

1. 改 code，commit
2. `CURRENT_PROJECT_VERSION` +1（實測目前為 **5**，已用於 v1.4 ⇒ **下次應改為 6**；
   `MARKETING_VERSION` 目前 1.4，版本號由 PM 定。2026-11-05 更新（PM 同意）：原寫「目前 4、下次 5」／1.3；
   1.4（5）已用 Release 產物 `defaults read` 驗證）
3. Xcode → Product → Archive（iOS 選 Any iOS Device，macOS 選 Any Mac）
4. Distribute App → App Store Connect
5. App Store Connect → 對應版本頁面 → Add Build → Add for Review

**Export Compliance**：v1.3 起 `Info.plist` 已宣告 `ITSAppUsesNonExemptEncryption = NO`（只用系統 HTTPS），上傳後不再詢問；若 ASC 仍詢問，選 **None of the algorithms mentioned above**

---

## Xcode 專案位置

```
JD2-Logbook/JD2-Logbook.xcodeproj
```

（2026-09-13 修正：本條原多寫一層 `JD2-Logbook/JD2-Logbook/JD2-Logbook.xcodeproj`，
`find` 實測 repo 內僅此一個 `.xcodeproj`，路徑應以此為準）

---

## v1.0 提審完成事項（2026-06-17 完成）

- W-8BEN 稅務表格填寫完成（Taiwan，Article 12，10% withholding）
- Paid Apps Agreement 簽署完成
- IAP 建立：`com.jd2logbook.premium`，Non-Consumable，$1.99 Remove Ads
- iOS Build 2 上傳（iPhone only，`TARGETED_DEVICE_FAMILY = "1"`）
- macOS Build 2 上傳（含 `LSApplicationCategoryType = public.app-category.sports-games`）
- iOS + macOS 均已 Add for Review

## v1.0 上線後待辦（✅ 2026-07-25 皆已完成，見 `V1_RELEASE_CHECKLIST.md` :41–:45）

- ✅ 真機驗證 AdMob 廣告（Logbook / Import / Settings）
- ✅ 真機驗證 IAP 購買流程（$1.99 Remove Ads）
- ✅ 真機驗證 Restore Purchase

## Git Remote

```
https://github.com/kwh66tw-art/JoyDive.git
```
（注意：GitHub repo 名稱是 `JoyDive`，不是 `JD2-Logbook`）
