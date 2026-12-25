import PhotosUI
import SwiftUI
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem
import TVBoxSocial

/// Choosing a profile picture: a photo, the camera, a Memoji or emoji, one made in Image Playground, or the initials everyone starts with.
struct PictureSheet: View {
    let user: AppUser
    let pictures: MemberPictures
    @State private var draft: PictureDraft?
    @State private var tint: PersonTint.Choice
    /// Whether the member asked to go back to their initials.
    @State private var wantsInitials = false
    @State private var pickingMemoji = false
    @State private var choosingPhoto = false
    @State private var takingPhoto = false
    @State private var creatingImage = false
    @State private var unreadable = false
    @State private var photo: PhotosPickerItem?
    @Environment(\.dismiss) private var dismiss
    @Environment(\.imagePipeline) private var pipeline

    init(user: AppUser, pictures: MemberPictures) {
        self.user = user
        self.pictures = pictures
        _tint = State(initialValue: PersonTint.choice(for: user.username))
    }

    var body: some View {
        NavigationStack {
            Form {
                Section { stage }
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets())
                sources
                if hasPicture { initialsSection }
            }
            .navigationTitle("Profile Picture")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { toolbar }
            .interactiveDismissDisabled(isChanged || pictures.isSaving)
            .accessibilityIdentifier(AccessibilityID.Picture.screen)
        }
        .task(id: photo) {
            guard let photo else { return }
            await use(try? await photo.loadTransferable(type: Data.self))
            self.photo = nil
        }
        .photosPicker(isPresented: $choosingPhoto, selection: $photo, matching: .images)
        .fullScreenCover(isPresented: $takingPhoto) {
            SelfieCamera { data in Task { await use(data) } }
                .ignoresSafeArea()
        }
        .adaptiveImagePlayground(isPresented: $creatingImage) { url in
            Task { await use(try? Data(contentsOf: url)) }
        }
        .errorAlert("Couldn't Save Your Picture", message: pictures.errorMessage, dismiss: pictures.dismissError)
        .alert("Couldn't Read That Picture", isPresented: $unreadable) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Try another one.")
        }
        .sensoryFeedback(.selection, trigger: tint.id)
    }

    // MARK: The picture

    private var stage: some View {
        VStack(spacing: Metrics.spacingMedium) {
            Group {
                if let draft {
                    PictureStage(draft: draft, tint: tint.color)
                } else {
                    Monogram(name: PersonName(user), size: PictureViewConstants.stageSize, showsPicture: !wantsInitials)
                }
            }
            .overlay {
                MemojiKeyboard(isUp: $pickingMemoji, onPick: useSticker)
                    .allowsHitTesting(false)
            }
            if let draft {
                Text("Drag to move it, pinch to zoom.")
                    .textRole(.rowDetail)
                    .fixedSize(horizontal: false, vertical: true)
                if draft.kind == .sticker { TintPicker(choice: $tint) }
            }
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .padding(.vertical, Metrics.spacingXSmall)
        .motionSensitiveAnimation(.snappy, value: draft?.kind)
    }

    private var hasPicture: Bool {
        draft != nil || (!wantsInitials && pictures.url(of: user.username, path: user.avatarPath) != nil)
    }

    private var isChanged: Bool {
        draft != nil || wantsInitials
    }

    // MARK: Where it comes from

    private var sources: some View {
        Section {
            row("Choose a Photo", symbol: PictureViewConstants.Symbol.photos, tint: .blue, id: AccessibilityID.Picture.photos) {
                if let sample = OfflinePictures.chosen {
                    Task { await use(sample) }
                } else {
                    choosingPhoto = true
                }
            }
            if SelfieCamera.isAvailable {
                row("Take a Photo", symbol: PictureViewConstants.Symbol.camera, tint: .gray, id: AccessibilityID.Picture.camera) {
                    takingPhoto = true
                }
            }
            row("Memoji or Emoji", symbol: PictureViewConstants.Symbol.memoji, tint: .orange, id: AccessibilityID.Picture.memoji) {
                pickingMemoji = true
            }
            WithImagePlayground {
                row("Create an Image", symbol: PictureViewConstants.Symbol.create, tint: .purple, id: AccessibilityID.Picture.create) {
                    creatingImage = true
                }
            }
        } footer: {
            Text("Everyone on TV Box can see your picture.")
                .foregroundStyle(Palette.secondaryText)
        }
    }

    private var initialsSection: some View {
        Section {
            row("Use My Initials", symbol: PictureViewConstants.Symbol.initials, tint: .indigo, id: AccessibilityID.Picture.initials) {
                draft = nil
                pickingMemoji = false
                wantsInitials = pictures.url(of: user.username, path: user.avatarPath) != nil
            }
        }
    }

    private func row(
        _ title: LocalizedStringKey, symbol: String, tint: Color, id: String, action: @escaping () -> Void
    ) -> some View {
        Button(action: action) { SettingsLabel(title, symbol: symbol, tint: tint) }
            .accessibilityIdentifier(id)
    }

    private func use(_ data: Data?) async {
        guard let data else { return }
        pickingMemoji = false
        guard let made = await PicturePhoto.draft(from: data) else {
            unreadable = true
            return
        }
        draft = made
        wantsInitials = false
    }

    /// The keyboard stays up, so another one can be tried right away.
    private func useSticker(_ image: CGImage) {
        draft = PictureDraft(sticker: image)
        wantsInitials = false
    }

    // MARK: Saving

    @ToolbarContentBuilder private var toolbar: some ToolbarContent {
        ToolbarItem(placement: .cancellationAction) {
            CloseButton { dismiss() }
                .disabled(pictures.isSaving)
        }
        ToolbarItem(placement: .confirmationAction) {
            if pictures.isSaving {
                ProgressView()
            } else {
                Button("Save") { Task { await save() } }
                    .disabled(!isChanged)
                    .accessibilityIdentifier(AccessibilityID.Picture.save)
            }
        }
    }

    private func save() async {
        if let draft {
            let light = EnvironmentValues()
            let colors = PersonTint.colors(tint.color).map { $0.resolve(in: light).cgColor }
            guard let picture = draft.render(over: colors), let data = PictureDraft.jpeg(picture) else {
                unreadable = true
                return
            }
            guard let url = await pictures.save(data, userID: user.id, username: user.username) else { return }
            pipeline?.keep(picture, for: url)
        } else {
            guard await pictures.remove(userID: user.id, username: user.username) else { return }
        }
        dismiss()
    }
}

/// The colours a Memoji or emoji can sit on, the same calm ones initials have.
private struct TintPicker: View {
    @Binding var choice: PersonTint.Choice

    var body: some View {
        HStack(spacing: 0) {
            ForEach(PersonTint.choices) { tint in
                let isOn = tint.id == choice.id
                Button { choice = tint } label: {
                    Circle()
                        .fill(PersonTint.gradient(tint.color))
                        .frame(width: PictureViewConstants.swatchSize, height: PictureViewConstants.swatchSize)
                        .padding(PictureViewConstants.swatchGap)
                        .overlay { Circle().strokeBorder(isOn ? Palette.accent : .clear, lineWidth: PictureViewConstants.swatchRing) }
                        .frame(maxWidth: .infinity, minHeight: Metrics.minimumTapTarget)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text(tint.name))
                .accessibilityAddTraits(isOn ? .isSelected : [])
            }
        }
        .frame(maxWidth: PictureViewConstants.swatchesWidth)
    }
}

#Preview {
    let environment = PreviewSamples.environment()
    PictureSheet(user: PreviewSamples.user, pictures: environment.pictures)
}
