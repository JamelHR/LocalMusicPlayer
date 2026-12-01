import SwiftUI

/// 专辑封面视图（无封面时显示默认占位）
struct ArtworkView: View {
    let data: Data?
    var size: CGFloat = 52

    var body: some View {
        Group {
            if let data, let ui = UIImage(data: data) {
                Image(uiImage: ui)
                    .resizable()
                    .scaledToFill()
            } else {
                ZStack {
                    LinearGradient(
                        colors: [Color(red: 0.98, green: 0.17, blue: 0.24), Color(red: 0.65, green: 0.06, blue: 0.12)],
                        startPoint: .topLeading, endPoint: .bottomTrailing
                    )
                    Image(systemName: "music.note")
                        .font(.system(size: size * 0.4))
                        .foregroundStyle(.white.opacity(0.9))
                }
            }
        }
        .frame(width: size, height: size)
        .clipped()
    }
}

/// 从封面主色生成平滑的沉浸式背景（Apple Music 风格）
/// 用封面主色生成「中心较亮、四周逐渐加深」的径向渐变，整屏同一色调、平滑过渡，无黑色断层
struct CoverBackground: View {
    let artworkData: Data?
    @State private var baseColor: Color = Color(red: 0.35, green: 0.13, blue: 0.14)

    /// 主色的加深版（向暗部过渡，但保持同一色调，不直接跳到纯黑）
    private var darkColor: Color {
        baseColor
    }

    var body: some View {
        ZStack {
            // 底层：主色铺满，保证顶部/四周不再是突兀的黑
            baseColor
            // 主径向渐变：中心是主色，向外自然加深（同一色相，避免断层）
            RadialGradient(
                colors: [
                    baseColor.opacity(0.25),
                    baseColor.opacity(0.6),
                    baseColor.opacity(1.0),
                    Color.black.opacity(0.55)
                ],
                center: .init(x: 0.5, y: 0.32),
                startRadius: 0,
                endRadius: UIScreen.main.bounds.width * 1.15
            )
            // 底部轻微加深，保证控件区有对比度（平滑，无硬边界）
            LinearGradient(
                colors: [Color.clear, Color.black.opacity(0.35)],
                startPoint: .center,
                endPoint: .bottom
            )
        }
        .ignoresSafeArea()
        .onAppear {
            computeAverageColor()
        }
        .onChange(of: artworkData) { _ in
            computeAverageColor()
        }
    }

    private func computeAverageColor() {
        guard let data = artworkData, let ui = UIImage(data: data) else { return }
        DispatchQueue.global(qos: .userInitiated).async {
            guard let cg = ui.cgImage else { return }
            let width = 8, height = 8
            var pixels = [UInt8](repeating: 0, count: width * height * 4)
            let ctx = CGContext(
                data: &pixels, width: width, height: height,
                bitsPerComponent: 8, bytesPerRow: width * 4,
                space: CGColorSpaceCreateDeviceRGB(),
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
            )
            ctx?.draw(cg, in: CGRect(x: 0, y: 0, width: width, height: height))
            var r = 0, g = 0, b = 0
            for i in stride(from: 0, to: pixels.count, by: 4) {
                r += Int(pixels[i]); g += Int(pixels[i+1]); b += Int(pixels[i+2])
            }
            let n = width * height
            // 提升一点饱和度，让背景色更贴近封面色调
            let cr = Double(r) / Double(n) / 255.0
            let cgn = Double(g) / Double(n) / 255.0
            let cb = Double(b) / Double(n) / 255.0
            let maxc = max(cr, cgn, cb)
            DispatchQueue.main.async {
                baseColor = Color(
                    red: max(cr, maxc * 0.35),
                    green: max(cgn, maxc * 0.35),
                    blue: max(cb, maxc * 0.35)
                )
            }
        }
    }
}

/// 时间格式化
func formatTime(_ t: TimeInterval) -> String {
    guard t.isFinite, t >= 0 else { return "0:00" }
    let total = Int(t)
    let min = total / 60
    let sec = total % 60
    return String(format: "%d:%02d", min, sec)
}

/// 播放控制按钮组
struct PlaybackControls: View {
    @EnvironmentObject var player: PlayerEngine

    var body: some View {
        HStack(spacing: 56) {
            Button { player.previous() } label: {
                Image(systemName: "backward.fill")
                    .font(.system(size: 34))
                    .foregroundStyle(.white)
            }
            Button { player.togglePlay() } label: {
                Image(systemName: player.isPlaying ? "pause.fill" : "play.fill")
                    .font(.system(size: 48))
                    .foregroundStyle(.white)
            }
            Button { player.next() } label: {
                Image(systemName: "forward.fill")
                    .font(.system(size: 34))
                    .foregroundStyle(.white)
            }
        }
    }
}

/// Apple Music 风格进度条：细轨道 + 亮白已播放段 + 白色实心圆点 thumb
struct SlimProgressBar: View {
    @Binding var value: Double
    var range: ClosedRange<Double>
    var trackHeight: CGFloat = 3
    var thumbSize: CGFloat = 16

    var body: some View {
        GeometryReader { geo in
            let width = geo.size.width
            let ratio = width * CGFloat((value - range.lowerBound) / (range.upperBound - range.lowerBound))
            let clampedRatio = max(0, min(ratio, width))
            ZStack(alignment: .leading) {
                // 未播放轨道
                Capsule()
                    .fill(Color.white.opacity(0.25))
                    .frame(height: trackHeight)
                // 已播放段
                Capsule()
                    .fill(Color.white)
                    .frame(width: clampedRatio, height: trackHeight)
                // 白色实心圆点 thumb
                Circle()
                    .fill(Color.white)
                    .frame(width: thumbSize, height: thumbSize)
                    .offset(x: clampedRatio - thumbSize / 2)
            }
            .frame(maxHeight: .infinity)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { g in
                        let pct = g.location.x / width
                        let v = range.lowerBound + Double(pct) * (range.upperBound - range.lowerBound)
                        value = min(max(v, range.lowerBound), range.upperBound)
                    }
            )
        }
        .frame(height: 24)
    }
}

/// 根据音量大小返回对应的喇叭图标
func speakerIcon(for volume: Float) -> String {
    if volume <= 0.01 { return "speaker.slash.fill" }
    if volume < 0.34 { return "speaker.wave.1.fill" }
    if volume < 0.67 { return "speaker.wave.2.fill" }
    return "speaker.wave.3.fill"
}
