import SwiftUI

/// 逐行歌词视图：Apple Music Sing 风格
/// - 歌词左对齐
/// - 当前行白色、加粗、字号明显放大（呼吸感）
/// - 非当前行灰白半透明，且距离当前行越远越模糊、越暗（高斯模糊渐隐）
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
                VStack(alignment: .leading, spacing: 22) {
                    ForEach(Array(lyrics.enumerated()), id: \.element.id) { index, line in
                        Text(line.text)
                            .font(systemFont(for: index))
                            .fontWeight(index == currentIndex ? .bold : .semibold)
                            .foregroundStyle(color(for: index))
                            .id(index)
                            .multilineTextAlignment(.leading)
                            .blur(radius: blur(for: index))
                            .animation(.easeInOut(duration: 0.3), value: currentIndex)
                    }
                }
                .padding(.horizontal, 28)
                .padding(.vertical, 40)
            }
            .onChange(of: currentIndex) { newIndex in
                withAnimation(.easeInOut(duration: 0.4)) {
                    proxy.scrollTo(newIndex, anchor: .center)
                }
            }
        }
    }

    /// 当前行使用明显更大的字号，非当前行较小，形成"呼吸感"
    private func systemFont(for index: Int) -> Font {
        index == currentIndex ? .system(size: 32, weight: .bold) : .system(size: 20, weight: .semibold)
    }

    /// 当前行纯白；非当前行灰白，距离越远越暗
    private func color(for index: Int) -> Color {
        if index == currentIndex { return .white }
        let distance = abs(index - currentIndex)
        let alpha = max(0.18, 0.5 - Double(distance) * 0.12)
        return Color.white.opacity(alpha)
    }

    /// 非当前行带高斯模糊，距离越远越模糊（Apple Music Sing 的聚焦渐隐效果）
    private func blur(for index: Int) -> CGFloat {
        if index == currentIndex { return 0 }
        let distance = abs(index - currentIndex)
        return min(4.0, CGFloat(distance) * 1.2)
    }
}
