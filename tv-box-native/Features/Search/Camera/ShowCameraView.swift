import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxImport

/// Search by sight: point the camera at a poster, a billboard, or a TV and its show comes up, ready to open.
struct ShowCameraView: View {
    @State private var model: ShowCameraModel
    @State private var camera: SearchCamera
    @State private var unreadable = false
    @Environment(\.dismiss) private var dismiss
    private let onOpen: (ShowRef) -> Void

    init(model: ShowCameraModel, camera: SearchCamera = SearchCamera(), onOpen: @escaping (ShowRef) -> Void) {
        _model = State(initialValue: model)
        _camera = State(initialValue: camera)
        self.onOpen = onOpen
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if !isAnswered {
                    middle
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .padding(.vertical, Metrics.spacingLarge)
                }
                // An answer has the whole height to grow into at the largest text.
                controls
                    .frame(maxHeight: isAnswered ? .infinity : nil, alignment: .bottom)
            }
            .background { backdrop }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { CloseButton { dismiss() } }
                CameraLightItem(camera: camera, isLooking: model.phase == .looking)
            }
            .toolbarBackgroundVisibility(.hidden, for: .navigationBar)
        }
        .alert("Couldn't Read That Photo", isPresented: $unreadable) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Try another one.")
        }
        .tint(.white)
        .preferredColorScheme(.dark)
        .motionSensitiveAnimation(SearchViewConstants.Camera.settle, value: model.phase)
        .sensoryFeedback(.success, trigger: isFound) { _, found in found }
        .sensoryFeedback(.impact, trigger: model.picture) { _, picture in picture != nil }
        .task {
            await camera.start()
            await model.watch(camera.feed)
        }
        .onDisappear { camera.stop() }
    }

    private func readPhoto(_ picture: Data?) async {
        if let picture { await model.read(picture) } else { unreadable = true }
    }

    /// What the camera sees, held still on the picture being read, darker behind the clock and the controls so they stay readable.
    private var backdrop: some View {
        Color.black
            .overlay {
                if let picture = model.picture {
                    BroughtPicture(data: picture)
                } else if camera.state == .ready {
                    camera.preview
                }
            }
            .overlay {
                LinearGradient(stops: SearchViewConstants.Camera.shading, startPoint: .top, endPoint: .bottom)
            }
            .overlay { Color.black.opacity(isAnswered ? SearchViewConstants.Camera.dimmed : 0) }
            .ignoresSafeArea()
    }

    /// The frame to aim with, or why there's no camera.
    @ViewBuilder private var middle: some View {
        if camera.state == .ready || isReading {
            PosterFrame(isBusy: isReading)
        } else {
            switch camera.state {
            case .denied: CameraOffView()
            case .missing: missing
            case .starting, .ready: Color.clear
            }
        }
    }

    @ViewBuilder private var controls: some View {
        switch model.phase {
        case .looking:
            VStack(spacing: Metrics.spacingLarge) {
                if camera.state == .ready { hint("Point at a poster, or a show on a screen") }
                HStack {
                    CameraPhotosButton(onPick: readPhoto)
                    Spacer()
                    if camera.state == .ready { ShutterButton { Task { await model.capture(camera.feed) } } }
                    Spacer()
                    // As wide as the photo button, so the shutter sits in the middle.
                    Color.clear.frame(width: SearchViewConstants.Camera.sideButtonSize, height: 0)
                }
                .pageMargins()
            }
            .padding(.bottom, Metrics.spacingLarge)
            // Leaves room to see what the camera is pointed at, however large the text.
            .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        case .reading:
            hint("Looking for the show…")
                .padding(.bottom, Metrics.spacingScreenTop)
        case let .found(shows, _):
            FoundShowCard(shows: shows) { show in
                dismiss()
                onOpen(show)
            } onKeepLooking: {
                model.lookAgain()
            }
            .transition(.move(edge: .bottom).combined(with: .opacity))
        case .nothing:
            NothingFoundCard { model.lookAgain() }
                .transition(.move(edge: .bottom).combined(with: .opacity))
        }
    }

    private func hint(_ words: LocalizedStringKey) -> some View {
        Text(words)
            .font(.subheadline.weight(.medium))
            .foregroundStyle(.white)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, Metrics.spacingMedium)
            .padding(.vertical, Metrics.spacingXSmall)
            // Dark rather than glass, as in the Camera app, so it reads over anything the camera sees.
            .background(
                .black.opacity(SearchViewConstants.Camera.hintShade),
                in: .rect(cornerRadius: SearchViewConstants.Camera.cornerRadius, style: .continuous)
            )
            .pageMargins()
    }

    private var missing: some View {
        ContentUnavailableView {
            Label("No Camera Here", systemImage: SearchViewConstants.Symbol.noCamera)
        } description: {
            Text("Choose a photo of a poster below to find its show.")
        }
    }

    private var isReading: Bool { if case .reading = model.phase { true } else { false } }
    private var isFound: Bool { if case .found = model.phase { true } else { false } }
    private var isAnswered: Bool { model.picture != nil && !isReading }
}

/// A big round shutter, like the Camera app's.
private struct ShutterButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Circle()
                .fill(.white)
                .padding(SearchViewConstants.Camera.shutterInset)
                .overlay { Circle().strokeBorder(.white, lineWidth: SearchViewConstants.Camera.shutterRing) }
                .frame(width: SearchViewConstants.Camera.shutterSize, height: SearchViewConstants.Camera.shutterSize)
        }
        .buttonStyle(.pressable)
        .accessibilityLabel("Find This Show")
        .accessibilityIdentifier(AccessibilityID.Search.shutter)
    }
}

#Preview {
    ShowCameraView(model: PreviewSamples.camera) { _ in }
}
