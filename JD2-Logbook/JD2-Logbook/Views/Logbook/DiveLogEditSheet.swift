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

    let mode: DiveEditMode
    /// v1.5：新增模式存檔後回報「存檔後的手動紀錄總數」，供 `newDiveSheet(isPresented:)` 決定要不要在頁面關閉後提出評分請求。
    /// 評分請求不能在本頁發出：2026-12-12 模擬器實測，在本頁 `dismiss()` 前呼叫 `requestReview()`，判斷有走到但系統視窗沒出現
    /// （匯入路徑非彈出頁，同一台模擬器會出現，截圖 `docs/screenshots/2026-12-12_review-prompt/01_iOS_after_import_done.png`）。
    var onCreated: ((Int) -> Void)? = nil

    // MARK: Form State
    @State private var location: String
    @State private var maxDepth: Double
    @State private var durationMinutes: Int     // 儲存為整數分鐘（精度足夠手動輸入）
    /// 編輯：原始潛水時間（秒）。分鐘數沒改 ⇒ 存檔保留原秒數，不截成整分鐘
    /// （PM 2026-10-10「保留輸入值不更改」；原本 4674 s 只要按儲存就變 4620 s，出水時間與水面間隔跟著變）。
    private let originalDiveTimeSeconds: Int?

    /// 實際要存／顯示的潛水時間（秒）。
    private var effectiveDiveTimeSeconds: Int {
        if let original = originalDiveTimeSeconds, durationMinutes == max(1, original / 60) { return original }
        return durationMinutes * 60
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

    // MARK: Keyboard Focus (Tab / Shift+Tab 導覽)
    private enum Field: Hashable {
        case location, entryTime, durationMinutes, maxDepth, waterTemp, notes
    }
    @FocusState private var focusedField: Field?

    // MARK: - Init

    init(mode: DiveEditMode, onCreated: ((Int) -> Void)? = nil) {
        self.mode = mode
        self.onCreated = onCreated

        switch mode {
        case .new:
            let now = Date()
            _location           = State(initialValue: "")
            // maxDepth 不給預設值：0 是唯一在潛水裡真正「不可能」的深度（沒有人潛到
            // 表面等於沒下潛），沿用既有 isSaveEnabled（maxDepth > 0）擋掉未填就存檔，
            // 不會把假的英制換算數字（原本 18.0m→59.1ft）誤植成使用者沒填過的資料。
            _maxDepth           = State(initialValue: 0)
            _durationMinutes    = State(initialValue: 45)
            originalDiveTimeSeconds = nil
            // 不給預設值（C2）：28.0 是一個合理的熱帶水溫，使用者不會覺得需要改
            // 它，於是預設值就變成了記錄值。比照 airTemperature 等既有欄位。
            _waterTemperature   = State(initialValue: nil)
            _environmentType    = State(initialValue: nil)
            showsLegacyAltitudeOption = false
            _notes              = State(initialValue: "")
            _diveMode           = State(initialValue: .scuba)
            modeStartsBlank     = false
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
            _maxDepth           = State(initialValue: dive.maxDepth)
            _durationMinutes    = State(initialValue: max(1, dive.diveTimeSeconds / 60))
            originalDiveTimeSeconds = dive.diveTimeSeconds
            _waterTemperature   = State(initialValue: dive.waterTemperature)
            _environmentType    = State(initialValue: dive.environmentType)
            showsLegacyAltitudeOption = dive.environmentType == DiveLog.legacyAltitudeEnvironmentType
            _notes              = State(initialValue: dive.notes)
            let blankMode = dive.displayGasMix == nil && dive.diveModeValue == .scuba
            _diveMode           = State(initialValue: blankMode ? nil : dive.diveModeValue)
            modeStartsBlank     = blankMode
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

    private var maxDepthDisplay: Binding<Double> {
        Binding(
            get: { unitSystem.convertDepth(metersValue: maxDepth) },
            set: { maxDepth = unitSystem.metersValue(fromDisplay: $0) }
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

    /// 氣體選項鎖住：可信 Trimix；或氣體不可信且（原因是多氣體／循環呼吸器，或模式尚未重選為水肺）。
    private var gasLocked: Bool {
        if isTrustedTrimix { return true }
        if gasUnknown { return !canSetUnknownGas || diveMode != .scuba }
        return false
    }

    private var isSaveEnabled: Bool {
        maxDepth > 0 && durationMinutes > 0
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
                    if case .edit = mode {
                        Picker(languageManager.localized("Dive Mode"), selection: $diveMode) {
                            if modeStartsBlank {
                                Text(verbatim: "").tag(DiveLogMode?.none)
                            }
                            Text(verbatim: languageManager.localized("Scuba")).tag(DiveLogMode?.some(.scuba))
                            Text(verbatim: languageManager.localized("Freedive")).tag(DiveLogMode?.some(.free))
                            Text(verbatim: languageManager.localized("Snorkel")).tag(DiveLogMode?.some(.snorkel))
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
                        TextField(String("45"), value: $durationMinutes,
                                  format: .number)
                            .labelsHidden()
                            #if os(iOS)
                            .keyboardType(.numberPad)
                            #endif
                            .multilineTextAlignment(.trailing)
                            .frame(width: 70)
                            .focused($focusedField, equals: .durationMinutes)
                        Text(verbatim: languageManager.localized("min"))
                            .foregroundStyle(.secondary)
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel(
                        String(format: languageManager.localized("Duration: %d minutes"), locale: languageManager.locale, durationMinutes)
                    )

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
                        TextField(String("0.0"), value: maxDepthDisplay,
                                  format: .number.precision(.fractionLength(1)))
                            .labelsHidden()
                            #if os(iOS)
                            .keyboardType(.decimalPad)
                            #endif
                            .multilineTextAlignment(.trailing)
                            .frame(width: 70)
                            .focused($focusedField, equals: .maxDepth)
                            .foregroundStyle(maxDepth == 0 ? .secondary : .primary)
                        Text(unitSystem.depthSymbol)
                            .foregroundStyle(.secondary)
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel(
                        maxDepth == 0
                            ? "\(languageManager.localized("Max Depth")) (\(languageManager.localized("Required")))"
                            : String(format: languageManager.localized("Max Depth: %@"), locale: languageManager.locale, unitSystem.formatDepth(maxDepth))
                    )

                    // 水溫（nil = 未記錄，C2）
                    HStack {
                        Text(verbatim: languageManager.localized("Water Temp"))
                            .foregroundStyle(.primary)
                        Spacer()
                        TextField(String("–"), value: waterTemperatureDisplay,
                                  format: .number.precision(.fractionLength(1)))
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
                } header: {
                    Text(verbatim: languageManager.localized("Dive Data & Time"))
                } footer: {
                    // 「儲存」按鈕在 maxDepth == 0 時會靜默停用，沒有任何視覺/VoiceOver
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
                        TextField(String("–"),
                                  value: airTemperatureDisplay,
                                  format: .number.precision(.fractionLength(1)))
                            .labelsHidden()
                            #if os(iOS)
                            .keyboardType(.decimalPad)
                            #endif
                            .multilineTextAlignment(.trailing)
                            .frame(width: 70)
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
                        Text(verbatim: languageManager.localized("Slight")).tag(String?.some("slight"))
                        Text(verbatim: languageManager.localized("Moderate")).tag(String?.some("moderate"))
                        Text(verbatim: languageManager.localized("Strong")).tag(String?.some("strong"))
                    }

                    // 能見度（nil = 未記錄）
                    HStack {
                        Text(languageManager.localized("Visibility"))
                            .foregroundStyle(.primary)
                        Spacer()
                        TextField(String("–"),
                                  value: visibilityDisplay,
                                  format: .number.precision(.fractionLength(1)))
                            .labelsHidden()
                            #if os(iOS)
                            .keyboardType(.decimalPad)
                            #endif
                            .multilineTextAlignment(.trailing)
                            .frame(width: 70)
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
                        TextField(String("–"), value: weightTotalDisplay,
                                  format: .number.precision(.fractionLength(1)))
                            .labelsHidden()
                            #if os(iOS)
                            .keyboardType(.decimalPad)
                            #endif
                            .multilineTextAlignment(.trailing)
                            .frame(width: 70)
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
                        TextField(String("–"), value: cylinderStartPressureDisplay,
                                  format: .number.precision(.fractionLength(0)))
                            .labelsHidden()
                            #if os(iOS)
                            .keyboardType(.numberPad)
                            #endif
                            .multilineTextAlignment(.trailing)
                            .frame(width: 70)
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

                    // 氣瓶結束壓力（nil = 未填入，見 init 註解）
                    HStack {
                        Text(languageManager.localized("End Pressure"))
                            .foregroundStyle(.primary)
                        Spacer()
                        TextField(String("–"), value: cylinderEndPressureDisplay,
                                  format: .number.precision(.fractionLength(0)))
                            .labelsHidden()
                            #if os(iOS)
                            .keyboardType(.numberPad)
                            #endif
                            .multilineTextAlignment(.trailing)
                            .frame(width: 70)
                            .foregroundStyle(cylinderEndPressure == nil ? .secondary : .primary)
                        Text(unitSystem.pressureSymbol)
                            .foregroundStyle(.secondary)
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel(
                        languageManager.localized("End Pressure")
                    )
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
                        .disabled(!isSaveEnabled)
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
                        .disabled(!isSaveEnabled)
                        .fontWeight(.semibold)
                        .accessibilityHint(
                            isSaveEnabled ? "" : "\(languageManager.localized("Max Depth")): \(languageManager.localized("Required"))"
                        )
                }
                #endif
            }
        }
        #if !os(iOS)
        // macOS：約束 sheet 尺寸，避免 Form 被撐到整個視窗寬度導致版面崩潰
        .frame(minWidth: 460, idealWidth: 520, maxWidth: 560,
               minHeight: 560, idealHeight: 660)
        #endif
    }

    // MARK: - Save

    /// 編輯存檔時是否寫入氣體：使用者動過氣體、氣體沒鎖、且模式是水肺（自由潛水／浮潛不寫氣體）。
    private var gasWillBeWritten: Bool {
        gasEdited && !gasLocked && diveMode == .scuba
    }

    private func save() {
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

            modelContext.insert(dive)

            // v1.5：回報手動紀錄總數（含剛 insert 未存檔的這筆，見 `ReviewPromptPolicyTests`）；計數失敗 ⇒ 0，不問、不影響存檔。
            if let onCreated {
                let manualCount = (try? modelContext.fetchCount(
                    FetchDescriptor<DiveLog>(predicate: #Predicate { $0.sourceFormat == "manual" }))) ?? 0
                onCreated(manualCount)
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
        }

        dismiss()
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

    func body(content: Content) -> some View {
        content.sheet(isPresented: $isPresented, onDismiss: {
            guard reviewPending else { return }
            reviewPending = false
            requestReview()
        }) {
            DiveLogEditSheet(mode: .new) { manualCount in
                reviewPending = ReviewPromptPolicy.consume(.manualDiveCreated(totalManualDives: manualCount))
            }
        }
    }
}

extension View {
    func newDiveSheet(isPresented: Binding<Bool>) -> some View {
        modifier(NewDiveSheetModifier(isPresented: isPresented))
    }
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
