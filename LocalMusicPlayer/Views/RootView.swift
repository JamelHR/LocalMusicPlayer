import SwiftUI

/// 根视图：Tab 结构 + 胶囊底栏 + 全屏播放器
struct RootView: View {
    @EnvironmentObject var library: MusicLibrary
    @EnvironmentObject var player: PlayerEngine
    @State private var selectedTab: Tab = .library
    @State private var showPlayer = false

    enum Tab: Hashable {
        case library, nowPlaying, search
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            TabView(selection: $selectedTab) {
                LibraryView()
                    .tabItem { Label("资料库", systemImage: "music.note.house.fill") }
                    .tag(Tab.library)
                SearchView()
                    .tabItem { Label("搜索", systemImage: "magnifyingglass") }
                    .tag(Tab.search)
                NowPlayingView()
                    .tabItem { Label("正在播放", systemImage: "play.circle.fill") }
                    .tag(Tab.nowPlaying)
            }
            .toolbarBackground(.visible, for: .tabBar)

            // 胶囊迷你播放器底栏（有歌曲时显示）
            if player.currentSong != nil {
                MiniPlayerBar()
                    .padding(.horizontal, 12)
                    .padding(.bottom, 0)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .onTapGesture {
                        withAnimation(.spring(response: 0.45, dampingFraction: 0.86)) {
                            showPlayer = true
                        }
                    }
            }
        }
        .fullScreenCover(isPresented: $showPlayer) {
            PlayerSheet()
                .environmentObject(library)
                .environmentObject(player)
        }
    }
}
