import XCTest
@testable import StarMeet

final class StarMeetTests: XCTestCase {

    // MARK: - AppConfig Tests

    func testAppConfigAPI() throws {
        #if DEBUG
        XCTAssertEqual(AppConfig.API.baseURL, "http://127.0.0.1:8080")
        #else
        XCTAssertEqual(AppConfig.API.baseURL, "https://api.starmeet.com")
        #endif
        XCTAssertEqual(AppConfig.API.timeout, 30)
    }

    func testAppConfigTheme() throws {
        XCTAssertEqual(AppConfig.Theme.cornerRadius, 16)
        XCTAssertEqual(AppConfig.Theme.smallCornerRadius, 8)
    }

    func testAppConfigAffection() throws {
        XCTAssertEqual(AppConfig.Affection.messageBonus, 1)
        XCTAssertEqual(AppConfig.Affection.dailyBonus, 10)
        XCTAssertEqual(AppConfig.Affection.maxLevel, 100)
    }

    // MARK: - String Extension Tests

    func testStringExtensions() throws {
        XCTAssertTrue("".isEmpty)
        XCTAssertFalse("test".isEmpty)
        XCTAssertTrue("test".isNotEmpty)
        XCTAssertFalse("".isNotEmpty)
    }

    func testStringTruncation() throws {
        XCTAssertEqual("hello".truncated(to: 10), "hello")
        XCTAssertEqual("hello world".truncated(to: 5), "hello...")
    }

    func testStringValidPhone() throws {
        XCTAssertTrue("13812345678".isValidPhone)
        XCTAssertFalse("1234567890".isValidPhone)
        XCTAssertFalse("abcdefghij".isValidPhone)
    }

    // MARK: - Array Extension Tests

    func testArraySafeSubscript() throws {
        let array = [1, 2, 3]
        XCTAssertEqual(array[safe: 0], 1)
        XCTAssertEqual(array[safe: 5], nil)
        XCTAssertEqual(array[safe: -1], nil)
    }

    // MARK: - Optional Extension Tests

    func testOptionalStringExtensions() throws {
        let nilString: String? = nil
        XCTAssertEqual(nilString.orEmpty, "")
        XCTAssertTrue(nilString.isNilOrEmpty)

        let emptyString: String? = ""
        XCTAssertTrue(emptyString.isNilOrEmpty)

        let valueString: String? = "hello"
        XCTAssertFalse(valueString.isNilOrEmpty)
        XCTAssertEqual(valueString.orEmpty, "hello")
    }

    // MARK: - Date Extension Tests

    func testDateExtensions() throws {
        let now = Date()
        XCTAssertTrue(now.isToday)

        let yesterday = Calendar.current.date(byAdding: .day, value: -1, to: Date())!
        XCTAssertTrue(yesterday.isYesterday)
    }
}
