// SchemaMigrationHistoryTests.swift — JD2-LogbookTests
// v1.4（PM 2026-10-26 裁示 A 方案）：每一個上架版本的 store 都要能用 App 的開檔路徑（含遷移計劃）打開。
// 背景：只列 v1.3 時，v1.2 store 直接裝 v1.4 ⇒ 開檔失敗（模擬器實測，`docs/V1_4_AUDIT_TEST_PLAN.md` T1）。
//
// ⚠️ 這裡的舊版 store 由 `DiveLogSchemaV1_x` 凍結拷貝寫出——它只證明「計劃涵蓋這份拷貝」。
// 拷貝是否等於當年上架的模型，靠模擬器用**當年 build** 實測（T1／T2／T3），兩者缺一不可。

import XCTest
import Foundation
import SwiftData
@testable import JoyDive_

@MainActor
final class SchemaMigrationHistoryTests: XCTestCase {

    private var tempDir: URL!

    override func setUp() async throws {
        tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("SchemaMigrationHistoryTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
    }

    override func tearDown() async throws {
        try? FileManager.default.removeItem(at: tempDir)
    }

    private func openWithAppPath(_ url: URL) throws -> [DiveLog] {
        let schema = Schema(versionedSchema: DiveLogSchemaV1_5.self)
        let result = DiveLogDatabase.openPersistentContainer(
            schema: schema, configuration: ModelConfiguration(schema: schema, url: url))
        guard case .success(let container) = result else {
            XCTFail("舊版 store 應可遷移到目前版本，實際：\(result)")
            throw XCTSkip("open failed")
        }
        return try ModelContext(container).fetch(FetchDescriptor<DiveLog>(sortBy: [SortDescriptor(\.dateTime)]))
    }

    /// v1.0 (Build 2) store → 目前版本：既有值保留；新增欄位取預設值（avgDepth 0、importExtras "{}"、diveMode scuba）。
    func testV1_0StoreMigratesToCurrent() throws {
        let url = tempDir.appendingPathComponent("v1_0.store")
        do {
            let schema = Schema(versionedSchema: DiveLogSchemaV1_0.self)
            let container = try ModelContainer(for: schema, configurations: [ModelConfiguration(schema: schema, url: url)])
            let context = ModelContext(container)
            let old = DiveLogSchemaV1_0.DiveLog(dateTime: Date(timeIntervalSince1970: 1_000), location: "v1.0",
                                                maxDepth: 18, diveTimeSeconds: 2400, waterTemperature: 26)
            old.environmentType = "altitude"
            old.surfacePressureBar = 1.0
            old.notes = "keep me"
            context.insert(old)
            try context.save()
        }
        let dives = try openWithAppPath(url)
        XCTAssertEqual(dives.count, 1)
        let dive = try XCTUnwrap(dives.first)
        XCTAssertEqual(dive.location, "v1.0")
        XCTAssertEqual(dive.waterTemperature, 26)
        XCTAssertEqual(dive.environmentType, "altitude", "既有值不得改寫")
        XCTAssertEqual(dive.notes, "keep me")
        XCTAssertEqual(dive.avgDepth, 0)
        XCTAssertEqual(dive.importExtrasJSON, "{}")
        XCTAssertEqual(dive.diveModeValue, .scuba)
        XCTAssertTrue(dive.isReplayBlockedByLegacyAltitude, "v1.0 的 altitude＋1.0 一樣走閘門")
    }

    /// v1.2 (Build 3) store → 目前版本。
    func testV1_2StoreMigratesToCurrent() throws {
        let url = tempDir.appendingPathComponent("v1_2.store")
        do {
            let schema = Schema(versionedSchema: DiveLogSchemaV1_2.self)
            let container = try ModelContainer(for: schema, configurations: [ModelConfiguration(schema: schema, url: url)])
            let context = ModelContext(container)
            let old = DiveLogSchemaV1_2.DiveLog(dateTime: Date(timeIntervalSince1970: 2_000), location: "v1.2",
                                                maxDepth: 14, diveTimeSeconds: 3000, waterTemperature: 15)
            old.environmentType = "freshwater"
            old.metersPerBar = 10.3
            old.avgDepth = 9
            old.importExtrasJSON = #"{"buddy":"Amy"}"#
            context.insert(old)
            try context.save()
        }
        let dives = try openWithAppPath(url)
        XCTAssertEqual(dives.count, 1)
        let dive = try XCTUnwrap(dives.first)
        XCTAssertEqual(dive.environmentType, "freshwater")
        XCTAssertEqual(dive.metersPerBar, 10.3)
        XCTAssertEqual(dive.avgDepth, 9)
        XCTAssertEqual(dive.waterTemperature, 15)
        XCTAssertTrue(dive.matchesSearch("amy"), "v1.2 匯入的潛伴遷移後可搜尋")
        XCTAssertEqual(dive.diveModeValue, .scuba)
    }

    /// v1.3 (Build 4) store → 目前版本（外部稽核 W-14，2026-12-19：原本只缺這一條路徑）。
    /// v1.3 的 `environmentType` 非 optional、預設 "seawater"；v1.4 改 optional——既有值不得被改寫成 nil。
    func testV1_3StoreMigratesToCurrent() throws {
        let url = tempDir.appendingPathComponent("v1_3.store")
        do {
            let schema = Schema(versionedSchema: DiveLogSchemaV1_3.self)
            let container = try ModelContainer(for: schema, configurations: [ModelConfiguration(schema: schema, url: url)])
            let context = ModelContext(container)
            let scuba = DiveLogSchemaV1_3.DiveLog(dateTime: Date(timeIntervalSince1970: 3_000), location: "v1.3 scuba",
                                                  maxDepth: 22, diveTimeSeconds: 2700, waterTemperature: nil)
            scuba.environmentType = "freshwater"
            scuba.avgDepth = 12
            scuba.notes = "keep me"
            let free = DiveLogSchemaV1_3.DiveLog(dateTime: Date(timeIntervalSince1970: 4_000), location: "v1.3 free",
                                                 maxDepth: 8, diveTimeSeconds: 60, waterTemperature: 27)
            free.diveMode = "free"
            context.insert(scuba)
            context.insert(free)
            try context.save()
        }
        let dives = try openWithAppPath(url)
        XCTAssertEqual(dives.map(\.location), ["v1.3 scuba", "v1.3 free"])
        XCTAssertEqual(dives[0].environmentType, "freshwater", "既有值不得改寫")
        XCTAssertEqual(dives[1].environmentType, "seawater", "v1.3 預設值照原樣帶過來")
        XCTAssertNil(dives[0].waterTemperature)
        XCTAssertEqual(dives[1].waterTemperature, 27)
        XCTAssertEqual(dives[0].avgDepth, 12)
        XCTAssertEqual(dives[0].notes, "keep me")
        XCTAssertEqual(dives.map(\.diveModeValue), [.scuba, .free])
        XCTAssertTrue(dives.allSatisfy { $0.diveNumber == nil }, "遷移本身不補號")
    }

    /// v1.4 (Build 5) store → v1.5：既有值保留、`diveNumber` 遷移後為 nil；App 開檔後的補號依時間編 1…N、只編水肺。
    func testV1_4StoreMigratesAndGetsChronologicalDiveNumbers() throws {
        let url = tempDir.appendingPathComponent("v1_4.store")
        do {
            let schema = Schema(versionedSchema: DiveLogSchemaV1_4.self)
            let container = try ModelContainer(for: schema, configurations: [ModelConfiguration(schema: schema, url: url)])
            let context = ModelContext(container)
            // 刻意亂序寫入：編號要照時間，不照寫入順序。
            for (day, mode) in [(3, "scuba"), (1, "scuba"), (2, "free"), (4, "scuba")] {
                let old = DiveLogSchemaV1_4.DiveLog(dateTime: Date(timeIntervalSince1970: Double(day) * 86_400),
                                                    location: "d\(day)", maxDepth: 18, diveTimeSeconds: 2400)
                old.diveMode = mode
                old.environmentType = nil
                context.insert(old)
            }
            try context.save()
        }
        let schema = Schema(versionedSchema: DiveLogSchemaV1_5.self)
        guard case .success(let container) = DiveLogDatabase.openPersistentContainer(
            schema: schema, configuration: ModelConfiguration(schema: schema, url: url)) else {
            return XCTFail("v1.4 store 應可遷移到 v1.5")
        }
        let context = ModelContext(container)
        let before = try context.fetch(FetchDescriptor<DiveLog>())
        XCTAssertEqual(before.count, 4)
        XCTAssertTrue(before.allSatisfy { $0.diveNumber == nil }, "遷移本身不補號")
        XCTAssertTrue(before.allSatisfy { $0.environmentType == nil }, "既有值不得改寫")

        XCTAssertEqual(DiveLogDatabase.assignMissingDiveNumbers(context: context, autoAssign: true), 3)
        let dives = try ModelContext(container).fetch(FetchDescriptor<DiveLog>(sortBy: [SortDescriptor(\.dateTime)]))
        XCTAssertEqual(dives.map(\.location), ["d1", "d2", "d3", "d4"])
        XCTAssertEqual(dives.map(\.diveNumber), [1, nil, 2, 3], "已存檔；自由潛水不編號")
        XCTAssertEqual(DiveLogDatabase.assignMissingDiveNumbers(context: context, autoAssign: true), 0, "第二次開檔不重複補號")
    }
}
