import SwiftUI

/// 根视图：Tab 结构 + 胶囊底栏 + 可下拉的全屏播放器（Apple Music 式共享元素过渡）
struct RootView: View {
    @EnvironmentObject var library: MusicLibrary
    @EnvironmentObject var player: PlayerEngine
    @State private var selectedTab: Tab = .library
    @State private var playerExpanded = false
    @Namespace private var playerNamespace

    enum Tab: Hashable {
        case library, nowPlaying, search
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            // 底层：Tab + 列表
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

            // 胶囊迷你播放器底栏
            if player.currentSong != nil && !playerExpanded {
                MiniPlayerBar(namespace: playerNamespace, onExpand: expandPlayer)
                    .padding(.horizontal, 12)
                    .padding(.bottom, 0)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        // 覆盖式全屏播放器（共享元素封面过渡）
        .overlay {
            if playerExpanded {
                PlayerSheet(namespace: playerNamespace, isExpanded: $playerExpanded)
                    .transition(.opacity)
            }
        }
        .animation(.spring(response: 0.45, dampingFraction: 0.86), value: playerExpanded)
    }

    private func expandPlayer() {
        withAnimation(.spring(response: 0.45, dampingFraction: 0.86)) {
            playerExpanded = true
        }
    }
}
