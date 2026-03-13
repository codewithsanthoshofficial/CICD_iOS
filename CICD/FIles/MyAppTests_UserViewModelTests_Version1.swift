//May be move to Test Folder
import XCTest
@testable import MyApp

final class UserViewModelTests: XCTestCase {
    
    var sut: UserViewModel!
    var mockRepository: MockUserRepository!
    
    override func setUp() {
        super.setUp()
        mockRepository = MockUserRepository()
        sut = UserViewModel(repository: mockRepository)
    }
    
    override func tearDown() {
        sut = nil
        mockRepository = nil
        super.tearDown()
    }
    
    func testFetchUsersSuccess() async {
        // Arrange
        let expectedUsers = [User(id: 1, name: "John")]
        mockRepository.mockUsers = expectedUsers
        
        // Act
        await sut.fetchUsers()
        
        // Assert
        XCTAssertEqual(sut.users, expectedUsers)
        XCTAssertNil(sut.error)
    }
    
    func testFetchUsersFailure() async {
        // Arrange
        mockRepository.mockError = NetworkError.serverError(statusCode: 500)
        
        // Act
        await sut.fetchUsers()
        
        // Assert
        XCTAssertTrue(sut.users.isEmpty)
        XCTAssertNotNil(sut.error)
    }
    
    func testPerformanceExample() {
        measure {
            // Put code to measure here
        }
    }
}
