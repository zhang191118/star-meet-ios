import XCTest
@testable import StarMeet

final class ViewModelTests: XCTestCase {

    // MARK: - ChatViewModel Tests
    
    func testChatViewModelInitialization() {
        let viewModel = ChatViewModel()
        
        XCTAssertNotNil(viewModel)
        XCTAssertNil(viewModel.currentCharacterID)
        XCTAssertTrue(viewModel.messages.isEmpty)
    }
    
    func testChatViewModelStates() {
        let viewModel = ChatViewModel()
        
        XCTAssertFalse(viewModel.isLoading)
        XCTAssertFalse(viewModel.isStreaming)
    }
    
    // MARK: - Message Tests
    
    func testMessageModel() {
        let message = Message(
            message_id: "msg001",
            session_id: "session001",
            character_id: "char001",
            user_id: "user001",
            role: "user",
            content: "你好",
            message_type: "text"
        )
        
        XCTAssertEqual(message.message_id, "msg001")
        XCTAssertEqual(message.content, "你好")
        XCTAssertEqual(message.role, "user")
        XCTAssertEqual(message.message_type, "text")
    }
    
    func testMessageModelDefaults() {
        let message = Message(
            message_id: "msg001",
            session_id: "s001",
            character_id: "c001",
            user_id: "u001",
            role: "user",
            content: "test"
        )
        
        XCTAssertNil(message.user_emotion)
        XCTAssertNil(message.reply_emotion)
        XCTAssertNil(message.voice_url)
    }
    
    // MARK: - Session Tests
    
    func testSessionModel() {
        let session = Session(
            session_id: "session001",
            character_id: "char001",
            user_id: "user001",
            last_message: "最后一条消息",
            last_message_time: Date().timeIntervalSince1970
        )
        
        XCTAssertEqual(session.session_id, "session001")
        XCTAssertEqual(session.last_message, "最后一条消息")
    }
}
