
import Testing
@testable import BasicsForBeginners

struct BasicsForBeginnersTests {

    @Test func testApiClientGet() async throws {
        let sut = await ApiClient()
        
        let res = await sut.get("api/names", [String].self)
        
        #expect(res.isSuccessful)
    }
}
