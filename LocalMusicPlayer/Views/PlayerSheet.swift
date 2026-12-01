import SwiftUI

/// 全屏播放器卡片：Apple Music 式共享元素过渡
/// - 封面通过 matchedGeometryEffect 与迷你条连续位移+缩放（共享元素）
/// - 背景从列表页交叉淡变为播放器深色背景
/// - 下拉手势：面板随手指下滑、缩小，松手超过阈值则收起，否则回弹
struct PlayerSheet: View {
    @EnvironmentObject var player: PlayerEngine
    var namespace: Namespace.ID
    @Binding var isExpanded: Bool

    @State private var dragOffset: CGFloat = 0
    @State private var appeared = false

    private let collapsedScale: CGFloat = 0.86
    private let collapsedCorner: CGFloat = 20

    var body: some View {
        ZStack(alignment: .top) {
            // 底部模糊遮罩（交叉淡入，随进度调整透明度，避免硬切）
            Color.black.opacity(0.35 * Double(progress))
                .ignoresSafeArea()
                .onTapGesture {
                    collapsePlayer()
                }

            VStack(spacing: 0) {
                // grabber 指示条
                Capsule()
                    .fill(Color.white.opacity(0.5))
                    .frame(width: 40, height: 5)
                    .padding(.top, 10)
                    .padding(.bottom, 4)

                NowPlayingView(namespace: namespace)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(
                RoundedRectangle(cornerRadius: effectiveCorner, style: .continuous)
                    .fill(Color.black)
                    .ignoresSafeArea(edges: .bottom)
            )
            .clipShape(RoundedRectangle(cornerRadius: effectiveCorner, style: .continuous))
            .scaleEffect(effectiveScale)
            .offset(y: effectiveOffset)
            .gesture(dragGesture)
            .onAppear {
                // 从底部升起动画
                dragOffset = UIScreen.main.bounds.height
                withAnimation(.spring(response: 0.5, dampingFraction: 0.88)) {
                    dragOffset = 0
                    appeared = true
                }
            }
        }
    }

    // MARK: - 手势驱动

    private var dragGesture: some Gesture {
        DragGesture()
            .onChanged { value in
                if value.translation.height > 0 {
                    dragOffset = value.translation.height
                }
            }
            .onEnded { value in
                let threshold = UIScreen.main.bounds.height * 0.22
                if value.translation.height > threshold ||
                   value.predictedEndTranslation.height > threshold * 1.5 {
                    collapsePlayer()
                } else {
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) {
                        dragOffset = 0
                    }
                }
            }
    }

    /// 下滑进度（0 收起 ~ 1 展开）
    private var progress: CGFloat {
        let h = UIScreen.main.bounds.height
        return max(0, min(1, 1 - dragOffset / h))
    }

    /// 收起时面板整体向下位移
    private var effectiveOffset: CGFloat {
        if appeared { return max(0, dragOffset) }
        return dragOffset
    }

    /// 收起时面板略微缩小
    private var effectiveScale: CGFloat {
        return 1.0 - (1.0 - collapsedScale) * (1.0 - progress)
    }

    /// 收起时圆角变大
    private var effectiveCorner: CGFloat {
        return collapsedCorner + (0 - collapsedCorner) * progress
    }

    private func collapsePlayer() {
        let h = UIScreen.main.bounds.height
        withAnimation(.easeOut(duration: 0.28)) {
            dragOffset = h
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.28) {
            isExpanded = false
            dragOffset = 0
            appeared = false
        }
    }
}
