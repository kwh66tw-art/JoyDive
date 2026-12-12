// DiveLogBackup.swift — JD2Core/Models/DiveLogBackup.swift
// v1.1 #14 — Export/Import 備份功能
//
// DiveLog（SwiftData @Model）不直接做 Codable，改用獨立 DTO 解耦匯出格式與
// SwiftData schema，未來 schema 演進時備份格式可獨立版本化（schemaVersion）。

import Foundation

/// 單筆潛水日誌的備份 DTO，欄位與 DiveLog 一一對應
struct DiveLogBackupEntry: Codable {
    var dateTime: Date
    var location: String
    var latitude: Double?
    var longitude: Double?
    var maxDepth: Double
    var diveTimeSeconds: Int
    var gasMixJSON: String
    /// 水溫（攝氏度）。nil = 未記錄（C2，2026-09-07）。**Optional 是刻意的**：
    /// 舊備份檔（C2 之前匯出）一律帶非 nil 數字，新備份檔可能帶 nil——兩者都要能
    /// 正確還原，型別必須跟 `DiveLog.waterTemperature` 同步保持 optional。
    var waterTemperature: Double?
    /// 水域類型。nil = 未記錄（v1.4 A1）。**Optional 是刻意的**，理由同 `waterTemperature`：
    /// 舊備份檔一律帶字串（照原值還原），新備份檔可能沒有這個 key——合成的 `init(from:)` 對
    /// Optional 用 `decodeIfPresent`，兩者都能還原。型別必須跟 `DiveLog.environmentType` 同步。
    var environmentType: String?
    var surfacePressureBar: Double
    var metersPerBar: Double
    var weather: String?
    var airTemperature: Double?
    var surfaceCondition: String?
    var waterflow: String?
    var visibility: Double?
    var entryTime: Date?
    var exitTime: Date?
    var wetsuitThickness: String?
    var weightTotal: Double?
    var cylinderMaterial: String?
    var cylinderSize: String?
    var cylinderStartPressure: Double?
    var cylinderEndPressure: Double?
    var notes: String
    var profileSamplesJSON: String
    var sourceFormat: String
    /// 潛水類型（`DiveLogMode` rawValue）。
    /// **Optional 是刻意的**：Codable 合成的 `init(from:)` 對缺鍵的非 Optional 欄位會
    /// 直接 throw，v1.1/v1.2 產出的既有備份檔沒有這個 key，宣告成 Optional 才能讓
    /// 舊備份繼續還原（additive-only，家族 F-04）。還原時 nil → `.scuba`。
    var diveMode: String?
    var avgDepth: Double
    var importExtrasJSON: String
    /// 潛水編號（v1.5）。Optional：舊備份檔沒有這個 key（理由同 `diveMode`）。
    /// 還原規則見 `DiveLogDatabase.importFromJSON`（資料庫原本沒有編號才沿用備份的編號）。
    var diveNumber: Int?
    var createdAt: Date
    var updatedAt: Date

    init(from dive: DiveLog) {
        dateTime              = dive.dateTime
        location              = dive.location
        latitude              = dive.latitude
        longitude             = dive.longitude
        maxDepth              = dive.maxDepth
        diveTimeSeconds       = dive.diveTimeSeconds
        gasMixJSON            = dive.gasMixJSON
        waterTemperature      = dive.waterTemperature
        environmentType       = dive.environmentType
        surfacePressureBar    = dive.surfacePressureBar
        metersPerBar          = dive.metersPerBar
        weather               = dive.weather
        airTemperature        = dive.airTemperature
        surfaceCondition      = dive.surfaceCondition
        waterflow             = dive.waterflow
        visibility            = dive.visibility
        entryTime             = dive.entryTime
        exitTime              = dive.exitTime
        wetsuitThickness      = dive.wetsuitThickness
        weightTotal           = dive.weightTotal
        cylinderMaterial      = dive.cylinderMaterial
        cylinderSize          = dive.cylinderSize
        cylinderStartPressure = dive.cylinderStartPressure
        cylinderEndPressure   = dive.cylinderEndPressure
        notes                 = dive.notes
        profileSamplesJSON    = dive.profileSamplesJSON
        sourceFormat          = dive.sourceFormat
        diveMode              = dive.diveMode
        avgDepth              = dive.avgDepth
        importExtrasJSON      = dive.importExtrasJSON
        diveNumber            = dive.diveNumber
        createdAt             = dive.createdAt
        updatedAt             = dive.updatedAt
    }

    /// 還原為新的 DiveLog 實例（尚未 insert 進 modelContext）
    func makeDiveLog() -> DiveLog {
        let dive = DiveLog(
            dateTime:         dateTime,
            location:         location,
            maxDepth:         maxDepth,
            diveTimeSeconds:  diveTimeSeconds,
            gasMixJSON:       gasMixJSON,
            waterTemperature: waterTemperature
        )
        dive.latitude              = latitude
        dive.longitude             = longitude
        dive.environmentType       = environmentType
        dive.surfacePressureBar    = surfacePressureBar
        dive.metersPerBar          = metersPerBar
        dive.weather               = weather
        dive.airTemperature        = airTemperature
        dive.surfaceCondition      = surfaceCondition
        dive.waterflow             = waterflow
        dive.visibility            = visibility
        dive.entryTime             = entryTime
        dive.exitTime              = exitTime
        dive.wetsuitThickness      = wetsuitThickness
        dive.weightTotal           = weightTotal
        dive.cylinderMaterial      = cylinderMaterial
        dive.cylinderSize          = cylinderSize
        dive.cylinderStartPressure = cylinderStartPressure
        dive.cylinderEndPressure   = cylinderEndPressure
        dive.notes                 = notes
        dive.profileSamplesJSON    = profileSamplesJSON
        dive.sourceFormat          = sourceFormat
        dive.diveMode              = diveMode ?? DiveLogMode.scuba.rawValue
        dive.avgDepth              = avgDepth
        dive.importExtrasJSON      = importExtrasJSON
        dive.diveNumber            = diveNumber
        dive.createdAt             = createdAt
        dive.updatedAt             = updatedAt
        return dive
    }
}

/// 完整備份檔案結構（含版本號，供未來格式演進判斷相容性）
struct DiveLogBackup: Codable {
    var schemaVersion: Int = 1
    var exportedAt: Date = Date()
    var appVersion: String
    var dives: [DiveLogBackupEntry]
}
