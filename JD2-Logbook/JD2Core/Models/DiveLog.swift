// DiveLog.swift — JD2Core/Models/DiveLog.swift
// v1.0 INITIAL
//
// 潛水日誌數據模型，用於記錄單次潛水的完整信息
// 與 SwiftData 整合，支援本地持久化

import Foundation
import SwiftData
import DiveKit

// MARK: - 剖面樣本

/// 單一深度剖面樣本點
/// 使用短 CodingKey（t/d/w）節省 JSON 體積（一次潛水可能數百個樣本）
struct DiveProfileSample: Codable {
    let timeSeconds: Double     // 距潛水開始的秒數
    let depthMeters: Double     // 深度（公尺）
    /// 水溫（攝氏度）。v1.1 #4：additive optional，舊資料 / 無此欄位的匯入器解碼為 nil，優雅降級
    var waterTemp: Double?

    enum CodingKeys: String, CodingKey {
        case timeSeconds = "t"
        case depthMeters = "d"
        case waterTemp   = "w"
    }

    init(timeSeconds: Double, depthMeters: Double, waterTemp: Double? = nil) {
        self.timeSeconds = timeSeconds
        self.depthMeters = depthMeters
        self.waterTemp = waterTemp
    }
}

// MARK: - 潛水類型

/// 潛水類型（dive mode）。
///
/// **為什麼需要這個欄位**：`Buhlmann` 模型假設潛水者在深度**持續呼吸環境氣體**
/// （Schreiner 方程的 Palv 就是這樣定義的）；閉氣潛水（自由潛水／浮潛）只有下水前
/// 的那一口氣。若把一筆有完整剖面樣本的自由潛水當成一般前導潛水放進殘氮鏈，模型會
/// 以為「這個人在 20m 持續呼吸了兩分鐘」，算出物理上錯誤且嚴重高估的氮負荷並顯示
/// 給使用者。DiveKit `DiveReplayEngine` 因此提供 `DiveInput.isBreathHold`：前導潛水
/// 為閉氣潛水時在建鏈階段直接濾掉，目標潛水本身為閉氣潛水則回報
/// `Anomaly.breathHoldTarget`。規格見
/// `_JD2-family/decisions/2026-08-22_重放連續潛水殘氮與前置判斷-設計.md` 第六之三節。
///
/// **rawValue 與 ultra 對齊**：ultra 的 `DiveLogEntry.diveMode` 使用
/// `"air"/"nitrox"/"gauge"/"free"/"snorkel"`。閉氣的兩個值（`free`／`snorkel`）
/// **字面完全相同**，未來跨 App 同步不需轉換。水肺側 Logbook 只用單一 `"scuba"`
/// ——ultra 的 air/nitrox/gauge 三者在 Logbook 是由 `gasMixJSON` 表達的，若在此
/// 再存一份氣體資訊會出現兩個可以互相矛盾的真相來源（例如 nitrox 潛水的
/// diveMode 寫成 "air"）。同步時 ultra 的 air/nitrox/gauge 一律收斂成 `.scuba`。
///
/// ⚠️ 型別名刻意是 `DiveLogMode` 而非 `DiveMode`：DiveKit 已有 public 的
/// `DiveMode`（潛水電腦設定模式 air/nitrox/free/gauge/snorkel/off，即 ultra
/// `diveMode` 字串的來源）。本檔 `import DiveKit`，同名會造成全 App 的解析歧義。
enum DiveLogMode: String, CaseIterable, Codable, Sendable {
    /// 水肺潛水（Logbook 的預設與絕大多數紀錄）
    case scuba
    /// 自由潛水
    case free
    /// 浮潛
    case snorkel

    /// 是否為閉氣潛水（→ DiveKit `DiveInput.isBreathHold`）
    var isBreathHold: Bool { self != .scuba }
}

@Model
final class DiveLog {

    // MARK: - 基本信息

    /// 潛水日期與時間
    var dateTime: Date

    /// 潛水地點名稱
    var location: String

    /// 潛水地點緯度（可選）
    var latitude: Double?

    /// 潛水地點經度（可選）
    var longitude: Double?

    // MARK: - 潛水參數

    /// 最大深度（公尺）
    var maxDepth: Double

    /// 潛水時間（秒）
    var diveTimeSeconds: Int

    /// 氣體配置（JSON 編碼的 GasMix enum）
    var gasMixJSON: String  // 臨時方案：存儲 GasMix 的 JSON 表示

    /// 水溫（攝氏度）。nil = 未記錄（本專案決定：語意＝真實樣本的最小值，零個真實
    /// 樣本 → nil；不得回填假預設值）。C2（2026-09-07）：本欄位原為非 optional，
    /// 沒有「未記錄」狀態可用，任何寫入路徑都必須生出一個數字（手動表單預填 28.0／
    /// init 預設 15.0／匯入繼承 Kit 常數），三者皆已隨本次變更移除或改為 nil 傳遞。
    /// 既有已儲存紀錄的舊編造值（15／28 等）**不做回溯清理**（PM 裁示，見
    /// `_JD2-family/decisions/2026-09-07_PM裁示-水溫序列與摘要分層處理.md` 五之二(c)）。
    var waterTemperature: Double?

    // MARK: - 環境信息

    /// 水域類型：`"seawater"`／`"freshwater"`；nil = 未記錄（v1.4 A1，PM 2026-10-26）。
    ///
    /// 原為非 optional、預設 `"seawater"`——DiveImportKit 解析器都不填此欄、手動新增也預設海水
    /// ⇒ 「海水」大多是 App 補的，分不出真海水或沒記錄。改 optional 與 `weather`、DiveImportKit
    /// `ParsedDiveLog.environmentType`（String?）一致；**不用 "unknown" 之類的哨兵字串**（App-u 同類
    /// 畫面 default 會顯示成海水，共用資料庫時是靜默錯）。
    ///
    /// - 既有紀錄**不回溯**：遷移後原值照舊（多數是補上的 "seawater"）。
    /// - **有值的紀錄絕不覆寫**：App-u／App-i 手錶寫入的值在簽章欄位內，改了驗章失敗；
    ///   nil 只來自「匯入本來沒有」或「新建時沒選」。
    /// - `"altitude"` 是**舊標籤**（編輯頁已移除此選項）：高海拔改由 `surfacePressureBar` 推導
    ///   （`isHighAltitude`），顯示層把它當成「水域未記錄」，見 `waterType`。
    /// - 重放**不讀**這個字串（只讀 `surfacePressureBar`／`metersPerBar`，見 `replayEnvironment`）。
    /// 決策：`docs/decisions/D-2026-10-26-環境欄位未記錄.md`。
    var environmentType: String?

    /// 海平面氣壓（bar），用於高海拔環境
    var surfacePressureBar: Double = 1.0

    /// 深度換算係數（m/bar）
    var metersPerBar: Double = 10.0

    // MARK: - 環境與條件詳細資訊

    /// 天氣狀況: "sunny", "cloudy", "rainy"（nil = 未記錄，匯入資料通常無此欄位）
    var weather: String?

    /// 氣溫（攝氏度，nil = 未記錄）
    var airTemperature: Double?

    /// 水面狀況: "calm", "slight", "moderate", "rough"（nil = 未記錄）
    var surfaceCondition: String?

    /// 水流強度: "none", "slight", "moderate", "strong"（nil = 未記錄）
    var waterflow: String?

    /// 能見度（公尺，nil = 未記錄）
    var visibility: Double?

    // MARK: - 時間詳細資訊

    /// 入水時間（可選）
    var entryTime: Date?

    /// 出水時間（可選）
    var exitTime: Date?

    // MARK: - 裝備信息

    /// 防寒衣厚度: "3mm", "5mm" 等（nil = 未提供，例如 dive computer 匯入）
    var wetsuitThickness: String?

    /// 配重總重量（公斤，nil = 未提供）
    var weightTotal: Double?

    /// 氣瓶材質: "aluminum", "steel"（nil = 未提供）
    var cylinderMaterial: String?

    /// 氣瓶規格：例如 "S80(12L)", "S63(8.6L)"（nil = 未提供）
    var cylinderSize: String?

    /// 氣瓶起始壓力（bar，nil = 未提供）
    var cylinderStartPressure: Double?

    /// 氣瓶結束壓力（bar，可選）
    var cylinderEndPressure: Double?

    // MARK: - 額外信息

    /// 潛水備註
    var notes: String = ""

    /// 深度剖面樣本（JSON 編碼）
    /// 格式：[{"t":10.0,"d":4.07},...] t=秒數, d=深度(m)
    /// SwiftData lightweight migration：有預設值，舊記錄自動補 "[]"
    var profileSamplesJSON: String = "[]"

    /// 源檔案格式: "UDDF", "SHEARWATER", "Garmin" 等
    var sourceFormat: String = "manual"

    /// 潛水類型（`DiveLogMode` 的 rawValue："scuba" / "free" / "snorkel"）
    ///
    /// v1.2：additive 欄位，SwiftData lightweight migration 自動補預設值 `"scuba"`
    /// ——Logbook 是水肺日誌，**既有資料一律視為水肺**，預設值使既有紀錄語意不變、
    /// `isBreathHold` 維持 false，重放行為與加欄位前完全相同。
    ///
    /// ⚠️ **已知限制：匯入路徑帶不進這個資訊。** DiveImportKit 的 `ParsedDiveLog`
    /// 目前沒有 dive mode 欄位，要接得改那個 Kit 與各解析器（家族鐵律：不得在本
    /// repo 修 Kit），因此**所有匯入紀錄一律落在預設值 `"scuba"`**，匯入的自由潛水
    /// 紀錄仍需使用者手動改成 free/snorkel 才會被排除在殘氮鏈之外。
    /// 已登錄 `V1_2_BACKLOG.md`「匯入自動帶入 dive mode」。
    ///
    /// 以 String 而非 enum 儲存：未知值（未來新增類型／他版本備份還原）解碼時由
    /// `diveModeValue` 優雅退回 `.scuba`，不會讓整筆紀錄讀不出來。
    var diveMode: String = DiveLogMode.scuba.rawValue

    /// 平均深度（公尺）。0 = 未記錄（匯入來源無此欄位）
    /// v1.1 #8：additive 欄位，SwiftData lightweight migration 自動補 0
    var avgDepth: Double = 0

    /// 匯入時無對應欄位的原始資料（裝置序號/韌體/buddy/tags 等），key-value JSON dump
    /// v1.1 #6/#7：additive 欄位，SwiftData lightweight migration 自動補 "{}"
    var importExtrasJSON: String = "{}"

    /// 潛水編號（Dive #）。v1.5（PM 2026-12-12，`docs/decisions/D-2026-12-12-潛水編號規格.md`）。
    /// - 只有水肺紀錄有編號（Q7）；自由潛水／浮潛一律 nil。
    /// - 依時間由舊到新、原則連續、允許跳號（Q3）；刪除不補號（Q4）。
    /// - 新紀錄（匯入／手動）依時間位置編號（PM 2026-12-13 修正 (b)）；規則集中在 `DiveNumbering`。
    /// - 匯入檔自帶的編號不寫這裡，只留在 `importExtrasJSON` 的 `diveNumber`（(c)）。
    /// optional：遷移後舊紀錄一律 nil，首次開檔由 `DiveNumbering.assignMissing` 依時間補號。
    var diveNumber: Int?

    /// 創建時間戳
    var createdAt: Date

    /// 最後修改時間戳
    var updatedAt: Date

    // MARK: - 初始化

    /// 建立新潛水日誌
    /// - Parameters:
    ///   - dateTime: 潛水日期時間
    ///   - location: 潛水地點
    ///   - maxDepth: 最大深度（公尺）
    ///   - diveTimeSeconds: 潛水時間（秒）
    ///   - gasMixJSON: 氣體配置（GasMix 的 JSON 表示）
    ///   - waterTemperature: 水溫（攝氏度）。nil = 未記錄
    init(
        dateTime: Date,
        location: String,
        maxDepth: Double,
        diveTimeSeconds: Int,
        gasMixJSON: String = "\"air\"",
        waterTemperature: Double? = nil
    ) {
        self.dateTime = dateTime
        self.location = location
        self.maxDepth = maxDepth
        self.diveTimeSeconds = diveTimeSeconds
        self.gasMixJSON = gasMixJSON
        self.waterTemperature = waterTemperature

        let now = Date()
        self.createdAt = now
        self.updatedAt = now
    }

    // MARK: - 計算屬性

    /// 解碼 `gasMixJSON` → `GasMix`；解碼失敗回傳 nil（R-058：唯一負責判斷「這是不是
    /// 真的解碼失敗」的地方，供顯示層與重放輸入層共用，不再各自重覆 `try?` 邏輯）。
    ///
    /// ⚠️ 呼叫端**不得**把 nil 靜默當成 `.air` 顯示或計算——v1.6.0 解除 trimix 繞過後，
    /// 這裡的實際後果已經不是「不算」，是「用空氣去算一支可能是 trimix 的潛水」，畫面
    /// 上還同時寫著「Air」互相佐證，使用者完全無從察覺這是解碼失敗、不是真的空氣潛水
    /// （R-058）。顯示層要顯示明確的「氣體資料錯誤」狀態；重放輸入層要標記
    /// `gasMixConfidence: .unknown`，讓 DiveKit `DiveReplayEngine` 的 precheck（R-008
    /// 同一機制）保守拒算，不得放行休閒演算法把 nil 當空氣算出一堆看似正常的數字。
    var decodedGasMix: GasMix? {
        guard let data = gasMixJSON.data(using: .utf8) else { return nil }
        return try? JSONDecoder().decode(GasMix.self, from: data)
    }

    /// R-052：`DiveAnalysisView` 重放結果（Ceiling／No Deco／Tissue Loading）的快取失效
    /// 指紋。呼叫端原本只用 `.id(dive.persistentModelID)` 防止「切換到不同潛水」時舊
    /// 資料殘留，但 `persistentModelID` 在**同一筆潛水被就地編輯**時不會變——使用者把
    /// 氣體從 Air 改成 EANx32 存檔後，「Dive Info → Gas」欄位因為直接讀資料庫會立刻
    /// 更新，但下方這些**衍生自 `replayInput` 的重放結果**仍是用編輯前的舊值算出來的，
    /// 畫面上沒有任何提示告訴使用者數字已經過期（模擬器重現：25m/20min 空氣潛水本已
    /// 進入減壓、Ceiling=0m／No Deco=0'，改成 EANx32 存檔後兩者維持不變，即使
    /// 「Dive Info → Gas」已正確顯示 EANx32）。
    ///
    /// 只組合會實際餵進 `DiveReplayEngine.DiveInput`（見 `replayInput`）或前導挑選、且使用者能
    /// 透過 `DiveLogEditSheet` 編輯到的欄位：氣體、深度、時長、入水時間、潛水模式
    /// （影響 `isBreathHold`）、環境氣壓／深度換算係數、水域類型、匯入標記與格式。**刻意不含**
    /// `profileSamplesJSON`——剖面樣本只在匯入當下寫入、編輯畫面不會改到它，納入只會
    /// 讓每次呼叫端重新計算這個指紋時多雜湊一段可能數百筆樣本的大字串，沒有對應的
    /// 「防止殘留」效益。
    var replayInputsFingerprint: Int {
        var hasher = Hasher()
        hasher.combine(gasMixJSON)
        hasher.combine(maxDepth)
        hasher.combine(diveTimeSeconds)
        hasher.combine(dateTime)
        hasher.combine(diveMode)
        hasher.combine(surfacePressureBar)
        hasher.combine(metersPerBar)
        // v1.4 A1／D-A：`isReplayBlockedByLegacyAltitude` 讀它、映射成 Kit 的 `environmentUntrusted`——
        // 使用者把舊標籤高海拔改成海水後，要立刻解除「不支援」而不是沿用舊狀態。
        hasher.combine(environmentType)
        // v1.4 A3（PM 2026-11-01）：`replayGasMixConfidence`（importExtras 的 user／unknown 標記、Garmin 驗證標記＋格式）
        // 與 `hasUnknownDateTime`（格式＋dateTimeConfidence）都讀這兩欄。編輯頁對「氣體不可信」的紀錄選了與佔位值
        // 相同的氣體時只改 `importExtrasJSON`（`userEditConfirmations`）——不納入的話存檔後仍顯示「不支援」，
        // 離開再進才更新（模擬器重現：`docs/screenshots/v1.4-A3/01–03`）。列表篩選的判定快取共用本指紋。
        hasher.combine(importExtrasJSON)
        hasher.combine(sourceFormat)
        return hasher.finalize()
    }

    /// 潛水時間（分鐘）
    var diveTimeMinutes: Int {
        diveTimeSeconds / 60
    }

    /// 潛水時間格式化字串 (HH:MM:SS)
    var diveTimeFormatted: String {
        let hours = diveTimeSeconds / 3600
        let minutes = (diveTimeSeconds % 3600) / 60
        let seconds = diveTimeSeconds % 60
        // 刻意不帶 `locale:`：全是補零整數、沒有小數點也沒有千分位，
        // 本 App 的 18 個語系又都用西方數字 ⇒ 帶不帶結果完全相同。
        return String(format: "%02d:%02d:%02d", hours, minutes, seconds)
    }

    /// 日期格式化字串 (YYYY-MM-DD)
    var dateFormatted: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: dateTime)
    }

    /// 時間格式化字串 (HH:MM)
    var timeFormatted: String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        return formatter.string(from: dateTime)
    }

    /// 解碼後的剖面樣本陣列（chart 用）
    var profileSamples: [DiveProfileSample] {
        guard let data = profileSamplesJSON.data(using: .utf8),
              let samples = try? JSONDecoder().decode([DiveProfileSample].self, from: data)
        else { return [] }
        return samples
    }

    /// 潛水類型（型別化存取；未知 rawValue 一律退回 `.scuba`，見 `diveMode` 說明）
    var diveModeValue: DiveLogMode {
        get { DiveLogMode(rawValue: diveMode) ?? .scuba }
        set { diveMode = newValue.rawValue }
    }

    /// 剖面圖 X 軸用秒：自由潛水，或潛水時間短於 `secondsTimeAxisThresholdSeconds`（PM 2026-10-10）。
    /// 短潛水用分鐘刻度只剩一兩格；以時間判斷也涵蓋讀不到模式、被當成水肺的自由潛水（Suunto FIT）。
    var profileTimeAxisInSeconds: Bool {
        diveModeValue == .free || diveTimeSeconds < Self.secondsTimeAxisThresholdSeconds
    }
    /// 4 分鐘＝PM 2026-10-10 指定（本專案決定，非外部規範）。
    static let secondsTimeAxisThresholdSeconds = 240

    /// 自由潛水／浮潛是閉氣，沒有呼吸氣體 ⇒ 列表、詳細頁、地圖卡片、編輯頁都不顯示氣體（PM 2026-10-10）。
    var showsGas: Bool { diveModeValue == .scuba }

    // MARK: 環境（v1.4 A1，PM 2026-10-26；決策 `docs/decisions/D-2026-10-26-環境欄位未記錄.md`）

    /// 水域類型（顯示用）。存的是 `environmentType`；這裡只認海水／淡水兩種。
    enum WaterType: String, CaseIterable {
        case seawater, freshwater
    }

    /// 儲存值 → 水域類型。nil、舊標籤 `"altitude"`、未知值 ⇒ nil（顯示「未記錄」）。
    /// 只讀不寫：推導結果**不寫回** `environmentType`。
    var waterType: WaterType? {
        environmentType.flatMap(WaterType.init(rawValue:))
    }

    /// 編輯頁已移除的舊選項值。舊紀錄可能還存著它（顯示層＝水域未記錄）。
    static let legacyAltitudeEnvironmentType = "altitude"

    /// 高海拔判定門檻（bar）：水面氣壓**低於**此值 ⇒ 顯示「高海拔」徽章。
    /// 本專案決定，僅供日誌分類（約海拔 450 m）；比照 App-u 手錶同一門檻
    /// （`JD2-ultra/JD2UltraApp/Data/DiveLogRecorder.swift:279-280`，該處註解同為「本專案決定，僅供日誌分類」）。
    /// **不是**外部標準，不影響計算。
    static let highAltitudeSurfacePressureThresholdBar = 0.95

    /// 「高海拔」徽章：由實際存的水面氣壓推導，和水域類型是兩件獨立的事（可並列「海水・高海拔」）。
    ///
    /// D-C（PM 2026-10-27 採 (a)，`docs/decisions/D-2026-10-27-DC-水面氣壓不合理值顯示-聯合提案.md`）：
    /// 氣壓須在 DiveKit 的合理範圍內（`DiveEnvironment.plausibleSurfacePressureRangeBar`）才判高海拔——
    /// 0、負數、NaN 是錯誤資料，不顯示徽章（舊版 Subsurface XML 匯入可能留下）。範圍直接取 Kit 的常數、不另寫，
    /// 與重放的「環境不合理」同一把尺（D4）。
    var isHighAltitude: Bool {
        DiveEnvironment.plausibleSurfacePressureRangeBar.contains(surfacePressureBar)
            && surfacePressureBar < Self.highAltitudeSurfacePressureThresholdBar
    }

    /// `surfacePressureBar` 的模型預設值（匯入沒帶氣壓、手動新增都會是它）。
    static let defaultSurfacePressureBar = 1.0

    /// 舊標籤 `"altitude"` 但水面氣壓仍是預設 1.0 ⇒ 氣壓不可信（PM 2026-10-26 裁示 2）。
    /// 映射成 DiveKit v9.7.0 `DiveInput.environmentUntrusted`（`replayInput`）——是否擋下由 Kit 判
    /// （目標一律擋；前導只在殘氮上界截斷之後仍留在鏈中才擋，D-A 主案 a'）。
    ///
    /// 使用者標了高海拔、實際水面氣壓卻沒有記錄——用 1.0 bar 算會低估組織負荷（偏樂觀）。
    /// 「是預設值」用**明確等於** `defaultSurfacePressureBar` 判斷，不另設容差（PM 裁示）。
    /// 🔴 詳細頁重放與日後列表篩選（A3）**都必須經由這一個屬性→Kit**，不得各自重寫條件（D4）。
    var isReplayBlockedByLegacyAltitude: Bool {
        environmentType == Self.legacyAltitudeEnvironmentType
            && surfacePressureBar == Self.defaultSurfacePressureBar
    }

    /// 解碼後的匯入原始資料（Detail view「原始資料」區塊用）
    var importExtras: [String: String] {
        guard let data = importExtrasJSON.data(using: .utf8),
              let dict = try? JSONDecoder().decode([String: String].self, from: data)
        else { return [:] }
        return dict
    }

    /// 平均深度以樣本梯形近似重建（匯入來源無 avgDepth 但有剖面樣本時使用）
    /// 帶 totalTimeSeconds 觸發尾段補償＋除以官方時長，避免尾段低估
    /// （家族共用函式，見 DiveKit.DiveProfileSample.reconstructedAvgDepth）
    func reconstructedAvgDepth() -> Double {
        let kitSamples = profileSamples.map {
            DiveKit.DiveProfileSample(timeSeconds: $0.timeSeconds, depthMeters: $0.depthMeters, waterTemp: $0.waterTemp)
        }
        return DiveKit.DiveProfileSample.reconstructedAvgDepth(
            samples: kitSamples,
            totalTimeSeconds: Double(diveTimeSeconds)
        )
    }

    // MARK: - 方法

    /// 更新潛水信息
    /// - Parameter updates: 更新內容
    func update(
        location: String? = nil,
        maxDepth: Double? = nil,
        waterTemperature: Double? = nil,
        notes: String? = nil
    ) {
        if let location = location { self.location = location }
        if let maxDepth = maxDepth { self.maxDepth = maxDepth }
        if let waterTemperature = waterTemperature { self.waterTemperature = waterTemperature }
        if let notes = notes { self.notes = notes }

        self.updatedAt = Date()
    }

    /// 設定潛水地點座標
    func setLocation(latitude: Double, longitude: Double) {
        self.latitude = latitude
        self.longitude = longitude
        self.updatedAt = Date()
    }

    /// 設定環境信息（水域類型 nil = 未記錄；高海拔由 `surfacePressure` 推導）
    func setEnvironment(
        type: String?,
        surfacePressure: Double? = nil,
        metersPerBar: Double? = nil
    ) {
        self.environmentType = type
        if let surfacePressure = surfacePressure {
            self.surfacePressureBar = surfacePressure
        }
        if let metersPerBar = metersPerBar {
            self.metersPerBar = metersPerBar
        }
        self.updatedAt = Date()
    }

    // MARK: - 調試

    var debugDescription: String {
        """
        DiveLog(
          date: \(dateFormatted) \(timeFormatted),
          location: \(location),
          depth: \(maxDepth)m,
          time: \(diveTimeFormatted),
          temp: \(waterTemperature.map { "\($0)" } ?? "—")°C
        )
        """
    }
}
