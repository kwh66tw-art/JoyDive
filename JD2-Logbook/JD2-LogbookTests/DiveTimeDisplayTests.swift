// DiveTimeDisplayTests.swift — JD2-LogbookTests
// 自由潛水時間「分＋秒」顯示（PM 2026-12-19：寫法「1min30s／45s」，秒補零兩位）。

import XCTest
@testable import JoyDive_

final class DiveTimeDisplayTests: XCTestCase {

    func testMinutesSecondsText() {
        XCTAssertEqual(DiveTimeDisplay.minutesSecondsText(45), "45s", "不滿 1 分省略 0min")
        XCTAssertEqual(DiveTimeDisplay.minutesSecondsText(59), "59s")
        XCTAssertEqual(DiveTimeDisplay.minutesSecondsText(60), "1min00s")
        XCTAssertEqual(DiveTimeDisplay.minutesSecondsText(90), "1min30s")
        XCTAssertEqual(DiveTimeDisplay.minutesSecondsText(125), "2min05s", "秒補零兩位")
        XCTAssertEqual(DiveTimeDisplay.minutesSecondsText(0), "0s")
        XCTAssertEqual(DiveTimeDisplay.minutesSecondsText(-5), "0s")
    }

    func testSpokenTextEnglishUsesFullWordsAndPlurals() {
        let en = Locale(identifier: "en")
        XCTAssertEqual(DiveTimeDisplay.spokenText(45, locale: en), "45 seconds")
        XCTAssertEqual(DiveTimeDisplay.spokenText(90, locale: en), "1 minute, 30 seconds")
        XCTAssertEqual(DiveTimeDisplay.spokenText(61, locale: en), "1 minute, 1 second")
        XCTAssertEqual(DiveTimeDisplay.spokenText(120, locale: en), "2 minutes")
    }

    func testSpokenTextGreek() {
        let el = Locale(identifier: "el")
        XCTAssertEqual(DiveTimeDisplay.spokenText(45, locale: el), "45 δευτερόλεπτα")
        XCTAssertEqual(DiveTimeDisplay.spokenText(90, locale: el), "1 λεπτό, 30 δευτερόλεπτα")
    }
}
