import SwiftUI
import TVBoxShowDetail

/// Says why the show didn't load and offers to try again.
struct ShowLoadFailure: View {
    let model: ShowDetailModel

    var body: some View {
        LoadFailureView(title: "Couldn't Load This Show", message: model.loadError, retryID: AccessibilityID.ShowDetail.retry) {
            await model.load()
        }
    }
}

#Preview {
    ShowLoadFailure(model: PreviewSamples.showDetail())
}
