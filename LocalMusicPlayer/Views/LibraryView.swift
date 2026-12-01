import SwiftUI

/// 资料库页：Apple Music 风格菜单 + 最近添加
struct LibraryView: View {
    @EnvironmentObject var library: MusicLibrary
    @EnvironmentObject var player: PlayerEngine

    private let menuItems: [(String, String)] = [
        ("music.note.list", "播放列表"),
        ("mic.fill", "艺人"),
        ("music.note", "歌曲")
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    menuSection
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
}

