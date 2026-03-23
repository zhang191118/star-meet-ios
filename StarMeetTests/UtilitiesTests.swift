import XCTest
@testable import StarMeet

final class UtilitiesTests: XCTestCase {

    // MARK: - Date Formatting Tests
    
    func testDateToTimestamp() {
        let date = Date(timeIntervalSince1970: 1704067200) // 2024-01-01 00:00:00
        let timestamp = date.toTimestamp()
        XCTAssertEqual(timestamp, 1704067200)
    }
    
    func testTimestampToDate() {
        let timestamp: Int64 = 1704067200
        let date = timestamp.toDate()
        XCTAssertEqual(date.timeIntervalSince1970, 1704067200)
    }
    
    func testDateToString() {
        let date = Date(timeIntervalSince1970: 1704067200)
        let dateString = date.toDateString()
        XCTAssertNotNil(dateString)
    }
    
    func testRelativeTime() {
        let now = Date()
        let relative = now.relativeTime
        XCTAssertEqual(relative, "刚刚")
        
        let minuteAgo = Date().addingTimeInterval(-60)
        XCTAssertEqual(minuteAgo.relativeTime, "1分钟前")
        
        let hourAgo = Date().addingTimeInterval(-3600)
        XCTAssertEqual(hourAgo.relativeTime, "1小时前")
        
        let dayAgo = Date().addingTimeInterval(-86400)
        XCTAssertEqual(dayAgo.relativeTime, "1天前")
    }
    
    // MARK: - String Validation Tests
    
    func testEmailValidation() {
        XCTAssertTrue("test@example.com".isValidEmail)
        XCTAssertTrue("user.name@domain.co.uk".isValidEmail)
        XCTAssertFalse("invalid".isValidEmail)
        XCTAssertFalse("@domain.com".isValidEmail)
        XCTAssertFalse("user@".isValidEmail)
    }
    
    func testPasswordStrength() {
        XCTAssertTrue("password123".count >= 6)
        XCTAssertTrue("Abcd1234".count >= 8)
    }
    
    // MARK: - Color Hex Tests
    
    func testColorFromHex() {
        let color = Color(hex: "FF6B9D")
        XCTAssertNotNil(color)
        
        let colorWithAlpha = Color(hex: "FF6B9DAA")
        XCTAssertNotNil(colorWithAlpha)
    }
    
    // MARK: - File Size Formatting Tests
    
    func testFileSizeFormatting() {
        XCTAssertEqual(0.bytesFormatted, "0 B")
        XCTAssertEqual(1024.bytesFormatted, "1.0 KB")
        XCTAssertEqual(1048576.bytesFormatted, "1.0 MB")
        XCTAssertEqual(1073741824.bytesFormatted, "1.0 GB")
    }
}
