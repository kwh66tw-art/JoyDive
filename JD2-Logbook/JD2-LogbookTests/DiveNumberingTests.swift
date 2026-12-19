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

    // MARK: R-09④（PM 2026-12-19）：打開自動編號時順序顛倒 ⇒ 可選「依日期時間從 #1 重新編號」

    /// 例：#120（第 1 天）、#5（第 3 天）、自由潛水 #9（第 2 天）、未編號（第 4 天）⇒ 1、nil、2、3。
    func testRenumberAllByDateStartsAtOneAndClearsNonScuba() {
        let dives = [dive(3, 5), dive(1, 120), dive(2, 9, mode: .free), dive(4)]
        XCTAssertFalse(DiveNumbering.orderViolations(in: dives).isEmpty, "前提：#120 比 #5 早卻較大")
        XCTAssertEqual(DiveNumbering.renumberAllByDate(in: dives), 4)
        XCTAssertEqual(numbers(dives), [1, nil, 2, 3])
        XCTAssertTrue(DiveNumbering.orderViolations(in: dives).isEmpty)
        XCTAssertEqual(DiveNumbering.renumberAllByDate(in: dives), 0, "第二次沒有改動")
    }

    /// 沿用原來編號＝既有 `assignMissing`：顛倒的編號不動，只補空號。
    func testKeepExistingNumbersOnlyFillsMissing() {
        let dives = [dive(1, 5), dive(2, 3), dive(3)]
        XCTAssertEqual(DiveNumbering.assignMissing(in: dives, autoAssign: true), 1)
        XCTAssertEqual(numbers(dives), [5, 3, 6])
    }

    // MARK: R-09⑤（PM 2026-12-19）：輸入範圍（本專案決定）

    func testInputLimitsBoundaries() {
        XCTAssertTrue(DiveInputLimits.maxDepthMeters.contains(200))
        XCTAssertFalse(DiveInputLimits.maxDepthMeters.contains(200.1))
        XCTAssertFalse(DiveInputLimits.maxDepthMeters.contains(-0.5))
        XCTAssertTrue(DiveInputLimits.diveTimeSeconds.contains(10_800))      // 3 h
        XCTAssertFalse(DiveInputLimits.diveTimeSeconds.contains(10_801))
        XCTAssertFalse(DiveInputLimits.diveTimeSeconds.contains(0))
        XCTAssertTrue(DiveInputLimits.weightKg.contains(12))
        XCTAssertFalse(DiveInputLimits.weightKg.contains(12.5))
        XCTAssertFalse(DiveInputLimits.weightKg.contains(-1))
        XCTAssertTrue(DiveInputLimits.visibilityMeters.contains(80))
        XCTAssertFalse(DiveInputLimits.visibilityMeters.contains(81))
        XCTAssertFalse(DiveInputLimits.cylinderPressureBar.contains(351))
        XCTAssertTrue(DiveInputLimits.waterTemperatureCelsius.contains(-2))
        XCTAssertFalse(DiveInputLimits.waterTemperatureCelsius.contains(41))
        XCTAssertTrue(DiveInputLimits.airTemperatureCelsius.contains(-50))
        XCTAssertFalse(DiveInputLimits.secondsField.contains(60))
    }

    func testTotalSecondsAndOverflow() {
        XCTAssertEqual(DiveInputLimits.totalSeconds(minutes: 0, seconds: 45), 45)
        XCTAssertEqual(DiveInputLimits.totalSeconds(minutes: 1, seconds: 0), 60)
        XCTAssertNil(DiveInputLimits.totalSeconds(minutes: Int.max / 10, seconds: 0), "分 × 60 溢位")
        XCTAssertNil(DiveInputLimits.totalSeconds(minutes: Int.max / 60, seconds: Int.max), "加秒溢位")
    }

    func testEndPressureExceedsStart() {
        XCTAssertTrue(DiveInputLimits.endPressureExceedsStart(start: 200, end: 210))
        XCTAssertFalse(DiveInputLimits.endPressureExceedsStart(start: 200, end: 200))
        XCTAssertFalse(DiveInputLimits.endPressureExceedsStart(start: nil, end: 210), "只填一個不判斷")
    }

    // MARK: 往後推的提醒（PM 2026-12-14：匯入／留空沒空號可插 ⇒ 往後推＋跳訊息提醒）

    /// 存進記憶體資料庫的紀錄（`persistentModelID` 才是真的識別碼；匯入前後各 fetch 一次，比照正式路徑）。
    private func storedDives(_ specs: [(Int, Int?)]) throws -> (ModelContext, [DiveLog]) {
        let container = try ModelContainer(for: DiveLog.self,
                                           configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let context = ModelContext(container)
        let dives = specs.map { dive($0.0, $0.1) }
        dives.forEach(context.insert)
        try context.save()
        retainedContainers.append(container)
        return (context, dives)
    }
    private var retainedContainers: [ModelContainer] = []

    /// 沒空號：既有 #10（day10）#11（day41）#12（day50）、#20（day60）；匯入 day15 ⇒ #11，原 #11、#12 往後推 ⇒ 提醒「原本 #11 與之後」（#20 在空號後不動）。
    func testImportWithoutGapReportsShiftedExistingDives() throws {
        let (context, _) = try storedDives([(10, 10), (41, 11), (50, 12), (60, 20)])
        let snapshot = DiveNumbering.numberSnapshot(of: DiveNumbering.allDives(in: context))
        context.insert(dive(15))
        try context.save()
        let after = DiveNumbering.allDives(in: context)
        DiveNumbering.assignMissing(in: after, autoAssign: true)
        XCTAssertEqual(numbers(after), [10, 11, 12, 13, 20])
        XCTAssertEqual(DiveNumbering.firstShiftedNumber(since: snapshot, in: DiveNumbering.allDives(in: context)), 11)
    }

    /// 有空號：既有 #10（day10）、#12（day41）；匯入 day15 ⇒ 直接插 #11，沒有既有紀錄被推 ⇒ 不提醒（nil）。
    func testImportIntoGapReportsNothing() throws {
        let (context, _) = try storedDives([(10, 10), (41, 12)])
        let snapshot = DiveNumbering.numberSnapshot(of: DiveNumbering.allDives(in: context))
        context.insert(dive(15))
        let after = DiveNumbering.allDives(in: context)
        DiveNumbering.assignMissing(in: after, autoAssign: true)
        XCTAssertEqual(numbers(after), [10, 11, 12])
        XCTAssertNil(DiveNumbering.firstShiftedNumber(since: snapshot, in: after))
    }

    /// 最新日期的匯入（最大號＋1）不推任何人 ⇒ nil；改成自由潛水而清掉編號的不算「往後推」。
    func testNewestImportAndClearedNumbersAreNotCountedAsShift() throws {
        let (context, dives) = try storedDives([(10, 1), (20, 2)])
        let snapshot = DiveNumbering.numberSnapshot(of: DiveNumbering.allDives(in: context))
        dives[0].diveModeValue = .free
        context.insert(dive(30))
        let after = DiveNumbering.allDives(in: context)
        DiveNumbering.assignMissing(in: after, autoAssign: true)
        XCTAssertNil(dives[0].diveNumber)
        XCTAssertNil(DiveNumbering.firstShiftedNumber(since: snapshot, in: after))
    }

    /// (a) 升級：全部沒有編號 ⇒ 依時間編 1…N（不照陣列順序）。
    func testUpgradeNumbersChronologicallyFromOne() {
        let dives = [dive(3), dive(1), dive(2)]
        XCTAssertEqual(DiveNumbering.assignMissing(in: dives, autoAssign: true), 3)
        XCTAssertEqual(numbers(dives), [1, 2, 3])
    }

    /// 新紀錄依時間位置編號（PM 2026-12-13 修正 (b)）：補登較早的潛水 ⇒ 前一筆＋1，後面撞號的往後推。
    /// PM 逐字例：既有 #10（1/10）、#11（2/10），補 1/15 ⇒ #11，原 2/10 的 #11 ⇒ #12，連號依序推到空號為止。
    func testPMExampleOlderNewDiveTakesPositionAndPushesLater() {
        let dives = [dive(10, 10), dive(41, 11), dive(50, 12), dive(60, 20), dive(15)]
        XCTAssertEqual(DiveNumbering.suggestedNumber(at: dives[4].dateTime, in: dives), 11)
        DiveNumbering.assignMissing(in: dives, autoAssign: true)
        XCTAssertEqual(numbers(dives), [10, 11, 12, 13, 20])
        XCTAssertEqual(dives[4].diveNumber, 11)
    }

    /// 最新的一筆 ⇒ 結果同最大編號＋1。
    func testNewestDiveGetsMaxPlusOne() {
        let dives = [dive(1, 1), dive(2, 5), dive(9)]
        XCTAssertEqual(DiveNumbering.suggestedNumber(at: dives[2].dateTime, in: dives), 6)
        DiveNumbering.assignMissing(in: dives, autoAssign: true)
        XCTAssertEqual(dives[2].diveNumber, 6)
    }

    /// 匯入批次：多筆新紀錄各自依時間位置編號，跟既有紀錄交錯也維持「編號小＝時間早」。
    func testImportBatchInterleavedKeepsOrder() {
        let dives = [dive(1, 10), dive(5, 11), dive(9), dive(3), dive(7)]
        DiveNumbering.assignMissing(in: dives, autoAssign: true)
        XCTAssertEqual(numbers(dives), [10, 11, 12, 13, 14])
        XCTAssertEqual(dives[3].diveNumber, 11, "day 3 插在 #10 之後")
        XCTAssertEqual(dives[1].diveNumber, 12, "原 #11（day 5）被往後推")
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

    /// Q3 可跳號：前後之間有空號時可以只改這筆。原編號之後就是空號（#2 之後是 #10）⇒
    /// 「後續依序變動」也不會動到 #10（PM 2026-12-13：空號之後不動），兩個選項結果相同，不用問。
    func testOnlyThisAllowedInsideGap() {
        let dives = [dive(1, 1), dive(2, 2), dive(3, 10)]
        XCTAssertEqual(DiveNumbering.allowedOptions(newNumber: 5, for: dives[1], in: dives), [.onlyThis])
        DiveNumbering.apply(newNumber: 5, to: dives[1], in: dives, option: .onlyThis)
        XCTAssertEqual(dives.map(\.diveNumber), [1, 5, 10])
    }

    /// PM 2026-12-13 真機回報：#58 改 #59 ⇒ #59、#60 往後推一號，空號之後的 #65、#72 不動。
    func testPMReport58To59StopsAtGap() {
        let dives = [dive(1, 57), dive(2, 58), dive(3, 59), dive(4, 60), dive(5, 65), dive(6, 72)]
        XCTAssertEqual(DiveNumbering.allowedOptions(newNumber: 59, for: dives[1], in: dives), [.shiftFollowing])
        DiveNumbering.apply(newNumber: 59, to: dives[1], in: dives, option: .shiftFollowing)
        XCTAssertEqual(dives.map(\.diveNumber), [57, 59, 60, 61, 65, 72])
    }

    /// PM 2026-12-14「編輯也一樣擋下」：#19、這筆 #20、空號 #21、#22，改成 #22 ⇒ 提示 #21；改成 #23 ⇒ 不能大於後一筆
    /// （修正前 #23 能存，結果 19、23、24、25）。#19、這筆 #20、#21 連號改 #21 ⇒ 照舊往後推（同 #58→#59）。
    func testEditEqualToNextWithGapIsBlocked() {
        let gap = [dive(1, 19), dive(5, 20), dive(10, 22), dive(11, 23)]
        XCTAssertEqual(DiveNumbering.checkEditNumber(22, for: gap[1], in: gap), .gapBeforeNext(free: 21, next: 22))
        XCTAssertEqual(DiveNumbering.checkEditNumber(23, for: gap[1], in: gap), .aboveNext(22))
        XCTAssertEqual(DiveNumbering.checkEditNumber(21, for: gap[1], in: gap), .ok, "沒撞到下一筆 ⇒ 不歸這條管")
        let consecutive = [dive(1, 19), dive(5, 20), dive(10, 21)]
        XCTAssertEqual(DiveNumbering.checkEditNumber(21, for: consecutive[1], in: consecutive), .ok)
    }

    /// PM 2026-12-14 問題 1：#18、空號 #19、這筆 #20、#21、#22 連號，改 #21 往後推 ⇒ 不擋（修正前被擋、提示 #19）；
    /// 改大（#25）也照 12-12「後續依序變動」整串加同一差值。
    func testEditRaiseWithRunIgnoresGapBelow() {
        let dives = [dive(1, 18), dive(5, 20), dive(10, 21), dive(11, 22)]
        XCTAssertEqual(DiveNumbering.checkEditNumber(21, for: dives[1], in: dives), .ok)
        XCTAssertEqual(DiveNumbering.checkEditNumber(25, for: dives[1], in: dives), .ok)
        XCTAssertEqual(DiveNumbering.allowedOptions(newNumber: 21, for: dives[1], in: dives), [.shiftFollowing])
        DiveNumbering.apply(newNumber: 21, to: dives[1], in: dives, option: .shiftFollowing)
        XCTAssertEqual(numbers(dives), [18, 21, 22, 23])
    }

    /// 開發工具「檢查編號順序」：順序顛倒與重號都列出，正常資料回空。
    func testOrderViolationsFindsInversionsAndDuplicates() {
        XCTAssertTrue(DiveNumbering.orderViolations(in: [dive(1, 1), dive(2, 2), dive(3, 5)]).isEmpty)
        let found = DiveNumbering.orderViolations(in: [dive(1, 1), dive(2, 3), dive(3, 2), dive(4, 2), dive(5, 9, mode: .free)])
        XCTAssertEqual(found.map(\.earlierNumber), [3, 2])
        XCTAssertEqual(found.map(\.laterNumber), [2, 2])
    }

    /// 存檔後的時間位置（同編輯頁 `positionProbe`）。
    private func probe(_ day: Int) -> DiveLog { dive(day) }

    /// A（PM 2026-12-14）：只改日期，#20 移到 #21 之後 ⇒ 擋下（「會排在 #21 之後」）；移到 #19 之前 ⇒ 擋下（「排在 #19 之前」）；
    /// 移到 #19、#21 之間別的日期 ⇒ 可存、編號不變。
    func testEditDateOnlyOutOfOrderIsBlocked() {
        let dives = [dive(1, 19), dive(5, 20), dive(10, 21)]
        let others = [dives[0], dives[2]]
        XCTAssertEqual(DiveNumbering.checkNewNumber(20, for: probe(12), existing: others), .notAbovePrevious(21))
        XCTAssertEqual(DiveNumbering.checkNewNumber(20, for: probe(0), existing: others), .aboveNext(19))
        XCTAssertEqual(DiveNumbering.checkNewNumber(20, for: probe(7), existing: others), .ok)
    }

    /// B：同時改日期和編號 ⇒ 用**新日期**的位置檢查與插入。#20 移到 day12 改 #22 ⇒ 合法，結果 19、21、22（原 #20 留空號）；
    /// 用舊位置檢查會誤判（舊位置下 #22 > 下一筆 #21）。
    func testEditDateAndNumberUsesNewPosition() {
        let dives = [dive(1, 19), dive(5, 20), dive(10, 21)]
        let others = [dives[0], dives[2]]
        XCTAssertEqual(DiveNumbering.checkNewNumber(22, for: probe(12), existing: others), .ok)
        dives[1].dateTime = probe(12).dateTime
        DiveNumbering.insert(number: 22, for: dives[1], existing: dives)
        XCTAssertEqual(numbers(dives), [19, 21, 22])
    }

    /// C：自由潛水改回水肺同時填號 ⇒ 比照新增檢查（原本完全不檢查，可能重號）。
    /// 19（day1）、這筆（day5，原自由潛水）、21（day10）：填 #21 ⇒ 提示空號 #20；填 #19 ⇒ 擋下；填 #20 ⇒ 合法。
    func testFreediveBackToScubaWithNumberIsChecked() {
        let others = [dive(1, 19), dive(10, 21)]
        XCTAssertEqual(DiveNumbering.checkNewNumber(21, for: probe(5), existing: others), .gapBeforeNext(free: 20, next: 21))
        XCTAssertEqual(DiveNumbering.checkNewNumber(19, for: probe(5), existing: others), .notAbovePrevious(19))
        XCTAssertEqual(DiveNumbering.checkNewNumber(20, for: probe(5), existing: others), .ok)
    }

    /// 改大跨過空號：連號 +4 後撞到空號後面的編號 ⇒ 比照新增往後推，遇到空號就停。
    func testRaiseThroughGapRipplesUntilNextGap() {
        let dives = [dive(1, 58), dive(2, 59), dive(3, 60), dive(4, 63), dive(5, 64), dive(6, 70)]
        DiveNumbering.apply(newNumber: 62, to: dives[0], in: dives, option: .shiftFollowing)
        XCTAssertEqual(dives.map(\.diveNumber), [62, 63, 64, 65, 66, 70])
    }

    /// 改小、後面緊接連號 ⇒ 兩個選項都問；「後續依序變動」只帶動連號，空號之後不動。
    func testShiftDownMovesOnlyConsecutiveRun() {
        let dives = [dive(1, 25), dive(2, 30), dive(3, 31), dive(4, 32), dive(5, 40)]
        XCTAssertEqual(DiveNumbering.allowedOptions(newNumber: 26, for: dives[1], in: dives), [.onlyThis, .shiftFollowing])
        DiveNumbering.apply(newNumber: 26, to: dives[1], in: dives, option: .shiftFollowing)
        XCTAssertEqual(dives.map(\.diveNumber), [25, 26, 27, 28, 40])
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

    /// 改小（負差值）：緊接的連號一起平移。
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
        XCTAssertEqual(DiveNumbering.checkNewNumber(30, for: dive(5), existing: dives), .gapBeforeNext(free: 25, next: 30),
                       "撞下一筆但前面有空號（25–29）⇒ 擋下提示空號（PM 2026-12-14；原為往後推）")
    }

    /// PM 2026-12-14 例：#19、空號、#21，中間日期新增填 #21 ⇒ 擋下、提示 #20；填 #20 合法。
    /// 前後連號（#19、#20）時填 #20 仍是撞號往後推（PM 2026-12-13）。
    func testPMExampleEqualToNextWithGapIsRejected() {
        let gap = [dive(1, 19), dive(10, 21)]
        XCTAssertEqual(DiveNumbering.checkNewNumber(21, for: dive(5), existing: gap), .gapBeforeNext(free: 20, next: 21))
        XCTAssertEqual(DiveNumbering.checkNewNumber(20, for: dive(5), existing: gap), .ok)
        let consecutive = [dive(1, 19), dive(10, 20)]
        XCTAssertEqual(DiveNumbering.checkNewNumber(20, for: dive(5), existing: consecutive), .ok, "沒空號 ⇒ 撞號往後推")
    }

    /// PM 2026-12-13：「序號小一定要比序號大的時間早，否則無法存檔」⇒ 新增填的編號 > 下一筆（依時間）擋下。
    func testNewDiveNumberAboveNextIsRejected() {
        let dives = [dive(1, 10), dive(10, 11)]
        XCTAssertEqual(DiveNumbering.checkNewNumber(12, for: dive(5), existing: dives), .aboveNext(11))
        XCTAssertEqual(DiveNumbering.checkNewNumber(20, for: dive(5), existing: dives), .aboveNext(11))
        XCTAssertEqual(DiveNumbering.checkNewNumber(11, for: dive(5), existing: dives), .ok, "等於下一筆＝撞號，往後推")
        XCTAssertEqual(DiveNumbering.checkNewNumber(99, for: dive(20), existing: dives), .ok, "最晚的一筆沒有下一筆")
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
