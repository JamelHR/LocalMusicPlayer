import SwiftUI

/// 胶囊悬浮迷你播放器底栏（图片样式：封面 + 歌名 + 上一首/播放/下一首）
/// 封面通过 matchedGeometryEffect 与全屏播放器共享，实现连续过渡
struct MiniPlayerBar: View {
    @EnvironmentObject var player: PlayerEngine
    var namespace: Namespace.ID
    var onExpand: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            if let song = player.currentSong {
                ArtworkView(data: song.artworkData, size: 44)
                    .cornerRadius(6)
                    .matchedGeometryEffect(id: "artwork", in: namespace)
                Text(song.displayTitle)
                    .font(.body)
                    .fontWeight(.semibold)
                    .lineLimit(1)
                    .foregroundStyle(.primary)
                Spacer()
                HStack(spacing: 28) {
                    Button { player.previous() } label: {
                        Image(systemName: "backward.fill")
                            .font(.title3)
                            .foregroundStyle(.primary)
                    }
                    Button { player.togglePlay() } label: {
                        Image(systemName: player.isPlaying ? "pause.fill" : "play.fill")
                            .font(.title2)
                            .foregroundStyle(.primary)
                    }
                    Button { player.next() } label: {
                        Image(systemName: "forward.fill")
                            .font(.title3)
                            .foregroundStyle(.primary)
                    }
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(
            Capsule()
                .fill(Color(.systemBackground))
                .shadow(color: .black.opacity(0.12), radius: 10, y: 4)
        )
        .contentShape(Rectangle())
        .onTapGesture {
            onExpand()
        }
    }
}
