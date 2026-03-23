import XCTest
@testable import StarMeet

final class ModelsTests: XCTestCase {

    // MARK: - User Model Tests

    func testUserModel() throws {
        let user = User(
            user_id: "test123",
            phone: "13812345678",
            nickname: "测试用户"
        )

        XCTAssertEqual(user.user_id, "test123")
        XCTAssertEqual(user.phone, "13812345678")
        XCTAssertEqual(user.nickname, "测试用户")
    }

    func testUserModelId() throws {
        let user = User(user_id: "test456")
        XCTAssertEqual(user.id, "test456")
    }

    // MARK: - AICharacter Model Tests

    func testCharacterModel() throws {
        let character = AICharacter(
            character_id: "char001",
            user_id: "user001",
            name: "小美",
            gender: "female",
            age: 22,
            personality: ["温柔", "可爱"],
            relationship: "恋人",
            interaction_style: "撒娇型"
        )

        XCTAssertEqual(character.character_id, "char001")
        XCTAssertEqual(character.name, "小美")
        XCTAssertEqual(character.gender, "female")
        XCTAssertEqual(character.age, 22)
    }

    func testCharacterModelId() throws {
        let character = AICharacter(character_id: "char999", user_id: "user001", name: "测试")
        XCTAssertEqual(character.id, "char999")
    }
}
