// DiveNumberingTests.swift — JD2-LogbookTests
// v1.5 潛水編號規則（PM 2026-12-12，`docs/decisions/D-2026-12-12-潛水編號規格.md`）。
// 每個測試的數值例子對應裁示原文；PM 例子在測試名稱上標明。

import XCTest
import SwiftData
@testable import JoyDive_

@MainActor
final class DiveNumberingTests: XCTestCase {

    /// 第 `day` 天的水肺潛水（不進資料庫，規則函式只看陣列）。
    private func dive(_ day: Int, _ number: Int? = nil, mode: DiveLogMode = .scuba) -> DiveLog {
        let d = DiveLog(dateTime: Date(timeIntervalSince1970: Double(day) * 86_400),
                        location: "d\(day)", maxDepth: 18, diveTimeSeconds: 2400)
        d.diveModeValue = mode
        d.diveNumber = number
        return d
    }

    private func numbers(_ dives: [DiveLog]) -> [Int?] {
        DiveNumbering.chronological(dives).map(\.diveNumber)
    }

    // MARK: 補號／新紀錄

    /// (a) 升級：全部沒有編號 ⇒ 依時間編 1…N（不照陣列順序）。
    func testUpgradeNumbersChronologicallyFromOne() {
        let dives = [dive(3), dive(1), dive(2)]
        XCTAssertEqual(DiveNumbering.assignMissing(in: dives, autoAssign: true), 3)
        XCTAssertEqual(numbers(dives), [1, 2, 3])
    }

    /// (b) 新紀錄＝最大編號＋1，即使時間比既有紀錄早（補登舊潛水）。
    func testNewDiveGetsMaxPlusOneEvenIfOlder() {
        let dives = [dive(5, 1), dive(6, 2), dive(1)]
        DiveNumbering.assignMissing(in: dives, autoAssign: true)
        XCTAssertEqual(dives[2].diveNumber, 3)
    }

    /// 匯入批次：多筆新紀錄依時間接在最大編號之後。
    func testImportBatchNumbersInTimeOrderAfterMax() {
        let dives = [dive(1, 10), dive(9), dive(7)]
        DiveNumbering.assignMissing(in: dives, autoAssign: true)
        XCTAssertEqual(dives[2].diveNumber, 11)
        XCTAssertEqual(dives[1].diveNumber, 12)
    }

    /// Q7 只算水肺；改成自由潛水 ⇒ 編號清掉；Q4 其他編號不動（不補號）。
    func testOnlyScubaNumberedAndModeChangeClearsWithoutRenumbering() {
        let dives = [dive(1, 1), dive(2, 2), dive(3, 3), dive(4, mode: .free)]
        dives[1].diveModeValue = .free
        XCTAssertEqual(DiveNumbering.assignMissing(in: dives, autoAssign: true), 1)
        XCTAssertEqual(dives.map(\.diveNumber), [1, nil, 3, nil])
    }

    /// Q4 刪除不變動：中間少一筆，補號不會往前補。
    func testDeletedGapIsNotRefilled() {
        let dives = [dive(1, 1), dive(3, 3), dive(4)]
        DiveNumbering.assignMissing(in: dives, autoAssign: true)
        XCTAssertEqual(dives.map(\.diveNumber), [1, 3, 4])
    }

    /// 設定「自動編號」關閉：不補號、既有編號保留；非水肺的編號仍清掉。
    func testAutoNumberingOffDoesNotAssign() {
        let dives = [dive(1, 1), dive(2), dive(3, 3, mode: .free)]
        XCTAssertEqual(DiveNumbering.assignMissing(in: dives, autoAssign: false), 1)
        XCTAssertEqual(dives.map(\.diveNumber), [1, nil, nil])
        XCTAssertEqual(DiveNumbering.assignMissing(in: dives, autoAssign: true), 1, "再打開 ⇒ 補齊")
        XCTAssertEqual(dives[1].diveNumber, 2)
    }

    /// 首次安裝預設開、舊版升級預設關；已有設定值就不改（PM 2026-12-12）。
    func testAutoNumberingDefaultFreshInstallVsUpgrade() throws {
        let suite = "DiveNumberingTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let key = DiveNumbering.autoNumberingKey

        DiveNumbering.resolveAutoNumberingDefault(isUpgrade: false, defaults: defaults)
        XCTAssertEqual(defaults.object(forKey: key) as? Bool, true, "首次安裝 ⇒ 開")
        defaults.removeObject(forKey: key)
        DiveNumbering.resolveAutoNumberingDefault(isUpgrade: true, defaults: defaults)
        XCTAssertEqual(defaults.object(forKey: key) as? Bool, false, "舊版升級 ⇒ 關")
        defaults.set(true, forKey: key)
        DiveNumbering.resolveAutoNumberingDefault(isUpgrade: true, defaults: defaults)
        XCTAssertEqual(defaults.object(forKey: key) as? Bool, true, "使用者已選過 ⇒ 不改")
    }

    // MARK: 慶祝

    func testMilestoneExactHit() {
        XCTAssertEqual(DiveNumbering.milestone(from: 99, to: 100), 100)
        XCTAssertEqual(DiveNumbering.milestone(from: 3, to: 4), 4, "4＝完成 OW 課程")
        XCTAssertNil(DiveNumbering.milestone(from: 100, to: 101))
    }

    /// 一次跨過 10 與 30 ⇒ 只慶祝最高的 30。
    func testMilestoneCrossingSeveralPicksHighest() {
        XCTAssertEqual(DiveNumbering.milestone(from: 8, to: 35), 30)
    }

    /// Q2 第一次匯入（匯入前沒有任何編號）不慶祝。
    func testFirstImportDoesNotCelebrate() {
        XCTAssertNil(DiveNumbering.importMilestone(previousMax: 0, newMax: 120))
        XCTAssertEqual(DiveNumbering.importMilestone(previousMax: 98, newMax: 103), 100)
    }

    // MARK: 編輯

    /// PM 例：#1 改 #61 ⇒ 後面每筆 +60（只能選「後續依序變動」）。
    func testPMExampleOneTo61ShiftsAllLater() {
        let dives = (1...4).map { dive($0, $0) }
        XCTAssertEqual(DiveNumbering.allowedOptions(newNumber: 61, for: dives[0], in: dives), [.shiftFollowing])
        DiveNumbering.apply(newNumber: 61, to: dives[0], in: dives, option: .shiftFollowing)
        XCTAssertEqual(dives.map(\.diveNumber), [61, 62, 63, 64])
    }

    /// PM 例：#25 改 #28 ⇒ #1–#24 不變，原 #25 之後 +3。
    func testPMExample25To28() {
        let dives = (1...30).map { dive($0, $0) }
        DiveNumbering.apply(newNumber: 28, to: dives[24], in: dives, option: .shiftFollowing)
        XCTAssertEqual(dives[23].diveNumber, 24)
        XCTAssertEqual(dives[24].diveNumber, 28)
        XCTAssertEqual(dives[25].diveNumber, 29)
        XCTAssertEqual(dives[29].diveNumber, 33)
    }

    /// Q3 可跳號：前後之間有空號時可以只改這筆。
    func testOnlyThisAllowedInsideGap() {
        let dives = [dive(1, 1), dive(2, 2), dive(3, 10)]
        XCTAssertEqual(DiveNumbering.allowedOptions(newNumber: 5, for: dives[1], in: dives), [.onlyThis, .shiftFollowing])
        DiveNumbering.apply(newNumber: 5, to: dives[1], in: dives, option: .onlyThis)
        XCTAssertEqual(dives.map(\.diveNumber), [1, 5, 10])
    }

    /// 編號依時間遞增：不得 ≤ 前一筆；不得 < 1。
    func testNumberNotGreaterThanPreviousIsRejected() {
        let dives = [dive(1, 1), dive(2, 2), dive(3, 3)]
        XCTAssertEqual(DiveNumbering.allowedOptions(newNumber: 1, for: dives[1], in: dives), [])
        XCTAssertEqual(DiveNumbering.allowedOptions(newNumber: 0, for: dives[0], in: dives), [])
        XCTAssertEqual(DiveNumbering.neighbors(of: dives[1], in: dives).previous, 1)
    }

    /// 最後一筆：後面沒有紀錄 ⇒ 不用問，只有「只改這筆」。
    func testLastDiveNeedsNoQuestion() {
        let dives = [dive(1, 1), dive(2, 2)]
        XCTAssertEqual(DiveNumbering.allowedOptions(newNumber: 50, for: dives[1], in: dives), [.onlyThis])
    }

    /// 改小（負差值）也照樣平移後續。
    func testShiftDownwards() {
        let dives = [dive(1, 1), dive(2, 10), dive(3, 11)]
        DiveNumbering.apply(newNumber: 2, to: dives[1], in: dives, option: .shiftFollowing)
        XCTAssertEqual(dives.map(\.diveNumber), [1, 2, 3])
    }

    // MARK: 新增到空缺（PM 2026-12-12 補充）

    /// PM 例：#25–29 沒紀錄，新增一筆 #26 ⇒ 原 #30 之後維持不動。
    func testPMExampleNewDiveIntoGapKeepsLaterNumbers() {
        let dives = [dive(1, 24), dive(10, 30), dive(11, 31)]
        let new = dive(5)
        XCTAssertEqual(DiveNumbering.checkNewNumber(26, for: new, existing: dives), .ok)
        XCTAssertEqual(DiveNumbering.insert(number: 26, for: new, existing: dives), 0)
        XCTAssertEqual((dives + [new]).map(\.diveNumber), [24, 30, 31, 26])
        XCTAssertNil(DiveNumbering.milestone(from: 31, to: DiveNumbering.maxNumber(in: dives + [new])), "填空缺不提高最大編號 ⇒ 不慶祝")
    }

    /// PM 補充：「連續值，後面的序號就往後推；新值後有跳號，空號之後都不變動」。
    /// 既有 24、25、26、30、31，新增 #25（時間在 24 與 25 之間）⇒ 25→26、26→27，30、31 不動。
    func testPMExampleNewDiveShiftsConsecutiveUntilGap() {
        let dives = [dive(1, 24), dive(3, 25), dive(4, 26), dive(6, 30), dive(7, 31)]
        let new = dive(2)
        XCTAssertEqual(DiveNumbering.checkNewNumber(25, for: new, existing: dives), .ok)
        XCTAssertEqual(DiveNumbering.insert(number: 25, for: new, existing: dives), 2)
        XCTAssertEqual(dives.map(\.diveNumber), [24, 26, 27, 30, 31])
        XCTAssertEqual(new.diveNumber, 25)
    }

    /// 推到剛好補滿空號：既有 25、26、28，新增 #25 ⇒ 26、27，原 28 不動（27 < 28）。
    func testShiftStopsWhenItReachesGap() {
        let dives = [dive(3, 25), dive(4, 26), dive(6, 28)]
        let new = dive(2)
        DiveNumbering.insert(number: 25, for: new, existing: dives)
        XCTAssertEqual(dives.map(\.diveNumber), [26, 27, 28])
    }

    /// 一路連續到最後一筆 ⇒ 全部後推、最大編號 +1（跨門檻會慶祝）。
    func testShiftThroughEndRaisesMax() {
        let dives = [dive(1, 8), dive(3, 9)]
        let new = dive(2)
        DiveNumbering.insert(number: 9, for: new, existing: dives)
        XCTAssertEqual(dives.map(\.diveNumber), [8, 10])
        XCTAssertEqual(DiveNumbering.milestone(from: 9, to: DiveNumbering.maxNumber(in: dives + [new])), 10)
    }

    /// 新增填的編號 ≤ 前一筆（依時間）⇒ 擋下。
    func testNewDiveNumberNotAbovePreviousIsRejected() {
        let dives = [dive(1, 24), dive(10, 30)]
        XCTAssertEqual(DiveNumbering.checkNewNumber(24, for: dive(5), existing: dives), .notAbovePrevious(24))
        XCTAssertEqual(DiveNumbering.checkNewNumber(0, for: dive(0), existing: dives), .notAbovePrevious(0))
        XCTAssertEqual(DiveNumbering.checkNewNumber(30, for: dive(5), existing: dives), .ok, "撞下一筆 ⇒ 合法，由 insert 往後推")
    }

    // MARK: 資料庫路徑

    /// `addBatch`（匯入／模擬資料的寫入點）會自動帶號。
    func testAddBatchAssignsNumbers() throws {
        let schema = Schema(versionedSchema: DiveLogSchemaV1_5.self)
        let container = try ModelContainer(for: schema, configurations: [ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)])
        let context = container.mainContext
        context.insert(dive(1, 7))
        try context.save()
        let newDives = [dive(5), dive(3)]
        for d in newDives { context.insert(d) }
        DiveNumbering.assignMissing(in: DiveNumbering.allDives(in: context), autoAssign: true)
        XCTAssertEqual(newDives.map(\.diveNumber), [9, 8])
    }

    /// 備份 DTO 帶編號往返；舊備份（沒有 key）解碼為 nil。
    func testBackupRoundtripAndLegacyBackup() throws {
        let d = dive(1, 42)
        let entry = DiveLogBackupEntry(from: d)
        let data = try JSONEncoder().encode(entry)
        let decoded = try JSONDecoder().decode(DiveLogBackupEntry.self, from: data)
        XCTAssertEqual(decoded.makeDiveLog().diveNumber, 42)

        var object = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        object.removeValue(forKey: "diveNumber")
        let legacy = try JSONDecoder().decode(DiveLogBackupEntry.self,
                                              from: JSONSerialization.data(withJSONObject: object))
        XCTAssertNil(legacy.diveNumber)
    }
}
