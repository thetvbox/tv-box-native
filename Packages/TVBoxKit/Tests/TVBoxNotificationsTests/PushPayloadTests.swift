import Foundation
import Testing
import TVBoxData
import TVBoxNotifications

struct PushPayloadTests {
    private let userInfo: [AnyHashable: Any] = ["show_id": 95_396, "show_name": "Severance", "poster_path": "/sev.jpg", "actor": "ada"]

    @Test func aPushNamesItsShowAndWhoSentIt() {
        let payload = NotificationPayload(userInfo: userInfo)

        #expect(payload.show == ShowRef(id: 95_396, name: "Severance", posterPath: "/sev.jpg"))
        #expect(payload.actor == "ada")
        #expect(NotificationPayload(userInfo: [:]).show == nil)
    }

    @Test func aPayloadWrittenForATestReadsBackAsTheServerWouldSendIt() {
        let show = ShowRef(id: 95_396, name: "Severance", posterPath: nil)

        let payload = NotificationPayload(userInfo: NotificationPayload.userInfo(show: show, actor: "grace"))

        #expect(payload.show == show)
        #expect(payload.actor == "grace")
    }

    @Test func aFollowRequestOpensTheRequestsAndAnyFollowNewsReadsThemAgain() {
        let request = NotificationPayload(userInfo: NotificationPayload.followRequestUserInfo(actor: "linus"))
        #expect(request.isFollowRequest)
        #expect(request.isAboutFollowing)
        #expect(request.actor == "linus")

        let accepted = NotificationPayload(userInfo: ["type": "follow_accepted", "actor": "linus"])
        #expect(!accepted.isFollowRequest)
        #expect(accepted.isAboutFollowing)
        #expect(!NotificationPayload(userInfo: userInfo).isAboutFollowing)
    }

    @Test func anAlertThisPhoneSetOpensHomeOnItsShowIfItHasOne() {
        let show = ShowRef(id: 95_396, name: "Severance", posterPath: "/sev.jpg")

        let about = NotificationPayload(userInfo: NotificationPayload.newEpisodeUserInfo(show: show))
        #expect(about.opensHome)
        #expect(about.show == show)
        let several = NotificationPayload(userInfo: NotificationPayload.newEpisodeUserInfo(show: nil))
        #expect(several.opensHome)
        #expect(several.show == nil)
        #expect(!NotificationPayload(userInfo: userInfo).opensHome)
    }

    @Test func eachKindOfPushOffersItsButtons() {
        let categories = PushCategory.all

        let buttons = Dictionary(categories.map { ($0.identifier, $0.actions.map(\.identifier)) }) { first, _ in first }
        #expect(buttons == [
            PushCategory.follow: [PushCategory.Action.followBack],
            PushCategory.followRequest: [PushCategory.Action.accept, PushCategory.Action.decline],
            PushCategory.person: [],
            PushCategory.show: [PushCategory.Action.addToWatchlist]
        ])
    }

    @Test func aPosterIsFoundInThePayloadAndAttachedFromItsDownload() throws {
        #expect(PosterAttachment.url(from: userInfo)?.absoluteString.hasSuffix("/w500/sev.jpg") == true)
        #expect(PosterAttachment.url(from: [:]) == nil)
        let download = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try Data([0xFF, 0xD8, 0xFF]).write(to: download)

        _ = PosterAttachment.attachment(from: download)

        #expect(!FileManager.default.fileExists(atPath: download.path(percentEncoded: false)))
        #expect(PosterAttachment.attachment(from: download) == nil)
    }
}
