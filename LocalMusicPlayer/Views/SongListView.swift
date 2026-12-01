import SwiftUI

/// 歌曲列表页：大标题 + 搜索 + 播放/随机播放 + A-Z 索引
struct SongListView: View {
    @EnvironmentObject var library: MusicLibrary
    @EnvironmentObject var player: PlayerEngine
    @State private var searchText = ""

    private var filteredSongs: [Song] {
        if searchText.isEmpty { return library.songs }
        return library.songs.filter {
            $0.displayTitle.localizedCaseInsensitiveContains(searchText) ||
            $0.displayArtist.localizedCaseInsensitiveContains(searchText)
        }
    }

    var body: some View {
        List {
            ForEach(filteredSongs) { song in
                SongRow(song: song)
                    .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))
            }
        }
        .listStyle(.plain)
        .searchable(text: $searchText, placement: .navigationBarDrawer(displayMode: .always), prompt: "在歌曲中查找")
        .navigationTitle("歌曲")
        .navigationBarTitleDisplayMode(.large)
    }
}

/// 单行歌曲
struct SongRow: View {
    @EnvironmentObject var player: PlayerEngine
    let song: Song

    var isCurrent: Bool { player.currentSong?.id == song.id }

    var body: some View {
        Button {
            // 若当前队列包含该歌曲则定位到它，否则直接播放该歌曲
            if let idx = player.queue.firstIndex(of: song) {
                player.playQueue(player.queue, startAt: idx)
            } else {
                player.play(song)
            }
        } label: {
            HStack(spacing: 14) {
                ArtworkView(data: song.artworkData, size: 52)
                    .cornerRadius(6)
                VStack(alignment: .leading, spacing: 3) {
                    Text(song.displayTitle)
                        .font(.body)
                        .fontWeight(.medium)
                        .foregroundStyle(isCurrent ? Color.accentColor : .primary)
                        .lineLimit(1)
                    Text(song.displayArtist)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer()
                if isCurrent {
                    Image(systemName: player.isPlaying ? "speaker.wave.2.fill" : "pause.fill")
                        .foregroundStyle(Color.accentColor)
                        .font(.subheadline)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
