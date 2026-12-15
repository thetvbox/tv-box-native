import SwiftUI
import TVBoxData
import TVBoxDesignSystem

/// A list's cover like a playlist's in Music: its newest poster alone, or four of them two by two.
struct PosterCollage: View {
    let paths: [String?]
    var size: TmdbImage.Size = .w154

    var body: some View {
        Group {
            if paths.count < DataLimits.listCoverCount {
                PosterImage(path: paths.first ?? nil, size: size, compact: true)
            } else {
                // Plain rows rather than a Grid, which on iOS 26 keeps measuring aspect-fit posters and never settles.
                VStack(spacing: ShowsViewConstants.collageSpacing) {
                    ForEach(rowStarts, id: \.self) { start in
                        HStack(spacing: ShowsViewConstants.collageSpacing) {
                            ForEach(start..<start + ShowsViewConstants.collageColumns, id: \.self) { tile($0) }
                        }
                    }
                }
                .clipShape(.rect(cornerRadius: ShowsViewConstants.thumbnailCornerRadius, style: .continuous))
            }
        }
        .accessibilityHidden(true)
    }

    /// The index of the first poster on each row of the two-by-two grid.
    private var rowStarts: [Int] {
        Array(stride(from: 0, to: DataLimits.listCoverCount, by: ShowsViewConstants.collageColumns))
    }

    private func tile(_ index: Int) -> some View {
        PosterImage(path: paths[index], size: .w92, compact: true)
    }
}

#Preview {
    HStack {
        PosterCollage(paths: [nil, nil, nil, nil])
        PosterCollage(paths: [nil])
    }
    .frame(width: ShowsViewConstants.gridMinimumWidth)
}
