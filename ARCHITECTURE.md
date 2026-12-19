# JD2-Logbook 架構設計

**最後更新**：2026-09-13（反映 F5/F6 遷移後 + v1.2：DiveKit/DiveImportKit 改為家族共用
SPM 套件外部引用，本地 JD2Core/Algorithm **僅存 `DiveReplayInput.swift`**，State/ 資料夾已移除）

> 🔴 **2026-09-13 補修（總指揮驗收時發現）**：同日修正本檔「JD2Core/Algorithm」一節時，
> **檔頭這一行與下方架構圖裡的同一句過時敘述沒有跟著改**——`DiveReplayEngine.swift`
> 已於 DiveKit v1.9.0（2026-08-22）上收進 Kit 並刪除。
> 📌 **這個形狀今天第四次出現**（憲法鐵律 2 落後 15 天／F-20 節點 3 落後 14 天／
> ultra `PROGRESS.md` 路徑落後 55 天／本處）：**修一處過時敘述時，要先問「同一份檔案裡
> 還有幾處在講同一件事」**，而不是只改被指名的那一處。

---

## 整體架構

```
┌─────────────────────────────────────────┐
│              SwiftUI Views              │
│  (Logbook / Map / Import / Settings)    │
└──────────────────┬──────────────────────┘
                   │ @Query / @Environment
┌──────────────────▼──────────────────────┐
│              JD2Core                    │
│ ┌────────┐┌──────────┐┌────────────────┐│
│ │ Models ││Importers ││Algorithm       ││
│ │SwiftData││(Adapter)││(DiveReplayInput ││
│ │        ││         ││ 僅此一檔)       ││
│ └────────┘└──────────┘└────────────────┘│
│              Utilities                   │
└──────────────────┬───────────┬──────────┘
                   │           │ SPM local path
┌──────────────────▼──────┐ ┌──▼───────────────────┐
│    SwiftData / SQLite   │ │ DiveKit / DiveKitUI   │
└──────────────────────────┘ │ DiveImportKit         │
                              │（_JD2-family/，家族   │
                              │ 三個 App 共用）        │
                              └───────────────────────┘
```

---

## 模組說明

### JD2Core/Models

| 檔案 | 說明 |
|------|------|
| `DiveLog.swift` | 主要 SwiftData 模型，包含潛水所有欄位（深度、時間、氣體、GPS 等）。`DiveProfileSample` 使用短 CodingKey (`t`/`d`) 節省 JSON 儲存體積。 |
| `DiveLogBackup.swift` | Export/Import 備份格式（v1.1 新增），供裝置間搬移/還原完整資料庫。 |
| `DiveLogDatabase.swift` | ModelContainer 單例，`DiveLogDatabase.shared.modelContainer` 提供全 App 存取。 |
| `UnitSystem.swift` | 公制／英制單位系統（v1.2）；內部儲存永遠是公制，只負責顯示層與輸入層的雙向換算。 |
| `DiveLogSchema.swift` | SwiftData 版本化 schema（V1_0／V1_2／V1_3／V1_4／V1_5）與遷移計劃（v1.4 A1 起；v1.5 新增 `diveNumber`）。 |
| `DiveNumbering.swift` | 潛水編號（Dive #）規則，純函式（v1.5，`docs/decisions/D-2026-12-12-潛水編號規格.md`）。 |
| `DiveInputLimits.swift` | 新增／編輯頁欄位輸入範圍（本專案決定，PM 2026-12-19 稽核 R-09⑤b）。 |

> **2026-10-17 修正**：本表原還列了 `DiveSettings`／`GasMix`／`DiveEnvironment`／`SimulatedDiveProfile` 四個檔案，
> 實測（`find JD2-Logbook -name`）本 repo 都沒有——F5 之後這四個型別屬統一 `DiveKit`
> （`DiveKit/Sources/DiveKit/Models/`）。引用情形（`grep -rlw` 於 `*.swift`）：`GasMix` 10 檔、`DiveEnvironment` 2 檔
> 以 `import DiveKit` 使用；`DiveSettings`、`SimulatedDiveProfile` 在 Logbook **零引用**（後者是 DiveKit 的展示剖面，
> v9.6.0 重新設計，`.builtin` 在 Logbook 也是 0 筆）。
> 表內原本「匯入時合成模擬剖面」的說明與實際不符，已移除。

### ~~JD2Core/State~~（F5 已移除，2026-07-18）

v1.1 曾新增此資料夾（`DiveComputerState.swift`／`SurfaceStatus.swift`／
`LogSummary.swift`，潛水電腦運算狀態/水面狀態/日誌摘要快照），F5 遷移時
這三個型別已上收進統一 `DiveKit` 套件本體（`DiveKit/Sources/DiveKit/
{DiveComputerState,SurfaceStatus,LogSummary}.swift`，供三個 App 共用），
本地資料夾已完全移除，改為 `import DiveKit` 直接使用。

### JD2Core/Importers（F6 已完成遷移，2026-07-19：全部解析器搬遷至 DiveImportKit）

現在只有 3 個檔案，v1.1 時代 9+9 個 struct 內嵌解析器＋`MinimalZipReader` 等
全部已搬遷到家族共用套件 `DiveImportKit`（15 種格式，本 repo 已無任何本地
解析器/去重邏輯拷貝）：

| 檔案 | 行數 | 說明 |
|---|---|---|
| `DiveImportKitAdapter.swift` | ~454 行 | **全 App 唯一 import DiveImportKit 的進入點**。把家族層 `DiveImportKit.DiveLogImporter`/`DiveLogFormat` 轉接成 App 本地型別。 |
| `DiveLogImporter.swift` | ~308 行 | 本地 `DiveLogImportError` enum（與 `DiveImportKit.DiveLogImportError` 同名同結構，errorDescription 樣板文字需與 Kit 保持同步，見 `SYNC_TO_JD2-ULTRA.md` #8 記錄的維護陷阱）＋本地 `DiveLogImporter` protocol 定義。 |
| `ImportCoordinator.swift` | ~322 行 | 統一匯入流程協調器：檔案驗證、格式自動偵測、解析、資料庫儲存、批次去重（App 層邏輯，非 Kit 範圍）。 |

發現匯入解析器 bug（格式解析錯誤、去重邏輯問題）一律回 `DiveImportKit`
（`_JD2-family/DiveImportKit`，獨立 git repo）修，不得在本 repo 本地修改
繞道（家族鐵律 3，單一戰場）。目前引用版本見 `_JD2-family/F-02-COMPAT_MATRIX.md`。

#### 測試樣本統一管理（2026-07-18）

原本分散在本 repo 的 `TestFiles/`（測試 fixture）與 `file_format_research/`（格式研究樣本）
已集中至家族共用目錄 `_JD2-family/dive-log-samples/`（供 ultra 等其他專案未來重用），
測試檔的 fixture 路徑已同步更新。詳見 `_JD2-family/F-00-文件登錄表.md`。
**2026-10-18 起樣本實際位置在 `~/Documents/ProjectRecDocs/_JD2-family/`（AppProject 之外，授權／隱私待確認；相對路徑不變）**，
測試經 `JD2-LogbookTests/FixtureRoot.swift` 取得路徑（環境變數 `JD2_FIXTURE_ROOT` 可覆寫；根目錄不存在 ⇒ 測試失敗，不跳過）。

### JD2Core/Algorithm（F5 已完成遷移，2026-07-18；2026-09-13 修正）

> ⚠️ 本節原寫「現在僅存 `DiveReplayEngine.swift`」，已過時：該檔已於
> **DiveKit v1.9.0（2026-08-22）**上收進 Kit 本體（`DiveReplay.swift`）後刪除，
> `CLAUDE.md`「家族層」一節已於 2026-09-02 修正，本檔未同步跟上，發現後
> 一併修正。

現在**僅存 `DiveReplayInput.swift`** 一個檔案（純輸入轉接：`DiveLog` →
`DiveKit.DiveInput` 的映射，非重放邏輯本身）。原本 v1.1 曾有的本地 fork
（`Buhlmann.swift`／`DiveEngine.swift`／`DecoCalculator.swift`／
`DivePlanner.swift`／`FreeDive.swift`／`GuidanceBanner.swift`／
`OxygenToxicity.swift`，與 Ultra 側稽核已知 9 項安全級問題同源）已於 F5
里程碑**整包刪除**，改為 `import DiveKit` 使用家族統一套件（SPM local
path 引用 `../../_JD2-family/DiveKit`，見下方「SPM 依賴」）。**剖面回放
引擎本體（原 `DiveReplayEngine.swift`）已於 DiveKit v1.9.0 上收為 Kit 內的
`DiveReplay.swift`**，本 repo 現在直接呼叫 Kit 版本，不再有本地重放邏輯拷貝。
演算法問題發現後一律回統一 DiveKit 修（單一戰場，見 `../CLAUDE.md` 家族鐵律），
**不得在本 repo 繞道本地修改**。

### JD2Core/Utilities

| 檔案 | 說明 |
|---|---|
| `MockDataSeeder.swift` | 開發/測試用假資料產生器（整檔 `#if DEBUG`）。 |
| `DiveListFilter.swift` | v1.4 A3 列表篩選（氣體、潛水類型、組織負荷）。 |
| `TissueLoadingJudge.swift` | v1.4 A3「組織負荷」篩選的逐步判定（執行順序、分段、快取）。 |
| `DiveLog+Search.swift` | v1.4 A2 列表搜尋（潛點＋備註＋潛伴＋標籤）。 |
| `DiveLog+EnvironmentDisplay.swift` | 水域類型顯示字串（詳細頁與地圖面板共用）。 |
| `DiveLog+SourceFormatDisplay.swift` | 來源格式顯示名稱（詳細頁與地圖卡片共用，2026-12-19 W-05）。 |
| `DiveTimeDisplay.swift` | 自由潛水時間「分＋秒」顯示與讀屏文字（2026-12-19）。 |
| `GasMix+LocalizedDisplay.swift` | 氣體混合顯示名稱。 |
| `ImportExtraDisplay.swift` | 「原始匯入資料」值轉可讀文字（v1.4 C）。 |

> **2026-12-19 修正**：本表原列 `Extensions.swift`，本 repo 實測（`find -name Extensions.swift`）不存在，已移除；其餘檔案依 `ls JD2Core/Utilities` 補齊。

### Services

- `PurchaseManager.swift` — StoreKit 2 IAP 管理，`@Observable`，提供 `isPremium` 狀態給全 App
- `AppLanguageManager.swift` — App 內語言切換
- `ReviewPromptPolicy.swift` — 系統評分邀請時機（v1.5）
- `UserLocationProvider.swift` — 地圖「回到我的位置」定位

---

## SwiftData Schema

實際欄位（核對 `DiveLog.swift` 現況，非 embedded 型別而是多數以字串/JSON 存儲，
供匯入器彈性寫入不同來源格式）：

```
DiveLog（@Model）
├── dateTime: Date
├── location: String
├── latitude / longitude: Double?
├── maxDepth: Double                    (公尺)
├── avgDepth: Double                    (公尺；0 = 未記錄，additive 欄位)
├── diveTimeSeconds: Int
├── entryTime / exitTime: Date?
├── gasMixJSON: String                  (GasMix enum 的 JSON 編碼，非 embedded)
├── waterTemperature: Double?           (攝氏；nil = 未記錄，C2 2026-09-07)
├── airTemperature: Double?
├── environmentType: String?            ("seawater"/"freshwater"；nil = 未記錄；"altitude" 為舊標籤)
├── surfacePressureBar: Double = 1.0    (高海拔環境用)
├── metersPerBar: Double = 10.0
├── weather / surfaceCondition / waterflow: String?
├── visibility: Double?                 (公尺)
├── wetsuitThickness: String?
├── weightTotal: Double?                (公斤)
├── cylinderMaterial / cylinderSize: String?
├── cylinderStartPressure / cylinderEndPressure: Double?  (bar)
├── notes: String = ""
├── profileSamplesJSON: String = "[]"   (JSON 編碼 [DiveProfileSample]，短 key t/d/w)
├── sourceFormat: String = "manual"     (匯入來源格式標記)
├── diveMode: String = "scuba"          ("scuba"/"free"/"snorkel")
├── importExtrasJSON: String = "{}"     (匯入來源無對應欄位的原始資料 dump)
├── diveNumber: Int?                    (潛水編號，只有水肺；v1.5 schema V1_5)
├── createdAt / updatedAt: Date
```

`DiveProfileSample`（非 `@Model`，profileSamplesJSON 內嵌結構）：
`timeSeconds` (t) / `depthMeters` (d) / `waterTemp?` (w)。

> ⚠️ `buddy` 欄位已於 commit `56dc1a3` 移除（v1.0 schema breaking change）。
> 模擬器如有舊資料需 Erase All Content and Settings。所有 v1.1 新增欄位皆為
> additive + 有預設值，lightweight migration 即足夠。

---

## UI 架構

### iOS：TabView

```
MainTabView (TabView)
├── Tab 0: LogbookContainerView
│   ├── DiveLogListView
│   ├── DiveCalendarView
│   └── DiveLogDetailView
├── Tab 1: MapView (MapKit)
├── Tab 2: ImportWizardView (3 步驟精靈；v1.1 改版格式清單以匹配新解析器)
└── Tab 3: SettingsView
```

### macOS：NavigationSplitView

```
MainTabView (NavigationSplitView)
├── Sidebar: Logbook / Map / Import / Settings
└── Detail:
    ├── Logbook → MacLogbookSplitView (HSplitView)
    │   ├── 左欄: List / Calendar
    │   └── 右欄: Detail / Empty state
    ├── Map → MapView
    ├── Import → ImportWizardView
    └── Settings → SettingsView
```

---

## 廣告架構

- `AdBannerView`：`UIViewRepresentable` 包裝 GoogleMobileAds `BannerView`（SDK v11）
- `PremiumAwareAdBanner`：封裝 Premium 判斷，Premium 用戶自動隱藏
- 廣告版位：Logbook 底部、Settings 底部、Import 底部、Map 空狀態
- macOS：廣告完全不渲染（`#if os(iOS)`）

---

## 多語系

- 使用 `Localizable.xcstrings`（String Catalog，Xcode 15+）
- 18 種語言：`zh-Hant`、`zh-Hans`、`en`、`en-GB`、`ja`、`ko`、`fr`、`de`、`es`、`it`、`nl`、`pt-PT`、`id`、`ms`、`vi`、`th`、`el`、`hr`
- 語言切換：v1.1 起改為 **App 內建切換器**（`Services/AppLanguageManager.swift`，
  獨立於系統設定，SettingsView 內 Picker 選擇即時生效不需重開 App）。並非早期
  v1.0 規劃的「導向系統 iOS Settings」做法——採「四段式解法」（行程級
  `AppleLanguages` override／`.environment(\.locale)`／`localized(_:)` 手動查表／
  `UserDefaults` 持久化）同時涵蓋 SwiftUI 內容與 navigationTitle/tabItem 等系統
  層文字
- 空字串問題根治：改用 `Text(verbatim: "")` 避免產生空 key

---

## SPM 依賴

| 套件 | 來源 | 用途 |
|------|-----|------|
| `DiveKit` | local path `../../_JD2-family/DiveKit`（家族共用，policy `.full`） | 減壓演算法核心（Buhlmann/DiveEngine/DecoCalculator 等），現行版本見 `_JD2-family/F-02-COMPAT_MATRIX.md` |
| `DiveKitUI` | 同上 local path | 共用 UI 元件（`DiveProfileChartView`／`DiveStatCell` 等剖面圖/統計格） |
| `DiveImportKit` | local path `../../_JD2-family/DiveImportKit`（家族共用） | 全部 15 種格式解析器＋去重邏輯，本 repo 僅保留 `DiveImportKitAdapter.swift` 作為唯一 import 進入點 |
| `FitFileParser` | https://github.com/roznet/FitFileParser | Garmin FIT 二進位格式解析（DiveImportKit 內部依賴） |
| `GoogleMobileAds` | https://github.com/googleads/swift-package-manager-google-mobile-ads | AdMob SDK |
| `GoogleUserMessagingPlatform` | https://github.com/googleads/swift-package-manager-google-user-messaging-platform.git | AdMob 同意框架（UMP，目前已引入但程式碼未實際使用） |

---

## 與 DiveKit／DiveImportKit／家族的關係

本專案是 JD2 家族三個 App 之一。共用演算法核心與匯入解析器的事實來源分別是
`_JD2-family/DiveKit`／`_JD2-family/DiveImportKit`（ultra／immersion 亦引用，
見 `_JD2-family/F-02-COMPAT_MATRIX.md`）。

- **F5（2026-07-18）已完成**：`JD2Core/Algorithm/` 的本地 fork 整包刪除，改為
  `import DiveKit` 外部引用；`JD2Core/State/` 資料夾移除，三個型別上收進
  DiveKit 本體。本 repo 目前**無任何演算法拷貝**。
- **F6（2026-07-19）已完成**：全部 15 種格式解析器搬遷至 `DiveImportKit`，本
  repo 僅留 `JD2Core/Importers/DiveImportKitAdapter.swift` 作為唯一 import
  進入點。
- 發現演算法或解析器問題一律回對應 Kit 修（單一戰場，見 `../CLAUDE.md` 家族
  鐵律 3），不得在本 repo 繞道本地修改。

---

## 重要慣例

- **勿手動腳本編輯 `project.pbxproj`**（曾破壞檔案）
- 專案使用 `fileSystemSynchronizedGroups`：新增/刪除 `.swift` 檔自動進出 build
- `git index.lock` 殘留時：`rm -f .git/index.lock .git/HEAD.lock`（需在 Mac 端執行）
- 雙平台改動需明確標註 `#if os(iOS)` / `#if os(macOS)`
