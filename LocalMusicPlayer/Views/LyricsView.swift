import SwiftUI

/// 逐行歌词视图：当前行白色高亮放大，相邻行按距离渐隐（Apple Music 风格）
struct LyricsView: View {
    let lyrics: [LyricLine]
    let currentTime: TimeInterval

    private var currentIndex: Int {
        guard !lyrics.isEmpty else { return 0 }
        var idx = 0
        for (i, line) in lyrics.enumerated() {
            if line.time <= currentTime { idx = i } else { break }
        }
        return idx
    }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    ForEach(Array(lyrics.enumerated()), id: \.element.id) { index, line in
                        Text(line.text)
                            .font(index == currentIndex ? .title3 : .headline)
                            .fontWeight(index == currentIndex ? .bold : .regular)
                            .foregroundStyle(opacity(for: index))
                            .id(index)
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: .infinity)
                            .blur(radius: index == currentIndex ? 0 : 0.4)
                            .animation(.easeInOut(duration: 0.25), value: currentIndex)
                    }
                }
                .padding(.vertical, 20)
            }
            .onChange(of: currentIndex) { newIndex in
                withAnimation(.easeInOut(duration: 0.35)) {
                    proxy.scrollTo(newIndex, anchor: .center)
                }
            }
        }
    }

    /// 当前行白色，其余按距离线性渐隐（越远越淡）
    private func opacity(for index: Int) -> Color {
        if index == currentIndex { return .white }
        let distance = abs(index - currentIndex)
        let alpha = max(0.15, 0.55 - Double(distance) * 0.12)
        return Color.white.opacity(alpha)
    }
}
