import Foundation
import Testing
import TVBoxData

struct LocalGregorianTests {
    @Test func yearsCountTheGregorianWayWhereTheMemberIs() {
        let calendar = Calendar.localGregorian

        #expect(calendar.identifier == .gregorian)
        #expect(calendar.timeZone.identifier == TimeZone.autoupdatingCurrent.identifier)
    }
}
