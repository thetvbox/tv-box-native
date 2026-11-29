import Testing
import TVBoxData

struct ServiceNameTests {
    @Test func renamedServicesShowTheirCurrentNames() {
        #expect(ServiceName.display("Apple TV+") == "Apple TV")
        #expect(ServiceName.display("Max") == "HBO Max")
        #expect(ServiceName.display("Netflix") == "Netflix")
    }
}
