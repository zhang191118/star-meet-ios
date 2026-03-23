import XCTest
@testable import StarMeet

final class APITests: XCTestCase {

    // MARK: - API Error Tests
    
    func testAPIErrorDescription() {
        let networkError = APIError.networkError(NSError(domain: "test", code: -1))
        XCTAssertNotNil(networkError.localizedDescription)
        
        let decodingError = APIError.decodingError(NSError(domain: "test", code: -1))
        XCTAssertNotNil(decodingError.localizedDescription)
        
        let serverError = APIError.serverError(code: 500, message: "Server Error")
        XCTAssertEqual(serverError.localizedDescription, "Server Error")
        
        let unauthorizedError = APIError.unauthorized
        XCTAssertEqual(unauthorizedError.localizedDescription, "请重新登录")
        
        let notFoundError = APIError.notFound
        XCTAssertEqual(notFoundError.localizedDescription, "请求的资源不存在")
    }
    
    // MARK: - Empty Response Tests
    
    func testEmptyResponse() {
        let response = EmptyResponse(code: 200, message: "success")
        XCTAssertEqual(response.code, 200)
        XCTAssertEqual(response.message, "success")
    }
    
    // MARK: - Paginated Response Tests
    
    func testPaginatedResponse() {
        let characters = [
            AICharacter(character_id: "1", user_id: "u1", name: "角色1"),
            AICharacter(character_id: "2", user_id: "u1", name: "角色2")
        ]
        
        let response = PaginatedResponse(
            code: 200,
            message: "success",
            data: PaginatedData(list: characters, total: 2, page: 1, pageSize: 10)
        )
        
        XCTAssertEqual(response.list.count, 2)
        XCTAssertEqual(response.total, 2)
        XCTAssertEqual(response.page, 1)
    }
}
