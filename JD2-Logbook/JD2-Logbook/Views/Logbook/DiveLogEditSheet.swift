// DiveLogEditSheet.swift — JD2-Logbook/Views/Logbook/
// Week 11 — 新增 & 編輯潛水日誌共用 Sheet

import SwiftUI
import SwiftData
import StoreKit
import DiveKit

// MARK: - 編輯模式

enum DiveEditMode {
    case new
    case edit(DiveLog)
}

// MARK: - Sheet

struct DiveLogEditSheet: View {
    @Environment(AppLanguageManager.self) private var languageManager
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    // v1.2 #4：公制／英制單位系統，@State 內部儲存值永遠是公制，
    // 這裡只負責輸入欄位的雙向換算（顯示值 ↔ 公制儲存值）。
    @AppStorage(UnitSystem.storageKey) private var unitSystem = UnitSystem.metric
    /// v1.5 設定「自動編號」：關閉時整個潛水編號不顯示，與舊版相同（PM 2026-12-12）。
    @AppStorage(DiveNumbering.autoNumberingKey) private var autoNumbering = DiveNumbering.autoNumberingDefault

    let mode: DiveEditMode
    /// v1.5：新增模式存檔後回報 `NewDiveSaveResult`（手動紀錄總數＋達成的潛水次數門檻），供 `newDiveSheet(isPresented:)`
    /// 在頁面關閉後決定要慶祝還是提出評分請求。
    /// 評分請求不能在本頁發出：2026-12-12 模擬器實測，在本頁 `dismiss()` 前呼叫 `requestReview()`，判斷有走到但系統視窗沒出現
    /// （匯入路徑非彈出頁，同一台模擬器會出現，截圖 `docs/screenshots/2026-12-12_review-prompt/01_iOS_after_import_done.png`）。
    var onCreated: ((NewDiveSaveResult) -> Void)? = nil

    // MARK: Form State
    @State private var location: String
    /// 最大深度（公尺）；nil＝還沒填，欄位留空只顯示提示字（PM 2026-12-12：原本 0 會被格式化成真的「0.0」文字，
    /// 點在數字前打「2」變「20.0」、點在後面會接在「0.0」之後）。
    @State private var maxDepthMeters: Double?
    /// 0＝未填（0 m 不是有效潛水深度，見下方 `isSaveEnabled`）。
    private var maxDepth: Double { maxDepthMeters ?? 0 }
    /// 欄位輸入（整數分鐘，精度足夠手動輸入）。nil＝空白。
    /// PM 2026-12-14：新增時空白顯示灰字 45、沒填就存 45；編輯時清空 ⇒ 不能存檔、游標跳回此欄。
    @State private var durationInput: Int?
    /// 自由潛水的「秒」欄位（R-09⑤a，PM 2026-12-19：自由潛水改「分＋秒」，水肺維持整數分鐘）。nil＝空白＝0。
    @State private var durationSecondsInput: Int?
    /// 新增空白時採用的潛水時間（分鐘）。本專案決定：沿用 v1.0 起的預填值 45，只是改成灰字提示。
    private static let defaultNewDurationMinutes = 45
    private var modeIsNew: Bool {
        if case .new = mode { return true }
        return false
    }
    /// 實際採用的分鐘數。0＝編輯時被清空（未填，`isSaveEnabled` 擋存檔）。
    private var durationMinutes: Int {
        if let durationInput { return durationInput }
        return modeIsNew ? Self.defaultNewDurationMinutes : 0
    }
    /// 編輯：原始潛水時間（秒）。分鐘數沒改 ⇒ 存檔保留原秒數，不截成整分鐘
    /// （PM 2026-10-10「保留輸入值不更改」；原本 4674 s 只要按儲存就變 4620 s，出水時間與水面間隔跟著變）。
    private let originalDiveTimeSeconds: Int?

    /// 實際要存／顯示的潛水時間（秒）。
    /// 溢位（macOS 鍵盤可輸入超長數字）⇒ 0：`isSaveEnabled`／範圍檢查會擋下，出水時間不會算出天文數字。
    private var effectiveDiveTimeSeconds: Int {
        if usesSecondsField {
            return DiveInputLimits.totalSeconds(minutes: durationInput ?? 0, seconds: durationSecondsInput ?? 0) ?? 0
        }
        if let original = originalDiveTimeSeconds, durationMinutes == max(1, original / 60) { return original }
        return DiveInputLimits.totalSeconds(minutes: durationMinutes, seconds: 0) ?? 0
    }
    /// nil = 未記錄。C2（2026-09-07）：原預填 28.0（一個「合理的熱帶水溫」，使用者
    /// 不會覺得需要改它，於是預設值悄悄變成記錄值）。比照 `airTemperature`／
    /// `weightTotal`／`cylinderStartPressure` 既有作法，改為 nil 起始，使用者不填
    /// 就存 nil。
    @State private var waterTemperature: Double?
    /// 水域類型；nil = 未記錄（v1.4 A1，PM 2026-10-26：新增預設未記錄，不再預設海水）。
    @State private var environmentType: String?
    /// 舊標籤 `"altitude"` 的紀錄才額外列出「高海拔（舊標籤）」選項，讓選單不空白；
    /// 使用者可改成其他值，新紀錄選不到它（PM 2026-10-26 裁示 (a)）。
    private let showsLegacyAltitudeOption: Bool
    @State private var notes: String

    /// 潛水類型（水肺／自由潛水／浮潛）。預設水肺——Logbook 是水肺日誌。
    /// 影響重放：自由潛水／浮潛為閉氣潛水，會被 DiveKit 排除在殘氮鏈之外
    /// （見 `DiveLogMode` 與 `DiveLog.replayInput` 的說明）。
    /// nil＝空白（PM 2026-10-10）：氣體不可信的水肺紀錄，模式先顯示空白；使用者重選「水肺」才可能補選氣體。
    @State private var diveMode: DiveLogMode?
    /// 模式選單是否帶空白選項（只有一開始就是空白的紀錄才有）。
    private let modeStartsBlank: Bool
    /// 「浮潛」選項只給原本就是浮潛的舊紀錄（PM 2026-12-14「模式把 snorkel 移除」）；不顯示的話 Picker 會沒有對應的選項。
    private let showsSnorkelOption: Bool
    /// 編輯：開頁時的入水時間。「使用者改了日期」以這個比，不以 `dive.dateTime` 比——
    /// 匯入紀錄的 `entryTime` 不一定等於 `dateTime`，沒動日期也不該觸發改日期的順序檢查。
    private let originalEntryTime: Date?
    /// 編輯：氣體不可信 ⇒ 一般情況下不能直接選；使用者能否補選取決於不可信原因（`DiveLog.userCanSetUnknownGas`）。
    private let gasUnknown: Bool
    private let canSetUnknownGas: Bool

    // Gas mix
    private enum GasMixPickerType: String, CaseIterable, Identifiable {
        case air    = "Air"
        case nitrox = "Nitrox"
        var id: String { rawValue }
    }
    /// nil＝未選（氣體不可信時不預選，PM 2026-10-07）。
    @State private var gasMixType: GasMixPickerType?
    @State private var nitroxO2Percent: Double  // 22–40；保留原值（如 32.5），不取整（PM 2026-10-10）
    /// 使用者動過氣體欄位（picker 或滑桿）。沒動 ⇒ save() 原樣保留 `dive.gasMixJSON`，
    /// 不經 picker 重組——否則 32.5% 會被寫成別的值、不可信氣體會被寫成預設的空氣（PM 2026-10-07／10-10）。
    @State private var gasEdited = false

    // ⚠️ Trimix 目前不支援手動編輯（picker 只有 Air/Nitrox 兩個選項）。
    // 可信的 Trimix ⇒ picker 鎖住，save() 維持原始 JSON。
    // 不可信的 Trimix（匯入端判不可信或舊資料）⇒ 開放選擇（PM 2026-10-07）：原值本來就不可信，鎖住只會讓使用者無法更正。
    private let isTrustedTrimix: Bool

    // MARK: - Environment Details（Optional：nil = 未記錄）
    @State private var weather: String?
    @State private var airTemperature: Double?
    @State private var surfaceCondition: String?
    @State private var waterflow: String?
    @State private var visibility: Double?

    // MARK: - Time Details
    @State private var entryTime: Date       // 使用者可填入的入水時間（時:分）
    @State private var exitTime: Date?       // 自動計算的出水時間（只讀）

    // MARK: - Equipment Details
    @State private var wetsuitThickness: String
    @State private var weightTotal: Double?
    @State private var cylinderMaterial: String
    @State private var cylinderSize: String
    @State private var cylinderStartPressure: Double?
    @State private var cylinderEndPressure: Double?

    // MARK: - 潛水編號（v1.5，`DiveNumbering`）
    /// 目前輸入的編號；nil＝空白。新增模式空白＝存檔時依時間位置自動帶號（`DiveNumbering.assignMissing`，PM 2026-12-13）；
    /// 新增時手動填 ⇒ 撞到後面連續的編號就往後推、遇空號即停（PM 2026-12-12 補充，`DiveNumbering.insert`）。
    @State private var diveNumber: Int?
    private let originalDiveNumber: Int?
    /// 編號改了且後面還有紀錄 ⇒ 問「只改這筆／後續依序變動」。
    @State private var numberOptions: [DiveNumbering.EditOption] = []
    @State private var showsNumberDialog = false
    /// 編號不合法時的提示文字（前一筆／下一筆編號已填入）。
    @State private var invalidNumberMessage = ""
    @State private var showsNumberInvalid = false
    /// 依日期插號時把後面幾筆既有編號往後推了（PM 2026-12-14「沒空號可插 ⇒ 跳訊息提醒」）；>0 ⇒ 存檔後先提醒、按好才關頁。
    /// 被往後推的既有紀錄原本最小的編號（nil＝沒人被推）與這筆拿到的編號，給存檔後的提醒用。
    @State private var renumberedFrom: Int?
    @State private var savedNumber = 0
    @State private var showsRenumberNotice = false
    /// 新增模式欄位的提示值：入水時間之前的最大編號＋1（留空時存檔會用這個；`DiveNumbering.suggestedNumber`）。
    @State private var autoNumberHint: Int?

    // MARK: Keyboard Focus (Tab / Shift+Tab 導覽)
    private enum Field: Hashable {
        case location, entryTime, durationMinutes, maxDepth, waterTemp, notes
        // R-09⑤（2026-12-19）：範圍不合理時游標跳回該欄。
        case durationSeconds, airTemp, visibility, weight, startPressure, endPressure
        /// 存檔時找第一個有問題欄位的順序（＝表單由上到下）。
        static let problemOrder: [Field] = [.durationMinutes, .durationSeconds, .maxDepth, .waterTemp,
                                            .airTemp, .visibility, .weight, .startPressure, .endPressure]
    }
    @FocusState private var focusedField: Field?

    // MARK: - Init

    init(mode: DiveEditMode, onCreated: ((NewDiveSaveResult) -> Void)? = nil) {
        self.mode = mode
        self.onCreated = onCreated

        switch mode {
        case .new:
            let now = Date()
            _location           = State(initialValue: "")
            // maxDepth 不給預設值：0 是唯一在潛水裡真正「不可能」的深度（沒有人潛到
            // 表面等於沒下潛），沿用既有 isSaveEnabled（maxDepth > 0）擋掉未填就存檔，
            // 不會把假的英制換算數字（原本 18.0m→59.1ft）誤植成使用者沒填過的資料。
            _maxDepthMeters     = State(initialValue: nil)
            _durationInput      = State(initialValue: nil)
            originalDiveTimeSeconds = nil
            _diveNumber         = State(initialValue: nil)
            originalDiveNumber  = nil
            // 不給預設值（C2）：28.0 是一個合理的熱帶水溫，使用者不會覺得需要改
            // 它，於是預設值就變成了記錄值。比照 airTemperature 等既有欄位。
            _waterTemperature   = State(initialValue: nil)
            _environmentType    = State(initialValue: nil)
            showsLegacyAltitudeOption = false
            _notes              = State(initialValue: "")
            _diveMode           = State(initialValue: .scuba)
            modeStartsBlank     = false
            showsSnorkelOption  = false
            gasUnknown          = false
            canSetUnknownGas    = true
            _gasMixType         = State(initialValue: .air)
            _nitroxO2Percent    = State(initialValue: 32.0)
            isTrustedTrimix     = false

            // Environment Details（新增潛水：nil = 使用者尚未填入）
            _weather            = State(initialValue: nil)
            _airTemperature     = State(initialValue: nil)
            _surfaceCondition   = State(initialValue: nil)
            _waterflow          = State(initialValue: nil)
            _visibility         = State(initialValue: nil)

            // Time Details
            _entryTime          = State(initialValue: now)
            originalEntryTime   = nil
            _exitTime           = State(initialValue: nil)

            // Equipment Details
            _wetsuitThickness   = State(initialValue: "3")
            // weightTotal 不給預設值：0 沒辦法區分「使用者還沒填」跟「真的配重 0」
            // （例如乾式衣配重靠身體浮力調整），比照 cylinderStartPressure 同一批修正。
            _weightTotal        = State(initialValue: nil)
            _cylinderMaterial   = State(initialValue: "aluminum")
            _cylinderSize       = State(initialValue: "S80(12L)")
            // 不給預設值：200 bar／50 bar 換算成英制會出現 2,901 psi／725 psi 這種
            // 假精確度的零頭數字，讓使用者誤以為是有意義的量測值。比照 airTemperature／
            // visibility 的作法，改成 nil = 未填入，由使用者自己輸入。
            _cylinderStartPressure  = State(initialValue: nil)
            _cylinderEndPressure    = State(initialValue: nil)

        case .edit(let dive):
            _location           = State(initialValue: dive.location)
            _maxDepthMeters     = State(initialValue: dive.maxDepth > 0 ? dive.maxDepth : nil)
            // 自由潛水：分＋秒照原值拆開（45 s ⇒ 0 分 45 秒）；水肺維持整數分鐘、不足 1 分顯示 1。
            if dive.diveModeValue == .free {
                _durationInput        = State(initialValue: dive.diveTimeSeconds / 60)
                _durationSecondsInput = State(initialValue: dive.diveTimeSeconds % 60)
            } else {
                _durationInput        = State(initialValue: max(1, dive.diveTimeSeconds / 60))
            }
            originalDiveTimeSeconds = dive.diveTimeSeconds
            _diveNumber         = State(initialValue: dive.diveNumber)
            originalDiveNumber  = dive.diveNumber
            _waterTemperature   = State(initialValue: dive.waterTemperature)
            _environmentType    = State(initialValue: dive.environmentType)
            showsLegacyAltitudeOption = dive.environmentType == DiveLog.legacyAltitudeEnvironmentType
            _notes              = State(initialValue: dive.notes)
            let blankMode = dive.displayGasMix == nil && dive.diveModeValue == .scuba
            _diveMode           = State(initialValue: blankMode ? nil : dive.diveModeValue)
            modeStartsBlank     = blankMode
            showsSnorkelOption  = dive.diveModeValue == .snorkel
            gasUnknown          = dive.displayGasMix == nil
            canSetUnknownGas    = dive.userCanSetUnknownGas

            // 解析已儲存的 gas mix。不可信（`displayGasMix == nil`）⇒ 不預選（PM 2026-10-07）。
            let trusted = dive.displayGasMix
            switch trusted {
            case .air?:
                _gasMixType = State(initialValue: .air)
            case .nitrox?:
                _gasMixType = State(initialValue: .nitrox)
            case .trimix?, nil:
                _gasMixType = State(initialValue: nil)
            }
            if case .nitrox(let fO2)? = dive.decodedGasMix {
                _nitroxO2Percent = State(initialValue: fO2 * 100)
            } else {
                _nitroxO2Percent = State(initialValue: 32.0)
            }
            if case .trimix? = trusted { isTrustedTrimix = true } else { isTrustedTrimix = false }

            // Environment Details
            _weather            = State(initialValue: dive.weather)
            _airTemperature     = State(initialValue: dive.airTemperature)
            _surfaceCondition   = State(initialValue: dive.surfaceCondition)
            _waterflow          = State(initialValue: dive.waterflow)
            _visibility         = State(initialValue: dive.visibility)

            // Time Details
            _entryTime          = State(initialValue: dive.entryTime ?? dive.dateTime)
            originalEntryTime   = dive.entryTime ?? dive.dateTime
            _exitTime           = State(initialValue: dive.exitTime)

            // Equipment Details
            _wetsuitThickness   = State(initialValue: dive.wetsuitThickness ?? "")
            _weightTotal        = State(initialValue: dive.weightTotal)
            _cylinderMaterial   = State(initialValue: dive.cylinderMaterial ?? "")
            _cylinderSize       = State(initialValue: dive.cylinderSize ?? "")
            _cylinderStartPressure  = State(initialValue: dive.cylinderStartPressure)
            _cylinderEndPressure    = State(initialValue: dive.cylinderEndPressure)
        }
    }

    // MARK: - Unit-aware Bindings（顯示值 ↔ 公制儲存值）

    private var maxDepthDisplay: Binding<Double?> {
        Binding(
            get: { maxDepthMeters.map { unitSystem.convertDepth(metersValue: $0) } },
            set: { maxDepthMeters = $0.map { unitSystem.metersValue(fromDisplay: $0) } }
        )
    }

    private var waterTemperatureDisplay: Binding<Double?> {
        Binding(
            get: { waterTemperature.map { unitSystem.convertTemperature(celsiusValue: $0) } },
            set: { waterTemperature = $0.map { unitSystem.celsiusValue(fromDisplay: $0) } }
        )
    }

    private var airTemperatureDisplay: Binding<Double?> {
        Binding(
            get: { airTemperature.map { unitSystem.convertTemperature(celsiusValue: $0) } },
            set: { airTemperature = $0.map { unitSystem.celsiusValue(fromDisplay: $0) } }
        )
    }

    private var visibilityDisplay: Binding<Double?> {
        Binding(
            get: { visibility.map { unitSystem.convertDepth(metersValue: $0) } },
            set: { visibility = $0.map { unitSystem.metersValue(fromDisplay: $0) } }
        )
    }

    private var weightTotalDisplay: Binding<Double?> {
        Binding(
            get: { weightTotal.map { unitSystem.convertWeight(kgValue: $0) } },
            set: { weightTotal = $0.map { unitSystem.kgValue(fromDisplay: $0) } }
        )
    }

    private var cylinderStartPressureDisplay: Binding<Double?> {
        Binding(
            get: { cylinderStartPressure.map { unitSystem.convertPressure(barValue: $0) } },
            set: { cylinderStartPressure = $0.map { unitSystem.barValue(fromDisplay: $0) } }
        )
    }

    private var cylinderEndPressureDisplay: Binding<Double?> {
        Binding(
            get: { cylinderEndPressure.map { unitSystem.convertPressure(barValue: $0) } },
            set: { cylinderEndPressure = $0.map { unitSystem.barValue(fromDisplay: $0) } }
        )
    }

    // MARK: - Helpers

    private func formatTime(_ date: Date) -> String {
        languageManager.numericDateTimeFormatter().string(from: date)
    }

    // MARK: - Validation

    /// 氣體區塊：自由潛水／浮潛不顯示；空白（未定）與水肺顯示。
    private var showsGasSection: Bool { diveMode == nil || diveMode == .scuba }

    /// 編號欄：設定「自動編號」開啟、且是水肺才有（Q7）。空白模式＝氣體不可信的水肺紀錄（存檔不改模式），一樣顯示。
    /// 關閉時欄位不顯示、存檔不動編號（與舊版相同，PM 2026-12-12）。
    private var showsDiveNumber: Bool { autoNumbering && (diveMode == nil || diveMode == .scuba) }

    /// 氣體選項鎖住：可信 Trimix；或氣體不可信且（原因是多氣體／循環呼吸器，或模式尚未重選為水肺）。
    private var gasLocked: Bool {
        if isTrustedTrimix { return true }
        if gasUnknown { return !canSetUnknownGas || diveMode != .scuba }
        return false
    }

    private var isSaveEnabled: Bool {
        maxDepth > 0 && (usesSecondsField ? effectiveDiveTimeSeconds > 0 : durationMinutes > 0)
    }
    /// 自由潛水才顯示「秒」欄位（R-09⑤a）。
    private var usesSecondsField: Bool { diveMode == .free }

    // MARK: 輸入範圍檢查（R-09⑤b，PM 2026-12-19；範圍見 `DiveInputLimits`，本專案決定）

    /// 欄位下方的紅字（範圍不合理才顯示）。
    @ViewBuilder
    private func inputProblemRow(_ field: Field) -> some View {
        if let message = inputProblem(for: field) {
            Text(verbatim: message)
                .font(.caption)
                .foregroundStyle(.red)
        }
    }

    /// 編輯時「這次沒改」的欄位不檢查（匯入的舊值超出範圍不擋存檔）；新增一律檢查。
    private func isChanged<T: Equatable>(_ value: T, _ original: (DiveLog) -> T) -> Bool {
        guard case .edit(let dive) = mode else { return true }
        return value != original(dive)
    }

    private func rangeMessage(_ low: String, _ high: String) -> String {
        String(format: languageManager.localized("Enter a value from %1$@ to %2$@."), locale: languageManager.locale, low, high)
    }

    /// 公制範圍換成畫面單位的整數字串（下限無條件進位、上限無條件捨去，畫面數字一定落在範圍內）。單位緊接數字（UNIT_FORMAT）。
    private func rangeMessage(_ range: ClosedRange<Double>, _ convert: (Double) -> Double, _ symbol: String) -> String {
        rangeMessage("\(Int(convert(range.lowerBound).rounded(.up)))\(symbol)",
                     "\(Int(convert(range.upperBound).rounded(.down)))\(symbol)")
    }

    private func doubleProblem(_ value: Double?, _ range: ClosedRange<Double>, original: (DiveLog) -> Double?,
                               convert: (Double) -> Double, symbol: String) -> String? {
        guard let value, !range.contains(value), isChanged(value, original) else { return nil }
        return rangeMessage(range, convert, symbol)
    }

    private func inputProblem(for field: Field) -> String? {
        switch field {
        case .maxDepth:
            guard let depth = maxDepthMeters, depth != 0 else { return nil }   // 0／空白＝必填提示
            return doubleProblem(depth, DiveInputLimits.maxDepthMeters, original: { $0.maxDepth },
                                 convert: { unitSystem.convertDepth(metersValue: $0) }, symbol: unitSystem.depthSymbol)
        case .durationMinutes:
            if !usesSecondsField, durationInput == nil { return nil }           // 空白＝必填（編輯）／預設 45（新增）
            let seconds = effectiveDiveTimeSeconds
            guard !DiveInputLimits.diveTimeSeconds.contains(seconds),
                  isChanged(seconds, { $0.diveTimeSeconds }) else { return nil }
            let high = "\(DiveInputLimits.diveTimeSeconds.upperBound / 60)min"
            return rangeMessage(usesSecondsField ? "\(DiveInputLimits.diveTimeSeconds.lowerBound)s" : "1min", high)
        case .durationSeconds:
            guard usesSecondsField, let seconds = durationSecondsInput,
                  !DiveInputLimits.secondsField.contains(seconds) else { return nil }
            return rangeMessage("\(DiveInputLimits.secondsField.lowerBound)s", "\(DiveInputLimits.secondsField.upperBound)s")
        case .waterTemp:
            return doubleProblem(waterTemperature, DiveInputLimits.waterTemperatureCelsius, original: { $0.waterTemperature },
                                 convert: { unitSystem.convertTemperature(celsiusValue: $0) }, symbol: unitSystem.temperatureSymbol)
        case .airTemp:
            return doubleProblem(airTemperature, DiveInputLimits.airTemperatureCelsius, original: { $0.airTemperature },
                                 convert: { unitSystem.convertTemperature(celsiusValue: $0) }, symbol: unitSystem.temperatureSymbol)
        case .visibility:
            return doubleProblem(visibility, DiveInputLimits.visibilityMeters, original: { $0.visibility },
                                 convert: { unitSystem.convertDepth(metersValue: $0) }, symbol: unitSystem.depthSymbol)
        case .weight:
            return doubleProblem(weightTotal, DiveInputLimits.weightKg, original: { $0.weightTotal },
                                 convert: { unitSystem.convertWeight(kgValue: $0) }, symbol: unitSystem.weightSymbol)
        case .startPressure:
            return doubleProblem(cylinderStartPressure, DiveInputLimits.cylinderPressureBar, original: { $0.cylinderStartPressure },
                                 convert: { unitSystem.convertPressure(barValue: $0) }, symbol: unitSystem.pressureSymbol)
        case .endPressure:
            if let range = doubleProblem(cylinderEndPressure, DiveInputLimits.cylinderPressureBar, original: { $0.cylinderEndPressure },
                                         convert: { unitSystem.convertPressure(barValue: $0) }, symbol: unitSystem.pressureSymbol) {
                return range
            }
            guard DiveInputLimits.endPressureExceedsStart(start: cylinderStartPressure, end: cylinderEndPressure),
                  isChanged(cylinderStartPressure, { $0.cylinderStartPressure }) || isChanged(cylinderEndPressure, { $0.cylinderEndPressure })
            else { return nil }
            return languageManager.localized("End pressure cannot be higher than start pressure.")
        case .location, .entryTime, .notes:
            return nil
        }
    }

    private var titleText: String {
        switch mode {
        case .new:  return languageManager.localized("New Dive")
        case .edit: return languageManager.localized("Edit Dive")
        }
    }

    // MARK: - Body

    var body: some View {
        NavigationStack {
            Form {
                // ═════════════════════════════════════════════════════════
                // BLOCK 1: 潛水數據與時間 (Dive Data & Time)
                // ═════════════════════════════════════════════════════════
                Section {
                    // 潛水類型（水肺／自由潛水／浮潛）
                    // 匯入紀錄一律落在 scuba（DiveImportKit 的 ParsedDiveLog 沒有
                    // dive mode 欄位，見 V1_2_BACKLOG.md），使用者要在這裡手動改。
                    // 手動新增一律水肺、不顯示（PM 2026-10-07）；編輯既有紀錄才可改。
                    // v1.5 潛水編號：只有水肺有編號（Q7）。新增模式也顯示（PM 2026-12-12 補充：可新增到跳號空缺）；
                    // 空白＝自動帶號，提示文字顯示會帶的號碼。
                    if showsDiveNumber {
                        HStack {
                            Text(languageManager.localized("Dive Number"))
                                .foregroundStyle(.primary)
                            Spacer()
                            Text(verbatim: "#").foregroundStyle(.secondary)
                            // 灰字提示要放在 `prompt:`：macOS 分組表單把第一個參數當欄位標籤（被 labelsHidden 藏掉），
                            // 不當提示文字——2026-12-14 PM 回報 Mac 編號欄沒有提示；同表單水溫「–」在 Mac 也沒出現，同一原因。
                            TextField(String(""), value: $diveNumber, format: .number.grouping(.never),
                                      prompt: autoNumberHint.map { Text(verbatim: String($0)) })
                                .labelsHidden()
                                #if os(iOS)
                                .keyboardType(.numberPad)
                                #endif
                                .multilineTextAlignment(.trailing)
                                .frame(width: 70)
                        }
                        .accessibilityElement(children: .combine)
                    }

                    if case .edit = mode {
                        Picker(languageManager.localized("Dive Mode"), selection: $diveMode) {
                            if modeStartsBlank {
                                Text(verbatim: "").tag(DiveLogMode?.none)
                            }
                            Text(verbatim: languageManager.localized("Scuba")).tag(DiveLogMode?.some(.scuba))
                            Text(verbatim: languageManager.localized("Freedive")).tag(DiveLogMode?.some(.free))
                            if showsSnorkelOption {
                                Text(verbatim: languageManager.localized("Snorkel")).tag(DiveLogMode?.some(.snorkel))
                            }
                        }
                    }

                    // 潛水時間（分鐘）
                    // ⚠️ R-052 已知待辦（2026-09-02 稽核，範圍評估後決定不在本批次一併修，
                    // 記錄清楚待辦範圍）：這裡改的 `durationMinutes` 只寫回
                    // `dive.diveTimeSeconds`（見 `save()`），**不會**連動重算
                    // `dive.avgDepth`——後者是匯入當下用剖面樣本梯形近似算出來的
                    // （`DiveImportKitAdapter.swift:70` / `DiveProfileSample
                    // .reconstructedAvgDepth`），跟樣本本身的真實時間跨度綁定，不是跟
                    // `diveTimeSeconds` 這個欄位連動。使用者在這裡把時長改短/改長後，
                    // Dive Info 顯示的「Avg Depth」仍是舊時長下的樣本平均值，兩者會不
                    // 自洽（且剖面圖本身仍照真實樣本時間軸繪製，跟新填的 Dive Time 也
                    // 對不上）。修法需要先決定「剖面樣本存在時是否該讓 Dive Time 唯讀、
                    // 改用樣本重建」這個更上層的產品決策，不是單純加一行重算就能收尾，
                    // 故本次僅記錄不動代碼；追蹤見統一修復計畫 R-052 列。
                    HStack {
                        Text(languageManager.localized("Dive Time"))
                            .foregroundStyle(.primary)
                        Spacer()
                        TextField(String(""), value: $durationInput,
                                  format: .number,
                                  prompt: modeIsNew ? Text(verbatim: String(Self.defaultNewDurationMinutes)) : nil)
                            .labelsHidden()
                            #if os(iOS)
                            .keyboardType(.numberPad)
                            #endif
                            .multilineTextAlignment(.trailing)
                            .frame(width: 70)
                            .focused($focusedField, equals: .durationMinutes)
                        Text(verbatim: languageManager.localized("min"))
                            .foregroundStyle(.secondary)
                        if usesSecondsField {
                            TextField(String(""), value: $durationSecondsInput, format: .number, prompt: Text(verbatim: "0"))
                                .labelsHidden()
                                #if os(iOS)
                                .keyboardType(.numberPad)
                                #endif
                                .multilineTextAlignment(.trailing)
                                .frame(width: 44)
                                .focused($focusedField, equals: .durationSeconds)
                            Text(verbatim: languageManager.localized("sec"))
                                .foregroundStyle(.secondary)
                        }
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel(
                        usesSecondsField
                            ? String(format: languageManager.localized("Duration: %@"), locale: languageManager.locale,
                                     DiveTimeDisplay.spokenText(effectiveDiveTimeSeconds, locale: languageManager.locale))
                            : String(format: languageManager.localized("Duration: %d minutes"), locale: languageManager.locale, durationMinutes)
                    )
                    inputProblemRow(.durationMinutes)
                    inputProblemRow(.durationSeconds)

                    // 入水時間（可編輯，日期 + 時間）
                    // DatePicker 內部的 VoiceOver 朗讀值不吃 \.environment(\.locale)
                    // （跟 DateFormatter/Calendar 同一種病，但這次是 Apple 元件內部行為，
                    // 不是我們的程式碼），畫面顯示正確但 VoiceOver 唸英文——真機走查抓到。
                    // 用 accessibilityValue 蓋掉系統算出來的朗讀值，強制用我們自己的
                    // locale-aware formatter。
                    DatePicker(
                        languageManager.localized("Entry Time"),
                        selection: $entryTime,
                        displayedComponents: [.date, .hourAndMinute]
                    )
                    .accessibilityValue(languageManager.numericDateTimeFormatter().string(from: entryTime))

                    // 出水時間（自動計算，唯讀）
                    HStack {
                        Text(languageManager.localized("Exit Time"))
                            .foregroundStyle(.primary)
                        Spacer()
                        if let exit = Calendar.current.date(
                            byAdding: .second,
                            value: effectiveDiveTimeSeconds,
                            to: entryTime
                        ) {
                            Text(formatTime(exit))
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                        } else {
                            Text(verbatim: "—")
                                .foregroundStyle(.secondary)
                        }
                    }

                    // 最大深度 —— 必填欄位，紅色星號是通行做法，不用額外翻譯一整句話
                    // （之前用整句英文提示，語系切不過去，PM 抓到後改這個做法）。
                    HStack {
                        Text(verbatim: languageManager.localized("Max Depth")).foregroundStyle(.primary)
                            + Text(" *").foregroundStyle(.red)
                        Spacer()
                        TextField(String(""), value: maxDepthDisplay,
                                  format: .number.precision(.fractionLength(1)),
                                  prompt: Text(verbatim: "0.0"))
                            .labelsHidden()
                            #if os(iOS)
                            .keyboardType(.decimalPad)
                            #endif
                            .multilineTextAlignment(.trailing)
                            .frame(width: 70)
                            .focused($focusedField, equals: .maxDepth)
                            // 空值由 placeholder「0.0」以系統灰色呈現；輸入的數字一律主色（2026-12-12，原本依 maxDepth == 0 變灰）。
                        Text(unitSystem.depthSymbol)
                            .foregroundStyle(.secondary)
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel(
                        maxDepth == 0
                            ? "\(languageManager.localized("Max Depth")) (\(languageManager.localized("Required")))"
                            : String(format: languageManager.localized("Max Depth: %@"), locale: languageManager.locale, unitSystem.formatDepth(maxDepth))
                    )
                    inputProblemRow(.maxDepth)

                    // 水溫（nil = 未記錄，C2）
                    HStack {
                        Text(verbatim: languageManager.localized("Water Temp"))
                            .foregroundStyle(.primary)
                        Spacer()
                        TextField(String(""), value: waterTemperatureDisplay,
                                  format: .number.precision(.fractionLength(1)),
                                  prompt: Text(verbatim: "–"))
                            .labelsHidden()
                            #if os(iOS)
                            .keyboardType(.decimalPad)
                            #endif
                            .multilineTextAlignment(.trailing)
                            .frame(width: 70)
                            .focused($focusedField, equals: .waterTemp)
                            .foregroundStyle(waterTemperature == nil ? .secondary : .primary)
                        Text(unitSystem.temperatureSymbol)
                            .foregroundStyle(.secondary)
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel(
                        waterTemperature.map {
                            String(format: languageManager.localized("Water Temperature: %@"), locale: languageManager.locale, unitSystem.formatTemperature($0))
                        } ?? languageManager.localized("Water Temperature: Not recorded")
                    )
                    inputProblemRow(.waterTemp)
                } header: {
                    Text(verbatim: languageManager.localized("Dive Data & Time"))
                } footer: {
                    // （v1.5 起存檔鈕不再停用，未填按下會跳到此欄；以下為原背景）「儲存」按鈕在 maxDepth == 0 時會靜默停用，沒有任何視覺/VoiceOver
                    // 提示——真機 VoiceOver 走查回報「無法儲存」，其實是不知道深度必填。
                    // 用紅色星號（通行做法，不用翻譯）+ 已 18 語言翻譯的「必填」字樣，
                    // 不要再用整句英文（PM 指出英文提示不隨語系切換）。
                    if maxDepth == 0 {
                        Text("* \(languageManager.localized("Required"))")
                            .foregroundStyle(.red)
                    }
                }

                // ── 氣體混合（Gas Mix 配置在此）─────────────
                // 自由潛水／浮潛不顯示氣體（PM 2026-10-10）。
                if showsGasSection {
                Section {
                    Picker(languageManager.localized("Gas"), selection: Binding(
                        get: { gasMixType },
                        set: { gasMixType = $0; gasEdited = true }
                    )) {
                        ForEach(GasMixPickerType.allCases) { type in
                            Text(verbatim: languageManager.localized(type.rawValue)).tag(Optional(type))
                        }
                    }
                    .pickerStyle(.segmented)
                    .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                    .disabled(gasLocked)

                    if gasMixType == .nitrox {
                        HStack(spacing: 12) {
                            Text("O₂")
                                .foregroundStyle(.primary)
                            Slider(
                                value: Binding(
                                    get: { nitroxO2Percent },
                                    set: { nitroxO2Percent = $0; gasEdited = true }
                                ),
                                in: 22...40,
                                step: 1
                            ) {
                                EmptyView()
                            }
                            .disabled(gasLocked)
                            Text(verbatim: GasMix.percentText(nitroxO2Percent / 100) + "%")
                                .monospacedDigit()
                                .frame(minWidth: 44, alignment: .trailing)
                                .fixedSize()
                                .foregroundStyle(.primary)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityLabel(
                            String(format: languageManager.localized("Nitrox O2: %@ percent"),
                                   locale: languageManager.locale,
                                   GasMix.percentText(nitroxO2Percent / 100))
                        )
                    }
                } header: {
                    Text(verbatim: languageManager.localized("Gas Mix"))
                } footer: {
                    if isTrustedTrimix {
                        Text(languageManager.localized("Trimix gas mix isn't editable here — the original mix is preserved."))
                    } else if gasUnknown && !canSetUnknownGas {
                        Text(languageManager.localized("Multi-gas or rebreather dive — the gas can't be edited here. The original data is kept."))
                    } else if gasUnknown && diveMode == nil {
                        Text(languageManager.localized("Set the dive mode to Scuba to choose the gas."))
                    }
                }
                }

                // ═════════════════════════════════════════════════════════
                // BLOCK 3: 環境 (Environment)
                // ═════════════════════════════════════════════════════════
                Section(header: Text(verbatim: languageManager.localized("Conditions"))) {
                    // 水域類型（nil = 未記錄）。「高海拔」不再是選項：改由水面氣壓推導（v1.4 A1）。
                    Picker(languageManager.localized("Water Type"), selection: $environmentType) {
                        Text(languageManager.localized("Not Recorded")).tag(String?.none)
                        Text(verbatim: languageManager.localized("Seawater")).tag(String?.some(DiveLog.WaterType.seawater.rawValue))
                        Text(verbatim: languageManager.localized("Freshwater")).tag(String?.some(DiveLog.WaterType.freshwater.rawValue))
                        if showsLegacyAltitudeOption {
                            Text(verbatim: languageManager.localized("Altitude (legacy label)"))
                                .tag(String?.some(DiveLog.legacyAltitudeEnvironmentType))
                        }
                    }

                    // 天氣（nil = 未記錄）
                    Picker(languageManager.localized("Weather"), selection: $weather) {
                        Text(languageManager.localized("Not Recorded")).tag(String?.none)
                        Text(verbatim: languageManager.localized("Sunny")).tag(String?.some("sunny"))
                        Text(verbatim: languageManager.localized("Cloudy")).tag(String?.some("cloudy"))
                        Text(verbatim: languageManager.localized("Rainy")).tag(String?.some("rainy"))
                        Text(verbatim: languageManager.localized("Clear")).tag(String?.some("clear"))
                    }

                    // 氣溫（nil = 未記錄）
                    HStack {
                        Text(languageManager.localized("Air Temperature"))
                            .foregroundStyle(.primary)
                        Spacer()
                        TextField(String(""),
                                  value: airTemperatureDisplay,
                                  format: .number.precision(.fractionLength(1)),
                                  prompt: Text(verbatim: "–"))
                            .labelsHidden()
                            #if os(iOS)
                            .keyboardType(.decimalPad)
                            #endif
                            .multilineTextAlignment(.trailing)
                            .frame(width: 70)
                            .focused($focusedField, equals: .airTemp)
                            .foregroundStyle(airTemperature == nil ? .secondary : .primary)
                        Text(unitSystem.temperatureSymbol)
                            .foregroundStyle(.secondary)
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel(
                        airTemperature.map {
                            String(format: languageManager.localized("Air Temperature: %@"), locale: languageManager.locale, unitSystem.formatTemperature($0))
                        } ?? languageManager.localized("Air Temperature: Not recorded")
                    )
                    inputProblemRow(.airTemp)

                    // 水面狀況（nil = 未記錄）
                    Picker(languageManager.localized("Surface Condition"), selection: $surfaceCondition) {
                        Text(languageManager.localized("Not Recorded")).tag(String?.none)
                        Text(verbatim: languageManager.localized("Calm")).tag(String?.some("calm"))
                        Text(verbatim: languageManager.localized("Slight")).tag(String?.some("slight"))
                        Text(verbatim: languageManager.localized("Moderate")).tag(String?.some("moderate"))
                        Text(verbatim: languageManager.localized("Rough")).tag(String?.some("rough"))
                    }

                    // 水流（nil = 未記錄）
                    Picker(languageManager.localized("Water Flow"), selection: $waterflow) {
                        Text(languageManager.localized("Not Recorded")).tag(String?.none)
                        Text(verbatim: languageManager.localized("None")).tag(String?.some("none"))
                        // R-11（2026-12-19）：水流的「輕微」另用一個 key——與水面狀況共用 "Slight" 時，多語只能譯成「浪」或「流」其中之一。
                        Text(verbatim: languageManager.localized("Slight (water flow)")).tag(String?.some("slight"))
                        Text(verbatim: languageManager.localized("Moderate")).tag(String?.some("moderate"))
                        Text(verbatim: languageManager.localized("Strong")).tag(String?.some("strong"))
                    }

                    // 能見度（nil = 未記錄）
                    HStack {
                        Text(languageManager.localized("Visibility"))
                            .foregroundStyle(.primary)
                        Spacer()
                        TextField(String(""),
                                  value: visibilityDisplay,
                                  format: .number.precision(.fractionLength(1)),
                                  prompt: Text(verbatim: "–"))
                            .labelsHidden()
                            #if os(iOS)
                            .keyboardType(.decimalPad)
                            #endif
                            .multilineTextAlignment(.trailing)
                            .frame(width: 70)
                            .focused($focusedField, equals: .visibility)
                            .foregroundStyle(visibility == nil ? .secondary : .primary)
                        Text(unitSystem.depthSymbol)
                            .foregroundStyle(.secondary)
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel(
                        visibility.map {
                            String(format: languageManager.localized("Visibility: %@"), locale: languageManager.locale, unitSystem.formatDepth($0))
                        } ?? languageManager.localized("Visibility: Not recorded")
                    )
                    inputProblemRow(.visibility)
                }

                // ═════════════════════════════════════════════════════════
                // BLOCK 4: 潛水裝備 (Equipment)
                // ═════════════════════════════════════════════════════════
                Section(header: Text(verbatim: languageManager.localized("Equipment"))) {
                    // 防寒衣厚度（只輸入數字，mm 單位固定）
                    HStack {
                        Text(languageManager.localized("Wetsuit"))
                            .foregroundStyle(.primary)
                        Spacer()
                        TextField(String(""), text: $wetsuitThickness)
                            .labelsHidden()
                            #if os(iOS)
                            .keyboardType(.numberPad)
                            #endif
                            .multilineTextAlignment(.trailing)
                            .frame(width: 50)
                            // 確保只儲存數字（移除任何非數字字符）
                            .onChange(of: wetsuitThickness) { _, newValue in
                                wetsuitThickness = newValue.filter { $0.isNumber || $0 == "." }
                            }
                        Text("mm")
                            .foregroundStyle(.secondary)
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel(languageManager.localized("Wetsuit"))

                    // 配重總重量（nil = 未填入）
                    HStack {
                        Text(languageManager.localized("Weight"))
                            .foregroundStyle(.primary)
                        Spacer()
                        TextField(String(""), value: weightTotalDisplay,
                                  format: .number.precision(.fractionLength(1)),
                                  prompt: Text(verbatim: "–"))
                            .labelsHidden()
                            #if os(iOS)
                            .keyboardType(.decimalPad)
                            #endif
                            .multilineTextAlignment(.trailing)
                            .frame(width: 70)
                            .focused($focusedField, equals: .weight)
                            .foregroundStyle(weightTotal == nil ? .secondary : .primary)
                        Text(unitSystem.weightSymbol)
                            .foregroundStyle(.secondary)
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel(
                        weightTotal.map {
                            unitSystem == .metric
                                ? String(format: languageManager.localized("Weight: %.1f kilograms"), locale: languageManager.locale, $0)
                                : String(format: languageManager.localized("Weight: %.1f pounds"),
                                         locale: languageManager.locale,
                                         unitSystem.convertWeight(kgValue: $0))
                        } ?? languageManager.localized("Weight: Not recorded")
                    )
                    inputProblemRow(.weight)

                    // 氣瓶材質
                    Picker(languageManager.localized("Cylinder Material"), selection: $cylinderMaterial) {
                        Text(verbatim: languageManager.localized("Aluminum")).tag("aluminum")
                        Text(verbatim: languageManager.localized("Steel")).tag("steel")
                    }

                    // 氣瓶規格（預定義選項）
                    Picker(languageManager.localized("Cylinder Size"), selection: $cylinderSize) {
                        Text("S80 (12L)").tag("S80(12L)")
                        Text("S63 (8.6L)").tag("S63(8.6L)")
                        Text("AL100 (14L)").tag("AL100(14L)")
                        Text(verbatim: languageManager.localized("12L (Steel)")).tag("12L(Steel)")
                        Text(verbatim: languageManager.localized("10L (Steel)")).tag("10L(Steel)")
                    }

                    // 氣瓶起始壓力（nil = 未填入，見 init 註解）
                    HStack {
                        Text(languageManager.localized("Start Pressure"))
                            .foregroundStyle(.primary)
                        Spacer()
                        TextField(String(""), value: cylinderStartPressureDisplay,
                                  format: .number.precision(.fractionLength(0)),
                                  prompt: Text(verbatim: "–"))
                            .labelsHidden()
                            #if os(iOS)
                            .keyboardType(.numberPad)
                            #endif
                            .multilineTextAlignment(.trailing)
                            .frame(width: 70)
                            .focused($focusedField, equals: .startPressure)
                            .foregroundStyle(cylinderStartPressure == nil ? .secondary : .primary)
                        Text(unitSystem.pressureSymbol)
                            .foregroundStyle(.secondary)
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel(
                        cylinderStartPressure.map {
                            unitSystem == .metric
                                ? String(format: languageManager.localized("Start Pressure: %.0f bar"), locale: languageManager.locale, $0)
                                : String(format: languageManager.localized("Start Pressure: %.0f psi"),
                                         locale: languageManager.locale,
                                         unitSystem.convertPressure(barValue: $0))
                        } ?? languageManager.localized("Start Pressure: Not recorded")
                    )
                    inputProblemRow(.startPressure)

                    // 氣瓶結束壓力（nil = 未填入，見 init 註解）
                    HStack {
                        Text(languageManager.localized("End Pressure"))
                            .foregroundStyle(.primary)
                        Spacer()
                        TextField(String(""), value: cylinderEndPressureDisplay,
                                  format: .number.precision(.fractionLength(0)),
                                  prompt: Text(verbatim: "–"))
                            .labelsHidden()
                            #if os(iOS)
                            .keyboardType(.numberPad)
                            #endif
                            .multilineTextAlignment(.trailing)
                            .frame(width: 70)
                            .focused($focusedField, equals: .endPressure)
                            .foregroundStyle(cylinderEndPressure == nil ? .secondary : .primary)
                        Text(unitSystem.pressureSymbol)
                            .foregroundStyle(.secondary)
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel(
                        languageManager.localized("End Pressure")
                    )
                    inputProblemRow(.endPressure)
                }

                // ═════════════════════════════════════════════════════════
                // BLOCK 5: 地點（對齊詳情頁：Location 置於 Equipment 後）
                // ═════════════════════════════════════════════════════════
                Section(header: Text(verbatim: languageManager.localized("Location"))) {
                    // 日期改由「入水時間」的 date+time picker 統一選取
                    TextField(languageManager.localized("Dive Site"), text: $location)
                        .textContentType(.addressCity)
                        .autocorrectionDisabled()
                        .focused($focusedField, equals: .location)
                }

                // ═════════════════════════════════════════════════════════
                // BLOCK 6: 潛水備註 (Dive Notes)
                // ═════════════════════════════════════════════════════════
                Section(header: Text(verbatim: languageManager.localized("Dive Notes"))) {
                    TextEditor(text: $notes)
                        .frame(minHeight: 80, maxHeight: 200)
                        .accessibilityLabel(languageManager.localized("Notes"))
                        .focused($focusedField, equals: .notes)
                }
            }
            .navigationTitle(Text(verbatim: titleText))
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .formStyle(.grouped) // iOS 會自動呈現 Inset-Grouped 質感；macOS 原生分組表單
            .toolbar {
                #if os(iOS)
                // v1.4（PM 11/05）：「取消」「儲存」改 ✕／✓ 圖示——長語言（el「Επεξεργασία κατάδυσης」等）標題
                // 被兩顆文字按鈕擠成「…」。VoiceOver 名稱沿用既有鍵「Cancel」「Save」（跟 App 內語言）。macOS 維持文字。
                ToolbarItem(placement: .cancellationAction) {
                    Button { dismiss() } label: { Image(systemName: "xmark") }
                        .accessibilityLabel(languageManager.localized("Cancel"))
                }
                ToolbarItem(placement: .confirmationAction) {
                    // HIG〈Toolbars〉"Use the [prominent] style for key actions such as Done or Submit"——iOS 26 起 `.confirm` 角色由系統套強調樣式。
                    Group {
                        if #available(iOS 26.0, *) {
                            Button(role: .confirm) { save() } label: { Image(systemName: "checkmark") }
                        } else {
                            Button { save() } label: { Image(systemName: "checkmark") }
                        }
                    }
                        // 不用 `.disabled`：見 `save()` 開頭說明（PM 2026-12-12「存檔延遲查清楚並且解決掉」）。
                        .accessibilityLabel(languageManager.localized("Save"))
                        .accessibilityHint(
                            isSaveEnabled ? "" : "\(languageManager.localized("Max Depth")): \(languageManager.localized("Required"))"
                        )
                }
                #else
                ToolbarItem(placement: .cancellationAction) {
                    Button(languageManager.localized("Cancel")) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(languageManager.localized("Save")) { save() }
                        .fontWeight(.semibold)
                        .accessibilityHint(
                            isSaveEnabled ? "" : "\(languageManager.localized("Max Depth")): \(languageManager.localized("Required"))"
                        )
                }
                #endif
            }
        }
        .confirmationDialog(languageManager.localized("Dive Number"), isPresented: $showsNumberDialog,
                            titleVisibility: .visible) {
            if numberOptions.contains(.onlyThis) {
                Button(languageManager.localized("Change Only This Dive")) { performSave(numberOption: .onlyThis) }
            }
            if numberOptions.contains(.shiftFollowing) {
                Button(languageManager.localized("Renumber Later Dives")) { performSave(numberOption: .shiftFollowing) }
            }
            Button(languageManager.localized("Cancel"), role: .cancel) {}
        } message: {
            Text(verbatim: numberDialogMessage)
        }
        .alert(languageManager.localized("Dive Numbers Updated"), isPresented: $showsRenumberNotice) {
            Button(languageManager.localized("OK"), role: .cancel) { dismiss() }
        } message: {
            Text(verbatim: String(format: languageManager.localized("This dive is now #%1$lld. The former #%2$lld and later dives were renumbered in order."),
                                  locale: languageManager.locale, savedNumber, renumberedFrom ?? 0))
        }
        .alert(languageManager.localized("Dive Number"), isPresented: $showsNumberInvalid) {
            Button(languageManager.localized("OK"), role: .cancel) {}
        } message: {
            Text(verbatim: invalidNumberMessage)
        }
        .onAppear { updateAutoNumberHint() }
        // 提示依入水時間的位置計算（PM 2026-12-13），改日期／時間要跟著更新。
        .onChange(of: entryTime) { updateAutoNumberHint() }
        #if !os(iOS)
        // macOS：約束 sheet 尺寸，避免 Form 被撐到整個視窗寬度導致版面崩潰
        .frame(minWidth: 460, idealWidth: 520, maxWidth: 560,
               minHeight: 560, idealHeight: 660)
        #endif
    }

    // MARK: - Save

    /// 編號選項的說明：只有「後續依序變動」可選時，說明為什麼不能只改這筆。
    private var numberDialogMessage: String {
        let delta = (diveNumber ?? 0) - (originalDiveNumber ?? 0)
        let shift = String(format: languageManager.localized("Consecutive later dives will change by %@. Numbers after a gap stay the same."), locale: languageManager.locale,
                           delta > 0 ? "+\(delta)" : "\(delta)")
        if numberOptions.contains(.onlyThis) { return shift }
        return languageManager.localized("This number is not lower than the next dive, so later dives must be renumbered.") + "\n" + shift
    }

    /// 編輯存檔時是否寫入氣體：使用者動過氣體、氣體沒鎖、且模式是水肺（自由潛水／浮潛不寫氣體）。
    private var gasWillBeWritten: Bool {
        gasEdited && !gasLocked && diveMode == .scuba
    }

    /// 新增頁編號欄灰字提示。設定「自動編號」關閉 ⇒ 不提示（留空就是沒有編號）。
    private func updateAutoNumberHint() {
        guard case .new = mode, autoNumbering else { return }
        autoNumberHint = DiveNumbering.suggestedNumber(at: entryTime, in: DiveNumbering.allDives(in: modelContext))
    }

    private func showInvalidNumber(previous: Int) {
        // R-09①（PM 2026-12-19）：沒有前一筆（previous＝0）時不顯示不存在的「#0」。
        guard previous >= 1 else {
            invalidNumberMessage = languageManager.localized("Dive numbers start at #1.")
            showsNumberInvalid = true
            return
        }
        invalidNumberMessage = String(format: languageManager.localized("The dive number must be greater than the previous dive (#%lld)."),
                                      locale: languageManager.locale, previous)
        showsNumberInvalid = true
    }

    /// 存檔入口：編號有填／有改 ⇒ 先檢查合法性、必要時問選項，再 `performSave`。
    private func save() {
        // 必填沒填 ⇒ 游標跳到該欄、不存檔。存檔鈕刻意**不用** `.disabled(!isSaveEnabled)`：
        // 2026-12-12 模擬器（iOS 26.2）量測——填入深度後 SwiftUI 狀態 10–18 ms 內已變可用，
        // 但工具列按鈕要更久才接受點擊：打完數字立刻按，`save()` 沒被呼叫；等 0.74 s 再按才正常。
        // 改在這裡檢查，就不依賴按鈕停用狀態切換的時間。紀錄：`docs/debug/2026-12-12-new-dive-save-two-taps.md`。
        guard isSaveEnabled else {
            focusedField = maxDepth > 0 ? .durationMinutes : .maxDepth
            return
        }
        // R-09⑤b（PM 2026-12-19）：範圍不合理 ⇒ 欄位下方已顯示紅字；游標跳到第一個有問題的欄位、不存檔。
        if let field = Field.problemOrder.first(where: { inputProblem(for: $0) != nil }) {
            focusedField = field
            return
        }
        // 新增：手動填的編號必須大於前一筆、不大於後一筆；撞號的往後推到空號為止（PM 2026-12-12／13／14）。
        if case .new = mode, showsDiveNumber, let newNumber = diveNumber {
            let check = DiveNumbering.checkNewNumber(newNumber, for: positionProbe(),
                                                     existing: DiveNumbering.allDives(in: modelContext))
            if check == .ok { performSave(numberOption: nil) } else { showNumberProblem(check) }
            return
        }
        guard case .edit(let dive) = mode, showsDiveNumber else {
            performSave(numberOption: nil)
            return
        }
        // 編輯（PM 2026-12-14 邊界評估 A–D）。檢查一律用**存檔後**的日期與模式所在的位置。
        let others = DiveNumbering.allDives(in: modelContext).filter { $0 !== dive }
        let dateChanged = entryTime != originalEntryTime
        let becomesScuba = dive.diveModeValue != .scuba        // 自由潛水／浮潛改回水肺（showsDiveNumber ⇒ 新模式是水肺）
        guard let newNumber = diveNumber else {
            // D：原本有編號的水肺紀錄把編號清空 ⇒ 擋下（原本靜默保留舊號）。改回水肺留空 ⇒ 依日期帶號（補充五）。
            if originalDiveNumber != nil, !becomesScuba {
                invalidNumberMessage = languageManager.localized("A scuba dive must have a dive number.")
                showsNumberInvalid = true
            } else {
                performSave(numberOption: nil)
            }
            return
        }
        if dateChanged || becomesScuba {
            // A／B／C：換了位置（改日期）或剛變成水肺 ⇒ 比照新增，在新位置檢查前後順序；合法就在新位置插入（撞號往後推）。
            let check = DiveNumbering.checkNewNumber(newNumber, for: positionProbe(), existing: others)
            if check == .ok {
                performSave(numberOption: nil, insertAtNewPosition: newNumber != originalDiveNumber || becomesScuba)
            } else if newNumber == originalDiveNumber, !becomesScuba {
                showDateOrderProblem(number: newNumber, check: check)      // A：只改日期
            } else {
                showNumberProblem(check)                                   // B／C
            }
            return
        }
        guard newNumber != originalDiveNumber else {
            performSave(numberOption: nil)
            return
        }
        let all = others + [dive]
        // 撞到或超過下一筆、且原編號與下一筆之間有空號 ⇒ 比照新增擋下（PM 2026-12-14；連號照舊可往後推）。
        let check = DiveNumbering.checkEditNumber(newNumber, for: dive, in: all)
        if check != .ok {
            showNumberProblem(check)
            return
        }
        let options = DiveNumbering.allowedOptions(newNumber: newNumber, for: dive, in: all)
        switch options.count {
        case 0:
            showInvalidNumber(previous: DiveNumbering.neighbors(of: dive, in: all).previous ?? 0)
        case 1 where options == [.onlyThis]:
            performSave(numberOption: .onlyThis)
        // 稽核 R-09③（2026-12-16）：只有「後續依序變動」可選（撞到後一筆）時也要問——原本直接推號，
        // 專為這種情況寫的說明「This number is not lower than the next dive…」永遠顯示不到。
        default:
            numberOptions = options
            showsNumberDialog = true
        }
    }

    /// 存檔後這筆所在的時間位置（水肺、入水時間＝欄位值），只拿來排序比對，不進資料庫。
    private func positionProbe() -> DiveLog {
        let probe = DiveLog(dateTime: entryTime, location: "", maxDepth: 0, diveTimeSeconds: 0)
        probe.diveModeValue = .scuba
        return probe
    }

    /// 手動填號不合法的提示（新增、編輯換位置共用）。
    private func showNumberProblem(_ check: DiveNumbering.NewNumberCheck) {
        switch check {
        case .ok:
            return
        case .notAbovePrevious(let previous):
            showInvalidNumber(previous: previous)
            return
        case .aboveNext(let next):
            invalidNumberMessage = String(format: languageManager.localized("The dive number cannot be greater than the next dive (#%lld). Please check that the date and time are correct."),
                                          locale: languageManager.locale, next)
        case .gapBeforeNext(let free, let next):
            invalidNumberMessage = String(format: languageManager.localized("#%1$lld is not used yet. Please enter #%1$lld. To use #%2$lld, check that the date and time are correct."),
                                          locale: languageManager.locale, free, next)
        }
        showsNumberInvalid = true
    }

    /// A：只改日期、編號沒動，新日期讓順序顛倒（PM 2026-12-14 取代 12-12「改日期時先不動」）。
    private func showDateOrderProblem(number: Int, check: DiveNumbering.NewNumberCheck) {
        switch check {
        case .notAbovePrevious(let previous):
            invalidNumberMessage = String(format: languageManager.localized("With this date, #%1$lld would come after #%2$lld. Please change the number or the date."),
                                          locale: languageManager.locale, number, previous)
        case .aboveNext(let next), .gapBeforeNext(_, let next):
            invalidNumberMessage = String(format: languageManager.localized("With this date, #%1$lld would come before #%2$lld. Please change the number or the date."),
                                          locale: languageManager.locale, number, next)
        case .ok:
            return
        }
        showsNumberInvalid = true
    }

    private func performSave(numberOption: DiveNumbering.EditOption?, insertAtNewPosition: Bool = false) {
        let totalSeconds = effectiveDiveTimeSeconds
        // 編輯：使用者沒動氣體 ⇒ 原樣保留（含可信 Trimix、不可信氣體、32.5% 這類非整數值）。
        let originalGasMixJSON: String? = {
            if case .edit(let dive) = mode, !gasEdited { return dive.gasMixJSON }
            return nil
        }()
        let gasMixJSON   = originalGasMixJSON ?? buildGasMixJSON()

        // 計算出水時間：基於入水時間 + 潛水時間
        let calculatedExitTime = Calendar.current.date(
            byAdding: .second,
            value: totalSeconds,
            to: entryTime
        )

        switch mode {
        case .new:
            let dive = DiveLog(
                dateTime:        entryTime,
                location:        location.trimmingCharacters(in: .whitespaces),
                maxDepth:        maxDepth,
                diveTimeSeconds: totalSeconds,
                gasMixJSON:      gasMixJSON,
                waterTemperature: waterTemperature
            )
            dive.environmentType = environmentType
            dive.notes  = notes.trimmingCharacters(in: .whitespaces)
            dive.sourceFormat = "manual"
            dive.diveModeValue = diveMode ?? .scuba

            // Environment Details
            dive.weather = weather
            dive.airTemperature = airTemperature
            dive.surfaceCondition = surfaceCondition
            dive.waterflow = waterflow
            dive.visibility = visibility

            // Time Details
            dive.entryTime = entryTime
            dive.exitTime = calculatedExitTime

            // Equipment Details
            dive.wetsuitThickness = wetsuitThickness.isEmpty ? nil : wetsuitThickness
            dive.weightTotal = weightTotal
            dive.cylinderMaterial = cylinderMaterial.isEmpty ? nil : cylinderMaterial
            dive.cylinderSize = cylinderSize.isEmpty ? nil : cylinderSize
            dive.cylinderStartPressure = cylinderStartPressure
            dive.cylinderEndPressure = cylinderEndPressure

            let previousMax = DiveNumbering.maxNumber(in: DiveNumbering.allDives(in: modelContext))
            modelContext.insert(dive)
            // 手動填的編號已在 `save()` 檢查過；撞號往後推到空號為止。空白 ⇒ `assignMissing` 依時間位置帶號（PM 2026-12-13）。
            let all = DiveNumbering.allDives(in: modelContext)
            if dive.diveModeValue == .scuba, let diveNumber {
                DiveNumbering.insert(number: diveNumber, for: dive, existing: all)
            }
            // 手動新增讓最大編號跨過門檻就慶祝（Q6：只有匯入／新增才慶祝）；填進空缺不會提高最大編號 ⇒ 不慶祝。
            // 留空 ⇒ 依日期插號；沒空號可插 ⇒ 後面連號往後推，存檔後提醒（PM 2026-12-14，同匯入規則）。
            // 手動填號撞號的往後推不在此列（PM 2026-12-13 例子未要求提醒）——快照取在 `insert` 之後。
            let snapshot = DiveNumbering.numberSnapshot(of: all)
            DiveNumbering.assignMissing(in: all)
            renumberedFrom = DiveNumbering.firstShiftedNumber(since: snapshot, in: all)
            savedNumber = dive.diveNumber ?? 0
            let milestone = DiveNumbering.milestone(from: previousMax, to: DiveNumbering.maxNumber(in: all))

            // v1.5：回報手動紀錄總數（含剛 insert 未存檔的這筆，見 `ReviewPromptPolicyTests`）；計數失敗 ⇒ 0，不問、不影響存檔。
            if let onCreated {
                let manualCount = (try? modelContext.fetchCount(
                    FetchDescriptor<DiveLog>(predicate: #Predicate { $0.sourceFormat == "manual" }))) ?? 0
                onCreated(NewDiveSaveResult(totalManualDives: manualCount, milestone: milestone))
            }

        case .edit(let dive):
            // 剖面 CSV 的日期是匯入時代填的；使用者改過日期 ⇒ 視為已核對，恢復參與殘氮鏈。
            // 使用者核對過的欄位（剖面 CSV 日期、氣體）標為已確認，見 `DiveLog.userEditConfirmations`。
            if let extras = dive.userEditConfirmations(newDateTime: entryTime,
                                                       newGasMixJSON: gasWillBeWritten ? gasMixJSON : nil) {
                dive.importExtrasJSON = buildImportExtrasJSON(extras.map { ($0.key, $0.value) })
            }
            dive.dateTime         = entryTime
            dive.location         = location.trimmingCharacters(in: .whitespaces)
            dive.maxDepth         = maxDepth
            dive.diveTimeSeconds  = totalSeconds
            if gasWillBeWritten { dive.gasMixJSON = gasMixJSON }
            dive.waterTemperature = waterTemperature
            dive.environmentType  = environmentType
            dive.notes  = notes.trimmingCharacters(in: .whitespaces)
            if let diveMode { dive.diveModeValue = diveMode }   // 空白＝沒選 ⇒ 不改
            // v1.5 潛水編號：在新的日期與模式寫入**之後**套用（`save()` 用存檔後的位置檢查過合法性，PM 2026-12-14 B）。
            // 換位置／改回水肺 ⇒ 在新位置插入、撞號往後推（同新增）；同位置改號 ⇒ 使用者選的選項。
            if let newNumber = diveNumber {
                if insertAtNewPosition {
                    DiveNumbering.insert(number: newNumber, for: dive, existing: DiveNumbering.allDives(in: modelContext))
                } else if let numberOption {
                    DiveNumbering.apply(newNumber: newNumber, to: dive,
                                        in: DiveNumbering.allDives(in: modelContext), option: numberOption)
                }
            }

            // Environment Details
            dive.weather = weather
            dive.airTemperature = airTemperature
            dive.surfaceCondition = surfaceCondition
            dive.waterflow = waterflow
            dive.visibility = visibility

            // Time Details
            dive.entryTime = entryTime
            dive.exitTime = calculatedExitTime

            // Equipment Details
            dive.wetsuitThickness = wetsuitThickness.isEmpty ? nil : wetsuitThickness
            dive.weightTotal = weightTotal
            dive.cylinderMaterial = cylinderMaterial.isEmpty ? nil : cylinderMaterial
            dive.cylinderSize = cylinderSize.isEmpty ? nil : cylinderSize
            dive.cylinderStartPressure = cylinderStartPressure
            dive.cylinderEndPressure = cylinderEndPressure

            dive.updatedAt = Date()
            // 模式改成自由潛水／浮潛 ⇒ 清掉編號；改回水肺 ⇒ 依時間位置帶號，撞號的往後推到空號為止（推了就提醒）。
            let all = DiveNumbering.allDives(in: modelContext)
            let snapshot = DiveNumbering.numberSnapshot(of: all)
            DiveNumbering.assignMissing(in: all)
            renumberedFrom = DiveNumbering.firstShiftedNumber(since: snapshot, in: all)
            savedNumber = dive.diveNumber ?? 0
        }

        // 稽核 R-06（2026-12-16）：主動寫入資料庫，不只靠自動存檔（存完立刻結束 App 可能沒寫進去）；
        // 失敗就提示、不關頁（刪除流程原本就有 save()）。
        do {
            try modelContext.save()
        } catch {
            invalidNumberMessage = languageManager.localized("Couldn't save this dive. Please try again.")
            showsNumberInvalid = true
            return
        }
        if renumberedFrom != nil, savedNumber > 0 {
            showsRenumberNotice = true      // 按「好」才關頁
        } else {
            dismiss()
        }
    }

    private func buildGasMixJSON() -> String {
        switch gasMixType {
        case .air, nil:
            return "\"air\""
        case .nitrox:
            let fO2 = nitroxO2Percent / 100.0
            // 🔴 **這裡絕對不能帶 `locale:`**——這是寫進儲存欄位的 JSON，不是畫面文字。
            // 逗號語系會產生 `{"fO2":0,32}`，解析回來直接壞掉（而且是靜默壞在資料層）。
            return "{\"nitrox\":{\"fO2\":\(String(format: "%.4g", fO2))}}"
        }
    }
}

// MARK: - Helpers

// MARK: - 新增潛水頁＋評分邀請（v1.5）

/// 呈現「新增潛水」頁；存檔後若 `ReviewPromptPolicy` 判定要問，**等頁面關閉後**才呼叫系統評分邀請。
/// iOS（`LogbookContainerView`）與 macOS（`MainTabView`）兩個呈現點共用，避免兩邊各寫一份。
private struct NewDiveSheetModifier: ViewModifier {
    @Binding var isPresented: Bool
    @Environment(\.requestReview) private var requestReview
    @State private var reviewPending = false
    @State private var celebrationPending: Int?
    @State private var celebratedMilestone: Int?

    func body(content: Content) -> some View {
        content.sheet(isPresented: $isPresented, onDismiss: {
            if let milestone = celebrationPending {
                celebrationPending = nil
                celebratedMilestone = milestone
                return
            }
            guard reviewPending else { return }
            reviewPending = false
            requestReview()
        }) {
            DiveLogEditSheet(mode: .new) { result in
                // 達成門檻 ⇒ 這次慶祝、不問評分（不消耗本版的評分機會）。
                if let milestone = result.milestone {
                    celebrationPending = milestone
                } else {
                    reviewPending = ReviewPromptPolicy.consume(.manualDiveCreated(totalManualDives: result.totalManualDives))
                }
            }
        }
        .milestoneCelebration($celebratedMilestone)
    }
}

extension View {
    func newDiveSheet(isPresented: Binding<Bool>) -> some View {
        modifier(NewDiveSheetModifier(isPresented: isPresented))
    }
}

/// 新增潛水存檔結果（v1.5）。
struct NewDiveSaveResult {
    /// 存檔後的手動紀錄總數（含這筆），給評分邀請判斷。
    let totalManualDives: Int
    /// 這筆讓編號跨過的門檻（`DiveNumbering.milestones`）；nil＝沒有。
    let milestone: Int?
}

// MARK: - Preview

#Preview("New Dive") {
    DiveLogEditSheet(mode: .new)
        .modelContainer(DiveLogDatabase.shared.modelContainer)
}

#Preview("Edit Dive") {
    DiveLogEditSheet(mode: .edit(DiveLog(
        dateTime: Date(),
        location: "Small Island, Komodo",
        maxDepth: 52.3,
        diveTimeSeconds: 5640,
        gasMixJSON: "\"air\"",
        waterTemperature: 28.0
    )))
    .modelContainer(DiveLogDatabase.shared.modelContainer)
}
