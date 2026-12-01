import SwiftUI

/// 资料库页：Apple Music 风格菜单 + 最近添加
struct LibraryView: View {
    @EnvironmentObject var library: MusicLibrary
    @EnvironmentObject var player: PlayerEngine

    private let menuItems: [(String, String)] = [
        ("music.note.list", "播放列表"),
        ("mic.fill", "艺人"),
        ("square.stack.fill", "专辑"),
        ("music.note", "歌曲"),
        ("music.note.list", "合辑"),
        ("arrow.down.circle.fill", "已下载")
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    menuSection
                    recentlyAddedSection
                }
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("资料库")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Menu {
                        Button {
                            library.scan()
                        } label: {
                            Label("重新扫描", systemImage: "arrow.clockwise")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                            .foregroundStyle(Color.accentColor)
                    }
                }
            }
        }
    }

    private var menuSection: some View {
        VStack(spacing: 0) {
            ForEach(menuItems, id: \.1) { item in
                NavigationLink {
                    switch item.1 {
                    case "歌曲":
                        SongListView()
                    case "专辑":
                        AlbumListView()
                    case "艺人":
                        ArtistListView()
                    default:
                        SongListView()
                    }
                } label: {
                    HStack(spacing: 16) {
                        Image(systemName: item.0)
                            .font(.title3)
                            .foregroundStyle(Color.accentColor)
                            .frame(width: 28)
                        Text(item.1)
                            .font(.body)
                            .foregroundStyle(.primary)
                            .fontWeight(.medium)
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 14)
                }
                if item.1 != menuItems.last?.1 {
                    Divider().padding(.leading, 64)
                }
            }
        }
        .background(Color(.systemBackground))
    }

    private var recentlyAddedSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("最近添加")
                .font(.title2)
                .fontWeight(.bold)
                .padding(.horizontal, 20)
                .padding(.top, 24)

            if library.songs.isEmpty {
                EmptyLibraryView()
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    LazyHStack(spacing: 16) {
                        ForEach(Array(library.songs.prefix(20))) { song in
                            SongArtworkCard(song: song)
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 20)
                }
            }
        }
    }
}

/// 专辑封面卡片（最近添加网格）
struct SongArtworkCard: View {
    @EnvironmentObject var player: PlayerEngine
    let song: Song

    var body: some View {
        Button {
            player.play(song)
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                ArtworkView(data: song.artworkData, size: 150)
                    .cornerRadius(8)
                Text(song.displayTitle)
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                Text(song.displayArtist)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            .frame(width: 150, alignment: .leading)
        }
        .buttonStyle(.plain)
    }
}
