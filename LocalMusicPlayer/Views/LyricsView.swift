import SwiftUI

/// 逐行歌词视图：当前行高亮放大，其余淡化（Apple Music 风格）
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
                VStack(spacing: 14) {
                    ForEach(Array(lyrics.enumerated()), id: \.element.id) { index, line in
                        Text(line.text)
                            .font(index == currentIndex ? .title3 : .body)
                            .fontWeight(index == currentIndex ? .bold : .regular)
                            .foregroundStyle(
                                index == currentIndex
                                    ? Color.white
                                    : Color.white.opacity(0.45)
                            )
                            .id(index)
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: .infinity)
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
}
