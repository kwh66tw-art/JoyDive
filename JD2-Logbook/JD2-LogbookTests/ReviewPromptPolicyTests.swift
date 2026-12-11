// ReviewPromptPolicyTests.swift — JD2-LogbookTests
// v1.5（PM 2026-12-12）：系統評分邀請的觸發判斷（`ReviewPromptPolicy`）。
// 只驗證「何時提出請求」；系統是否真的顯示由 Apple 決定，不在可測範圍。

import XCTest
import SwiftData
@testable import JoyDive_

@MainActor
final class ReviewPromptPolicyTests: XCTestCase {

    // MARK: - 純判斷

    func testImportWithNewDivesRequests() {
        XCTAssertTrue(ReviewPromptPolicy.shouldRequest(trigger: .importFinished(newDives: 1),
                                                       currentVersion: "1.5", lastPromptedVersion: nil))
    }

    func testImportWithOnlyDuplicatesDoesNotRequest() {
        XCTAssertFalse(ReviewPromptPolicy.shouldRequest(trigger: .importFinished(newDives: 0),
                                                        currentVersion: "1.5", lastPromptedVersion: nil))
    }

    func testManualThresholdBoundary() {
        // 門檻 3：2 筆不問、3 筆問、4 筆（同版本尚未問過）也問
        XCTAssertFalse(ReviewPromptPolicy.shouldRequest(trigger: .manualDiveCreated(totalManualDives: 2),
                                                        currentVersion: "1.5", lastPromptedVersion: nil))
        XCTAssertTrue(ReviewPromptPolicy.shouldRequest(trigger: .manualDiveCreated(totalManualDives: 3),
                                                       currentVersion: "1.5", lastPromptedVersion: nil))
        XCTAssertTrue(ReviewPromptPolicy.shouldRequest(trigger: .manualDiveCreated(totalManualDives: 4),
                                                       currentVersion: "1.5", lastPromptedVersion: nil))
    }

    func testSameVersionNeverAsksTwice() {
        XCTAssertFalse(ReviewPromptPolicy.shouldRequest(trigger: .importFinished(newDives: 5),
                                                        currentVersion: "1.5", lastPromptedVersion: "1.5"))
        XCTAssertTrue(ReviewPromptPolicy.shouldRequest(trigger: .importFinished(newDives: 5),
                                                       currentVersion: "1.6", lastPromptedVersion: "1.5"))
    }

    // MARK: - consume：記錄版本，第二次回 false

    func testConsumeRecordsVersionAndBlocksSecondCall() throws {
        let suite = "ReviewPromptPolicyTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }

        XCTAssertTrue(ReviewPromptPolicy.consume(.importFinished(newDives: 2), defaults: defaults))
        XCTAssertNotNil(defaults.string(forKey: ReviewPromptPolicy.lastPromptedVersionKey))
        XCTAssertFalse(ReviewPromptPolicy.consume(.manualDiveCreated(totalManualDives: 10), defaults: defaults))
    }

    func testConsumeDoesNotRecordWhenNotRequested() throws {
        let suite = "ReviewPromptPolicyTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }

        XCTAssertFalse(ReviewPromptPolicy.consume(.manualDiveCreated(totalManualDives: 1), defaults: defaults))
        XCTAssertNil(defaults.string(forKey: ReviewPromptPolicy.lastPromptedVersionKey))
    }

    // MARK: - 編輯頁的計數方式：insert 後、save 前，剛新增的那筆要算進去

    func testManualCountIncludesJustInsertedUnsavedDive() throws {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: DiveLog.self, configurations: config)
        let context = container.mainContext
        let descriptor = FetchDescriptor<DiveLog>(predicate: #Predicate { $0.sourceFormat == "manual" })

        for i in 0..<2 {
            let dive = DiveLog(dateTime: Date(timeIntervalSince1970: Double(1_700_000_000 + i * 10_000)),
                               location: "Manual \(i)", maxDepth: 18, diveTimeSeconds: 2400)
            dive.sourceFormat = "manual"
            context.insert(dive)
        }
        try context.save()
        let imported = DiveLog(dateTime: Date(timeIntervalSince1970: 1_700_100_000),
                               location: "Imported", maxDepth: 20, diveTimeSeconds: 2000)
        imported.sourceFormat = "uddf"
        context.insert(imported)
        try context.save()

        // 第 3 筆手動：只 insert、不 save（與 `DiveLogEditSheet.save()` 呼叫時機相同）
        let third = DiveLog(dateTime: Date(timeIntervalSince1970: 1_700_200_000),
                            location: "Manual 3", maxDepth: 15, diveTimeSeconds: 1800)
        third.sourceFormat = "manual"
        context.insert(third)

        XCTAssertEqual(try context.fetchCount(descriptor), 3, "未存檔的新紀錄必須算進去，否則第 3 筆不會觸發")
    }
}
