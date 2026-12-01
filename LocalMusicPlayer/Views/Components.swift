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

/// 从封面主色生成渐变背景色（Apple Music 沉浸式背景）
struct CoverBackground: View {
    let artworkData: Data?
    @State private var averageColor: Color = Color(red: 0.35, green: 0.13, blue: 0.14)

    var body: some View {
        ZStack {
            // 模糊放大的封面作底
            if let data = artworkData, let ui = UIImage(data: data) {
                Image(uiImage: ui)
                    .resizable()
                    .scaledToFill()
                    .frame(width: UIScreen.main.bounds.width * 1.6,
                           height: UIScreen.main.bounds.height * 1.6)
                    .blur(radius: 60)
                    .scaleEffect(1.2)
            }
            // 叠加暗色渐变，从主色过渡到深色
            LinearGradient(
                colors: [
                    averageColor.opacity(0.6),
                    averageColor,
                    Color.black.opacity(0.85),
                    Color.black
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        }
        .ignoresSafeArea()
        .onAppear {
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
            let color = Color(
                red: Double(r) / Double(n) / 255.0,
                green: Double(g) / Double(n) / 255.0,
                blue: Double(b) / Double(n) / 255.0
            )
            DispatchQueue.main.async {
                averageColor = color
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
