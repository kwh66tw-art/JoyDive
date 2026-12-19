# 下一版送審檢查（2026-10-03 建立；**2026-10-06 送審收尾複核**，依 `app-store-submission-guide` §0 清單）

## ⏰ 下一版送審前必做（PM 2026-11-07 交代：下次送審時提醒）

| 項目 | 狀態 | 說明 |
|---|---|---|
| **iOS 英文關鍵字改成 v1.4 新組** | ⬜ | 11/07 PM 只改了 **macOS** 1.4 的英文關鍵字，**iOS 1.4 送審時仍是 v1.3 舊組**（`dive log,divelog,…,selam,lặn`）。關鍵字只能隨新版本更改 ⇒ 下一版建立 iOS 版本草稿時，把英文 Keywords 換成 `docs/APPSTORE_COPY.md` Keywords 段的現行組（並再確認 macOS 仍一致） |
| 日文「Dive Time」＝潜水時間 補驗 | 🟡 已改（`e56ed22`） | iOS 詳細頁已截圖；送審前補看**編輯頁**、**地圖潛點頁**、**macOS** 的日文版面是否截斷（同一個鍵）。**12/12 補驗**：iOS 編輯頁、地圖潛點頁（iPhone 17 模擬器）未截斷，`docs/screenshots/2026-12-12_term-recheck/01`、`02`；macOS（稽核版 bundle）編輯頁、地圖潛點面板未截斷，`05`、`06`；**最窄機型（SE）未驗** |
| 繁中「Ceiling」＝最淺深度 補驗 | 🟡 已改（`54c3b8a`） | iOS 剖面資訊列已截圖（無減壓，數值「—」）；送審前補看**有天花板數值時**與 **macOS** 的版面。**12/12 補驗**：iOS 有天花板數值（膠囊「14 m」，45′20″）未截斷，`docs/screenshots/2026-12-12_term-recheck/03`。資料＝家族樣本 `Subsurface/test40-42.xml` 的 81.5 m 減壓潛水另存副本、改單一空氣（原檔多氣體會被判未知氣體而不重放），副本只放模擬器與稽核版、不入庫；macOS（稽核版）「最淺深度」膠囊「13 m」（46′40″）未截斷，`04`；測後稽核版資料庫已還原、正式資料庫 SHA-256 前後一致 |
| **P23 隱私政策「刪除 App 即刪除所有資料」措辭** | ⬜ 待 PM 裁示 | PM 11/15：**下一版上架前再決定**。只對 App 內資料庫成立；使用者自行匯出的 JSON 備份（`fileExporter`）與裝置備份不在 App 控制範圍。若補「自行匯出的備份檔需另行刪除」：`logbook/privacy.md` 三語都要改，改完重推 GitHub Pages 才生效（`docs/reports/R-2026-11-14-P4a對外宣稱證據表.md` P23、注 3） |
| **macOS 日誌分頁工具列位置亂跳：修正＋What's New 寫入** | 🟡 已修（12/12；按鈕在標題左側，PM 接受）；What's New 三語草稿已寫（`APPSTORE_COPY.md`「下一版」段），待 PM 定稿 | PM 11/15：下一版修正，**What's New 三語要提到這項修正**。現象與截圖見 `docs/KNOWN_ISSUES.md`「macOS 日誌分頁工具列位置亂跳」列（`docs/screenshots/2026-11-15_macOS-toolbar-jump/`）；修完補拍同四種狀態（有選取／無選取／日曆／再選取）對照 |
| **A19 What's New／說明「依潛伴、標籤搜尋」措辭** | ⬜ 待 PM 裁示 | PM 11/15：**下一版上架前再決定**。潛伴與標籤只搜匯入檔的 `importExtras`，手動紀錄沒有這兩個欄位；是否寫明「適用於匯入的紀錄」（`docs/reports/R-2026-11-14-P4a對外宣稱證據表.md` A19、注 4）；改的是下一版的 What's New／說明文案 |
| **系統評分邀請：真機與 macOS 實機看一次＋What's New 是否提及** | ⬜ | 2026-12-12 已實作（`ReviewPromptPolicy`）；iOS 模擬器兩條路徑皆出現系統評分視窗（`docs/screenshots/2026-12-12_review-prompt/`）。**macOS 只驗編譯、未實機看視窗**；TestFlight／正式版受系統頻率限制，可能不顯示屬正常。What's New 是否寫這項由 PM 決定。 |
| **潛水編號＋自動編號設定：PM 真機重驗**（2026-12-12／13／14 實作） | 🟡 進行中 | iPhone 12-13 已還原 1.4 資料、裝新版（A1–A3 舊版已過，A3 重裝後開關維持關）。待驗：A4（會清資料）、E1、E2、F1、F4；12-13 新規則（#58→#59 只推連號到空號、1/15 填 #12 被擋／填 #11 往後推、留空依日期帶號、列表右上 #N）；12-14 灰字提示（Mac 編號、潛水時間 45、最大深度 0.0、「–」各欄）與編輯清空潛水時間擋存。**未驗證**：大於後一筆的擋存提示框（灰字號碼隨入水時間更新：12-14 模擬器 ✅，截圖 14；擋存提示框 12-19 macOS 實機 ✅，`docs/screenshots/2026-12-19_mac-verify/06b`；iPhone 真機仍待 PM）。規格 `docs/decisions/D-2026-12-12-潛水編號規格.md` |
| **「留空／匯入依日期位置帶號」** | ✅ PM 2026-12-14 定案（決策檔補充五） | 沒空號 ⇒ 往後推＋跳提醒；模擬器新增留空驗過（截圖 15、16）；**匯入路徑的提醒只有單元測試，未在畫面上驗** |
| **12-16 稽核修正＋殘氮前導鏈（`881e868`）畫面驗證** | 🟡 | PM 12-16 回報 Mac 4 項 OK（匯入編號提醒、編輯清空編號擋存、編輯改號提示、DEBUG「檢查編號順序」）。**12-19 Mac 實機補驗 ✅**（`docs/screenshots/2026-12-19_mac-verify/` 04、05）：選檔視窗可選 `.zip`／`.db`（R-08）；詳細頁日期不明說明句。**未驗證**：編輯存檔失敗提示（R-06，難觸發，僅程式審查）。測試 299/0/1；inject 兩處皆 RED（prefix 還原、拿掉閉氣排除） |
| **v1.5 新字串補其餘 15 語** | 🟡 12-19 草稿已補（`29bd95b`、`c5851c7`；目前 462 條／35 鍵 `needs_review`，含 R-10／R-11 誤譯修正與 `Duration: %@`），待 PM 審稿 | 潛水編號、慶祝卡片、自動編號設定、12-13 兩句新提示、12-14 編號提示七句（補充五～九）、12-16 兩句（「無法儲存這筆潛水…」、詳細頁「日期不明…未納入先前的潛水」），目前只有 en／en-GB／zh-Hant／ja；其餘語言顯示英文。比照 v1.4：草稿 `needs_review`、PM 審完才改 `translated` |
| **What's New v1.5：潛水編號／評分邀請是否寫入** | ⬜ 待 PM 定稿 | 草稿在 `docs/APPSTORE_COPY.md`「下一版」段（工具列修正已寫）；潛水編號尚未寫入 |
| **12-19 稽核第二／三組＋自潛分＋秒（`29bd95b`、`c5851c7`）畫面驗證** | 🟡 | iOS SE 希臘文已截圖 `docs/screenshots/2026-12-19_audit-R09/01–05`（重編號提示、自潛秒欄、深度超範圍紅字擋存、列表／詳細頁「45s」）；`run_tests.sh logbook` 308/0/1；inject 3 處 RED。**12-19 macOS 實機（audit、希臘文、最窄寬度）✅**：重編號提示＋重編結果、深度超範圍擋存＋自潛秒欄、列表／詳細頁「45s」、大於下一筆擋存（`docs/screenshots/2026-12-19_mac-verify/`，`69893e4`）。**未驗證**：地圖地點卡自潛時間（同函式，未截圖）、PM 真機 |
| **App Icon 改 JD（`72fc7ce`）** | 🟡 | 決策 `docs/decisions/D-2026-12-19-App-Icon改JD與Icon-Composer分層.md`；送審前用 Release 產物確認 iOS／macOS 圖示（一般／深色／著色、Dock） |
| **UNIT_FORMAT 空格（多語校閱時帶到）** | ⬜ | 列表統計「83h 12m」「41,8 m」、水肺「36 min」有空格（`_App管理/UNIT_FORMAT.md` 規則 1）；家族總指揮 12-19 記錄，非 12-19 批次範圍 |
| **商店頁電腦錶品牌字樣（宣傳文字、描述）** | ⏳ PM＋法務 | 家族規定：對外不得寫電腦錶品牌或型號（含「支援匯入某品牌」）；現行 `APPSTORE_COPY.md` 三語含 4 個品牌名。只寫檔案格式算不算品牌待定。見增長計劃 §2 第 10 條 |
| **zh-Hant／ja 關鍵字「減壓／減圧」** | ⏳ PM | 總指揮建議移除（易被理解為提供減壓指引；潛水安全層級）。增長計劃 §6 第 8 項 |
| **ASC 支援／隱私權網址換成產品頁** | ⏳ 上架後 | 順序固定：隱私權頁搬進 `https://joydive.pages.dev/joydive-lb/`（AGY 建置、Claude 稽核）→ 通過 G5-b → PM 改 ASC 兩個網址並確認 → 舊網址下線 → repo 改私人（家族決策 2026-12-19） |
| **版號 1.5（6）** | ⬜ | 目前產物仍 1.4（5）；6 組 build setting 改完以 Release 產物 `defaults read` 驗證 |
| **App 顯示名稱改 JoyDive-lb** | ⬜ 另案 | 家族總指揮 12-19 記錄：主畫面、分享表、狀態列返回鍵仍顯示「JoyDive²」（`docs/screenshots/2026-12-19_mac-open-file/09`、`11`）；v1.5 送審時改為 JoyDive-lb。改名範圍（顯示名稱、InfoPlist 各語、商店名稱）另案規劃，改完以 Release 產物 `defaults read … CFBundleDisplayName` 驗證 |
| **E2 系統開啟檔案直接匯入（未提交）** | 🟡 | 驗證紀錄 `docs/screenshots/2026-12-19_mac-open-file/README.md`（Mac a–d、iOS g／h 皆 ✅）。**未驗證**：iOS 選檔第一次點按鈕沒出現選檔器是否為退化（無 `dc8afcf` 對照）；Finder「種類」欄畫面；17 語「Dive Log File」`needs_review`。**已定案**（PM 12-19，經家族總指揮轉述）：.fit／.dat／.db／.sqlite／.sql 只用選檔匯入、不註冊雙擊。✅ 定案（PM 12-19，經家族總指揮轉述）：通用副檔名分享時也列出本 App，接受，維持 Alternate 註冊 |

## v1.4 送審前待辦（2026-11-04 起累積；送審當天逐項以指令／實機查證）

| 項目 | 狀態 | 驗證方式 |
|---|---|---|
| **TestFlight 覆蓋升級首次啟動不卡**（PM 11/04 實機：Xcode 安裝 v1.4 到 iPhone 16（既有 71 筆）後第一次啟動，整個畫面卡在日誌頁 10–20 秒，重開不再卡；模擬器全新安裝 0 筆、既有 105 筆皆未重現） | ✅ PM 2026-11-07 結案 | **結果（PM 11/07 實機）**：同一支 iPhone 先回到 App Store v1.3＋v1.3 時期資料 → TestFlight 安裝 1.4（5）Release 升級 → 第一次啟動無延遲、升級 OK ⇒ 11/04 卡頓非 Release 遷移所致（歸因於 Xcode 偵錯器／Debug 建置，未個別量測）。上傳：Xcode Organizer 11/07，PLA 更新同意後成功（iOS 與 macOS 1.4（5）皆 Uploaded to Apple；macOS 14:11）；警告僅 GoogleMobileAds／UserMessagingPlatform 缺 dSYM（第三方預編框架，只影響該 SDK 內當機符號化）。以下為原紀錄：**候選（皆未量測）**：① Xcode 偵錯器首次附掛；③ Xcode 裝的是 **Debug** 建置（DiveKit 等未最佳化，啟動時任何重活都比 Release 慢很多）；② v1.4 首次資料庫遷移——v1.3→v1.4 為 **lightweight 遷移**（`DiveLogSchema.swift:211`，三段皆 lightweight），71 筆一般為毫秒級，**可能性較低**（推論，總指揮 11/04）。**驗證**：iPhone 先留 App Store v1.3＋既有資料 → 不經 Xcode，用 TestFlight（Release）升級到 v1.4 → 第一次啟動計時、確認可點分頁。TestFlight 為 Release ⇒ 同時排除 ①③。**不卡** ⇒ 結案。**仍卡 ⇒ 先量測再提案，不先猜做法**：Release 實機用 Instruments Time Profiler（或 `os_signpost` 包住 `ModelContainer` 建立與首頁 `.task`）量一次，看卡在哪一段；量完才提案（若卡在遷移，再提「背景遷移＋顯示準備中」），PM 決定後再改 |
| 上架截圖 v1.4（英／繁中／日） | ✅ 備妥，待 PM 上傳 ASC | **PM 11/07 重做：構圖比照 ASC 上 v1.3 現行截圖**（唯讀查看；iPhone 6 張、Mac 5 張／語言，三語各自在地化）。iPhone 6.9 吋 1320×2868 各 6 張（列表、詳細＋剖面拖曳後組織負荷、地圖、匯入、日曆、新增潛水）：`docs/screenshots/v1.4-appstore-iphone-6.9/`；Mac 1280×800 各 5 張（列表＋詳細＋組織負荷、地圖、匯入、日曆、新增潛水）：`docs/screenshots/v1.4-appstore-mac-1280x800/`。**詳細頁用 PM 真實潛水紀錄**：蘭嶼母雞岩外礁（29.7 m／36 min／空氣，UDDF；取自 PM Mac 正式 store 的唯讀複本，用完即刪），拖曳到 25′26″（iPhone）／25′50″（Mac）＝快組織 6 格黃、免減壓 1′／2′；同潛旅另放玉女岩、母雞岩兩筆真實剖面。正式 store 另一筆「綠島石朗」查為 CCR 測試檔改名（裝置序號 01234567、水溫 4 °C）⇒ 不採用。其餘資料＝稽核機 store 複本去測試列與 trimix、補剖面（84 筆）。iPhone 用 `JD2-LB-Shots`；Mac 用 audit bundle＋淺色，拍後 audit store 還原 SHA-256 相同、正式 store SHA-256 前後相同。v1.3 Mac 日曆開著年月選擇器——該浮層單獨截窗時背景呈灰色方塊 ⇒ 改拍未開選擇器。已知：繁中／日文「69h 8m」「min」未在地化（既有行為）；匯入頁含廠牌名（App 本身畫面） |
| ASC 1.4 草稿（iOS＋macOS） | ✅ PM 2026-11-07 已送審（iOS＋macOS）；✅ **2026-11-08 PM 通知已上架** | 11/07 App-lb 經 Chrome 操作（PM 授權）：建立 iOS 1.4、macOS 1.4；三語截圖（iPhone 6.9 吋 large display 各 6、Mac 各 5，舊圖 Remove All 只移出草稿）；三語 What's New；建置 1.4（5）。逐語言切換讀回：截圖張數、What's New 開頭、Build 欄、Save 灰（無未存變更）。⚠️ App Review 備註仍是 v1.2 退件舊說明，待 PM 刪改 |
| 隱私政策（`logbook/privacy.md`） | ✅ 已改、已推送（`4412465`），線上頁 11/07 讀回三語已更新 | 11/07 審查：v1.3 送審（`125a85b`）後 plist／entitlements／xcprivacy／Package.resolved 無變更，新程式無網路／分享／分析呼叫；定位改為只在按「回到我的位置」時抓（`cd9ecc8`），政策寫法仍正確。修正（PM 裁示 a＋2）：刪「廣告不個人化」（程式 `AdBannerView.swift:37` 無此設定）、廣告段標「僅 iOS」並寫 Mac 版不含 AdMob（Mac 產物 0 筆／iOS 11 筆）、更新日 11/7。ASC 隱私問卷不需改 |
| 英文關鍵字 | 🟡 PM 11/07 定案；**只有 macOS 已改，iOS 仍為 v1.3 舊組**（PM 11/07 已送審；下一版補改，見本檔最上段） | `docs/APPSTORE_COPY.md` Keywords 段（95 字元）；查證方式與證據等級寫在該段 |
| macOS 匯入頁上架截圖重拍（多了 ATMOS FIT） | ✅ 結案 | PM 11/05 確認 OK（總指揮轉述） |
| 新字串補 14 語＋審稿 | ✅ PM 2026-11-07 審核通過，26 鍵 `needs_review` → `translated`（391 條，值 0 變動） | 11/05：16 鍵補 14 語草稿（210 條 `needs_review`）；`+%lld more` 改依數量變形（18 語，Release 產物實測 hr 1／2／5／21 ⇒ one／few／other／one）；C 組 8 鍵維持 `needs_review`。重掃（非 `shouldTranslate=false`、缺語言者）只剩派工排除的 Sustained Ascent ×2、Developer Tools、AL100、符號鍵。審稿表 `docs/reports/R-2026-11-05-v1.4翻譯審稿對照表.md`；**PM 審完才改 `translated`** |
| 版號 1.4（5） | ✅ | 6 組 build setting 全改（`project.pbxproj` `grep -c 'MARKETING_VERSION = 1.4'`＝6、`CURRENT_PROJECT_VERSION = 5`＝6）；Release iOS／macOS 產物 `defaults read` ⇒ `CFBundleShortVersionString`＝1.4、`CFBundleVersion`＝5 |
| F18 `MockDataSeeder` 不進 Release | ✅ | 整檔包 `#if DEBUG`。Release 執行檔 `grep -a -o MockDataSeeder`：修前 iOS 17／macOS 34 ⇒ 修後 0／0（對照組 `No matching dives` 修前修後皆 1／2） |
| F19 `.xcstrings.backup` 不出貨 | ✅ | `git rm`（歷史仍可取回）。Release 產物 `find -name '*.backup'`：修前 iOS 1／macOS 1 ⇒ 修後 0／0 |
| What's New v1.4 三語 | ✅ PM 2026-11-07 定稿（內文不改；不加環境「未記錄」句） | `APPSTORE_COPY.md` 三處 v1.4 段 |
| 11/05 介面變更（iOS 詳細頁「…」選單、編輯／新增 sheet ✕／✓、篩選圖示無外框＋啟用強調色、列表標題 18 語＝「Logbook」、冗字 16 處、日文匯入用語） | ✅ | SE 模擬器截圖 `docs/screenshots/v1.4-L10N-layout/15`–`25`；PM 11/05 iPhone 實機：「…」→刪除跳出確認正常、希臘文／德文列表捲動後小標題完整；`run_tests.sh logbook` 249／0／1（commit `01be146`、`6a9be55`、`cfca736`） |
| v5 圖示外觀（iOS 一般／深色／著色、Mac Dock） | ✅ | PM 11/04 iPhone 實機截圖；Mac Dock PM 11/04 Mac 實機截圖，經總指揮轉述 |

## 2026-10-10 送審前再複核（10/07 之後：送審前 7 項＋PM 追加；以指令查證）

| 項目 | 結果 | 驗證 |
|---|---|---|
| Release 建置 | ✅ rc=0、0 error、BUILD SUCCEEDED | `xcodebuild -configuration Release -destination generic/platform=iOS CODE_SIGNING_ALLOWED=NO`（獨立 DerivedData） |
| 版號 | ✅ 1.3（4） | 產物 `defaults read`：`CFBundleShortVersionString`=1.3、`CFBundleVersion`=4 |
| 加密宣告 | ✅ NO | 產物 `ITSAppUsesNonExemptEncryption`=0 |
| 廣告 ID | ✅ 正式 4 個、測試 0 個 | Release 執行檔 `strings`（`GADApplicationIdentifier` 為正式值） |
| Privacy Manifest | ✅ 3 份（App＋AdMob＋UMP） | `find *.xcprivacy` |
| ATS | ✅ 不變（`…ForMedia`、`…InWebContent`；無 `NSAllowsArbitraryLoads`） | 產物 `plutil -p Info.plist` |
| 網路／隱私問卷 | ✅ 不變（`URLSession` 0 次） | `grep` |
| Support／Privacy URL | ✅ HTTP 200 | `curl -L https://kwh66tw-art.github.io/JoyDive/logbook/privacy` |
| 共用層 | ✅ DiveKit **v9.3.0**／DiveImportKit **v0.7.8**（HEAD＝tag） | `git describe` |
| 測試 | ✅ App-lb **171／0／1**；DiveKit 572／0／0；DiveImportKit 406／0／0；App-u phone 45、watch 175、App-i 63（皆 0 失敗） | `run_tests.sh` |
| 新增使用者可見字串 | ✅ 2 條、18 語齊（多氣體／循環呼吸器鎖住說明；「設為水肺才能選氣體」）；另 1 鍵改格式 `Nitrox O2: %@ percent`（18 語 %d→%@） | Release 產物 de／ja／hr／zh-Hant `Localizable.strings` 皆含新鍵；全目錄格式符號與鍵 0 不符 |
| 10/07 之後新增行為 | 編輯頁氣體保留原值／百分比不取整、未知氣體模式空白與多氣體鎖住、新增潛水不選模式、自由潛水／浮潛不顯示氣體、潛水時間不截整分、App 內語言殘留修正（約 110 處）、短潛水秒軸、ATMOS FIT 匯入 | 決策 §十九、§二十二、§二十三 |
| 模擬器目視 | ✅ 克羅埃西亞文（系統繁中）：列表、新增、編輯、詳細、匯入、選單、剖面讀數無中文殘留；編輯頁各情境；ATMOS FIT 匯入。Ceiling 膠囊、Mac ⓘ：PM 確認；UDDF 逐點水溫：PM 確認（ATMOS） | iPhone Air 模擬器 |
| What's New | ✅ 三語加 ATMOS FIT 一句（PM 10/10） | `APPSTORE_COPY.md` |
| App 類別（PM 10/10 追加） | ✅ `public.app-category.sports`；**ASC 主類別 2026-10-10 由 App-lb 在建立 1.3 版本草稿後改為 Sports（改類別須先有新版本），重載後讀回 `SPORTS`，PM 10/18 確認** | Release 產物 macOS／iOS `plutil -extract LSApplicationCategoryType` 皆為 `public.app-category.sports` |
| 英文關鍵字（PM 10/10 追加） | ✅ 只放各國潛水日誌用詞，100 字元／114 bytes；✅ ASC 以字元計（10/10 實測，剩餘 0） | `APPSTORE_COPY.md` Keywords |
| 說明文（PM 10/10 追加） | ✅ 手動記錄句去掉 GPS 座標、氣體混合→氣體；品牌加 ATMOS（三語） | `APPSTORE_COPY.md` |
| ASC 上傳、問卷、送審 | PM | — |

## 2026-10-07 送審前再複核（10/06 之後又改了匯入與顯示；以指令查證）

| 項目 | 結果 | 驗證 |
|---|---|---|
| Release 建置 | ✅ rc=0、0 error | `xcodebuild -configuration Release generic/platform=iOS CODE_SIGNING_ALLOWED=NO` |
| 版號 | ✅ 1.3（4） | 產物 `defaults read` |
| 加密宣告 | ✅ NO | 同上 |
| 測試廣告 ID | ✅ 0 個 | Release 執行檔 `strings` |
| Privacy Manifest | ✅ 3 份（App＋AdMob＋UMP） | `find *.xcprivacy` |
| 共用層 | ✅ DiveKit v9.2.0／**DiveImportKit v0.7.6**（10/06 起 v0.7.3～v0.7.6：匯入稽核、逐點水溫、Subsurface XML 多氣瓶） | `git describe` |
| 測試 | ✅ **165／0／1** | `run_tests.sh logbook` |
| 新增使用者可見字串 | ✅ 無（「未知氣體」沿用既有 18 語字串） | 本輪程式改動未新增 `localized` 鍵 |
| 10/06 之後新增行為 | SDE 0 °C 遷移、逐點水溫、Subsurface XML 舊資料不可信、改氣體＝確認、不可信顯示「未知氣體」、原始匯入資料隱藏內部標記 | 決策 §十三～§十八 |
| 模擬器匯入目視 | ✅ 4 格式（§十七）；「未知氣體」列表／詳細頁截圖 | iPhone Air 模擬器 |
| ASC 上傳、問卷、送審 | PM | — |

## 2026-10-06 收尾複核（以指令查證；舊內容保留於下方）

產物：Release `generic/platform=iOS`（`CODE_SIGNING_ALLOWED=NO`，BUILD SUCCEEDED）＋ Debug 模擬器。

| 項目 | 結果 | 驗證 |
|---|---|---|
| 版號 | ✅ 1.3（4） | Release 產物 `defaults read`：`CFBundleShortVersionString`=1.3、`CFBundleVersion`=4 |
| 加密宣告 | ✅ `ITSAppUsesNonExemptEncryption`=NO | 同上（值 0） |
| Privacy Manifest | ✅ 產物內含 App 自己的 `PrivacyInfo.xcprivacy`（＋AdMob／UMP 各一） | `find *.xcprivacy` |
| 理由碼 `CA92.1` | ✅ **已對 Apple 官方原文核對**：「access user defaults to read and write information that is only accessible to the app itself」，不得讀其他 App／系統寫入的資訊 | Apple 文件 JSON（`nsprivacyaccessedapitypereasons`）。App 的 UserDefaults 只讀寫自己的鍵；`AppleLanguages` 只**寫入**本 App 網域（`AppLanguageManager.swift:59`）、未讀系統值 |
| 其他 Required Reason API | ✅ 無 | `grep` App＋兩 Kit：檔案時間戳／開機時間／磁碟空間／鍵盤 皆 0 次；無 App Group |
| ATS | ✅ AdMob 官方寫法 | 產物：`NSAllowsArbitraryLoadsForMedia`、`…InWebContent`；無 `NSAllowsArbitraryLoads` |
| 廣告 ID | ✅ Release 為正式 ID | Release 執行檔 `strings`：正式 ID 4 個、測試 ID 0 個 |
| 隱私問卷一致性 | ✅ 與 v1.2 過審狀態相同，無需改 ASC | 無網路請求程式碼（`URLSession` 0 次）；AdMob 仍為預設 `Request()`、未傳定位；無 ATT／IDFA |
| 定位權限說明 | ✅ 18 語 | Release 產物各 `.lproj/InfoPlist.strings` 含 `NSLocationWhenInUseUsageDescription`（抽查 de／el／ja／vi） |
| 翻譯 | ✅ 18 語補齊（原 #6） | `V1_3_WORK_PLAN.md` §九；`babd78b` |
| 共用層 | ✅ DiveKit v9.2.0（HEAD＝tag）；DiveImportKit v0.7.2（HEAD 多一個純 `CLAUDE.md` 文件提交，`Sources` 與 tag 無差異） | `git describe`／`git diff --stat v0.7.2..HEAD -- Sources` |
| 測試 | ✅ 155／0／1 | `run_tests.sh logbook`（10/06） |
| Support／Privacy URL | ✅ HTTP 200 | `curl -L` |
| 匯入流程手動走一次 | ✅ PM 10/05 模擬器 26 檔 | — |
| What's New | ✅ 三語定稿 | `APPSTORE_COPY.md` |
| ✅ **隱私權政策的「定位」段與實際用途不符**（10/06 PM 同意修正，三語改為「設定開啟後、僅用於地圖顯示目前位置」，更新日期 2026-10-06） | ✅ 已改並 push | 政策三語（`logbook/privacy.md:38／133／228`）寫「只在您選擇**記錄潛點 GPS 座標**時請求定位」；實際只用於**地圖「回到我的位置」**，且須在設定開啟（`UserLocationProvider.swift` 檔頭、`MapView.swift:40`）。v1.2 已是如此且過審，但 5.1.1(i) 要求政策說明用途。改 `privacy.md` 並 push 即更新公開網頁（對外動作） |
| ASC 上傳、問卷、送審 | PM | — |

---

## 2026-10-03 原始清單

> 狀態以指令查證：建置產物 `Debug-iphonesimulator/JoyDive².app`（`defaults read`、`find *.xcprivacy`），原始碼 `grep`。
> Kit 已凍結（DiveKit v9.2.0／DiveImportKit v0.7.1，2026-10-04 晚重新凍結）。

## 🔴 需要處理（送審前）

| # | 項目 | 現況（查證） | 建議 |
|---|---|---|---|
| 1 | ✅ **Privacy Manifest**（§4）——2026-10-03 已補 `JD2-Logbook/PrivacyInfo.xcprivacy` | App 本身**沒有** `PrivacyInfo.xcprivacy`；產物裡只有 AdMob 兩個 SDK 自帶的。App 用到 `UserDefaults.standard`（6 個檔；無 App Group 存取、無檔案時間戳／開機時間／磁碟空間 API；兩個 Kit 皆未用到） | 新增 App 的 `PrivacyInfo.xcprivacy`：`NSPrivacyAccessedAPICategoryUserDefaults`＋理由 `CA92.1`（只讀寫本 App 自己的資料）。**理由代碼送審前對官方頁面再核一次** |
| 2 | ✅ **加密宣告**（§5）——2026-10-03 已加 `ITSAppUsesNonExemptEncryption = NO` | `ITSAppUsesNonExemptEncryption` 不在 Info.plist、產物也沒有 ⇒ 每個新 build 會卡 TestFlight「Missing Compliance」 | 加 `ITSAppUsesNonExemptEncryption = NO`（只用系統 HTTPS）；法國上架另需宣告表（§5 特例），沿用 v1.2 做法 |
| 3 | ✅ **版號**——PM 定 1.3（4），已改 | 產物 `CFBundleShortVersionString` 1.2、`CFBundleVersion` 3 | 改 1.3（4）——**版本號由 PM 定**；改完用 `defaults read` 驗產物 |
| 4 | ✅ **關鍵字**（§1 2.3.7）——PM 2026-10-03：移除品牌、台灣／日本在地化、其餘用英文組；已寫入 `APPSTORE_COPY.md`（繁中／日文副標 PM 2026-10-03 定稿） | 現行含 Shearwater／Garmin／Suunto／Subsurface | 依 `docs/KEYWORDS_NEXT_DRAFT.md`（待 PM 審） |
| 5 | ✅ **What's New**（§1 2.3.12）——三語草稿已寫入 `APPSTORE_COPY.md`（準確度＋連續潛水並列、不寫因果） | — | 需寫明演算法係數改正：v1.2 標示 ZHL-16C 實為 ZHL-16B a 係數（`_JD2-family/decisions/2026-10-03_App-lb重放輸出差異回顧-v1.2對現行.md` §四草稿，待 PM） |
| 6 | ⏸ **免責句其餘 14 語**（PM：上架前一次做） | ⓘ 說明頁 Bühlmann 句只有英／en-GB／繁中／日 | 缺翻譯會退回英文原文；要不要補由 PM 定 |
| 7 | ✅ **複數字串**——查證已於 2026-09-02 R-050（`efe4e42`）修好，清單為過期紀錄；全目錄再掃一次，使用者可達畫面無殘留 | ⚠️ 隱藏中的備份功能有 `"Imported %d dives, skipped %d duplicates."`（en／de／hr 單複數錯）——**備份功能重新開放前要修** |

## 🟡 確認即可

- **ATS**：`NSAllowsArbitraryLoads`／`…ForMedia` 皆為 true。v1.2 已過審；若用不到可移除以降低審核問答——需確認 AdMob 是否仍需要。
- **隱私問卷**（§3.1）：AdMob（`GADApplicationIdentifier`）＋定位（`NSLocationWhenInUseUsageDescription`）——問卷與 manifest 要一致；v1.2 曾因 5.1.2(i) 被拒，修正紀錄見 `CHANGELOG.md` 2026-07-28。
- **Support URL**：`https://…/logbook/privacy`（真網頁，非 mailto）✅。
- **測試**：`run_tests logbook` **150/0/1** ✅（2026-10-04 夜，DiveKit v9.2.0；147＋新增 3 支資料庫開啟失敗測試）。
- **升級**：v1.2→v1.3 模擬器實測通過（見 `docs/V1_3_WORK_PLAN.md` §七）。
- ❌ **實機／模擬器走一次匯入流程**：2026-10-04 模擬器嘗試未成（檔案選擇器看不到測試檔）——**待 PM 手動驗一次**（匯入→關閉精靈）。✅ **後續已完成：2026-10-10 模擬器以「檔案」App 選檔匯入多次、關閉精靈不閃退（`V1_3_WORK_PLAN.md` §七 P0-3）**。

## 🟡 PM 判斷（2026-10-03 新增）

- **說明文與宣傳文字仍提到 Garmin、Suunto、Subsurface**（三語）。Apple 一般允許在說明文寫「相容於某格式」，
  但艦隊紅線是「對外文件不得提品牌」——這兩者怎麼取捨需 PM 決定（關鍵字已移除）。
  ✅ **PM 2026-10-03 裁示：說明文與宣傳文字保留**（格式相容性說明；關鍵字仍不放品牌）。
