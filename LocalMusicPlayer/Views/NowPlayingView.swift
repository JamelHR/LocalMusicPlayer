import SwiftUI
import UIKit
import QuartzCore
import AVFoundation
import MediaPlayer
import Combine

/// 可选 namespace 的 matchedGeometryEffect 便捷方法（无 namespace 时不做共享元素动画）
extension View {
    @ViewBuilder
    func matchedGeometryEffectIf(namespace: Namespace.ID?, id: String) -> some View {
        if let namespace {
            self.matchedGeometryEffect(id: id, in: namespace)
        } else {
            self
        }
    }
}

/// 沉浸式正在播放页：封面色渐变背景 + 封面/歌词切换 + 进度 + 控制 + 音量（120Hz ProMotion）
/// 参考 Apple Music：无顶部返回/更多按钮，底部按钮区含 AirPlay、歌词切换、队列
struct NowPlayingView: View {
    @EnvironmentObject var player: PlayerEngine
    var namespace: Namespace.ID? = nil
    @State private var volume: Float = AVAudioSession.sharedInstance().outputVolume
    @State private var showArtistMenu = false
    /// 是否显示歌词视图（false = 封面大图，true = 歌词）
    @State private var showLyrics = false
    /// AirPlay 设备选择菜单
    @State private var showAirPlayMenu = false
    /// 音量变化的临时动画标记（按硬件音量键时触发脉冲放大）
    @State private var volumePulse = false
    /// 是否显示自绘音量 HUD 浮层
    @State private var showVolumeHUD = false
    /// 监听系统输出音量（硬件音量键变化）
    @StateObject private var volumeObserver = VolumeObserver()

    var body: some View {
        ZStack {
            if let song = player.currentSong {
                CoverBackground(artworkData: song.artworkData)
            } else {
                Color.black.ignoresSafeArea()
            }

            VStack(spacing: 0) {
                Spacer(minLength: 0)

                // 主体：封面视图 / 歌词视图 切换
                Group {
                    if showLyrics {
                        lyricsSection
                            .transition(.asymmetric(
                                insertion: .opacity.combined(with: .move(edge: .bottom)),
                                removal: .opacity
                            ))
                    } else {
                        artworkAndInfo
                            .transition(.asymmetric(
                                insertion: .opacity.combined(with: .move(edge: .top)),
                                removal: .opacity
                            ))
                    }
                }
                .frame(maxHeight: .infinity)

                Spacer(minLength: 0)

                progressSection
                controls
                volumeSection
                bottomActions
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 8)

            // 自绘音量 HUD 浮层（按音量键时弹出，几秒后消失）
            if showVolumeHUD {
                VolumeHUD(volume: volume)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .zIndex(10)
            }
        }
        .animation(.easeInOut(duration: 0.3), value: showLyrics)
        .preferredColorScheme(.dark)
        .onAppear {
            ProMotionManager.shared.enableHighRefresh()
            volumeObserver.start()
        }
        .onDisappear {
            ProMotionManager.shared.restore()
            volumeObserver.stop()
        }
        .onReceive(volumeObserver.$volume) { newVolume in
            guard newVolume != volume else { return }
            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                volume = newVolume
                volumePulse = true
            }
            // 弹出音量 HUD
            withAnimation(.easeOut(duration: 0.2)) {
                showVolumeHUD = true
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                withAnimation(.easeOut(duration: 0.2)) {
                    volumePulse = false
                }
            }
            // 1.2 秒后自动隐藏 HUD
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
                withAnimation(.easeIn(duration: 0.25)) {
                    showVolumeHUD = false
                }
            }
        }
    }

    // MARK: - 封面 + 歌曲信息（点击歌手弹出菜单）

    private var artworkAndInfo: some View {
        VStack(spacing: 16) {
            if let song = player.currentSong {
                ArtworkView(data: song.artworkData, size: 300)
                    .cornerRadius(12)
                    .shadow(color: .black.opacity(0.4), radius: 20, y: 10)
                    .matchedGeometryEffectIf(namespace: namespace, id: "artwork")
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(song.displayTitle)
                            .font(.title3)
                            .fontWeight(.bold)
                            .foregroundStyle(.white)
                            .lineLimit(1)
                        // 点击歌手弹出「前往艺人/前往专辑」
                        Button {
                            showArtistMenu = true
                        } label: {
                            Text(song.displayArtist)
                                .font(.subheadline)
                                .foregroundStyle(.white.opacity(0.7))
                                .lineLimit(1)
                        }
                    }
                    Spacer()
                    Button {} label: {
                        Image(systemName: "star")
                            .font(.title3)
                            .foregroundStyle(.white.opacity(0.85))
                    }
                }
                .padding(.horizontal, 4)
            }
        }
        .confirmationDialog("", isPresented: $showArtistMenu, titleVisibility: .hidden) {
            if let song = player.currentSong {
                Button("前往艺人 · \(song.displayArtist)") {}
                Button("前往专辑 · \(song.album)") {}
            }
            Button("取消", role: .cancel) {}
        }
    }

    // MARK: - 歌词

    @ViewBuilder
    private var lyricsSection: some View {
        if let song = player.currentSong, song.hasLyrics {
            LyricsView(lyrics: song.lyrics, currentTime: player.currentTime)
        } else {
            VStack(spacing: 8) {
                Image(systemName: "music.note")
                    .font(.largeTitle)
                    .foregroundStyle(.white.opacity(0.4))
                Text("暂无歌词")
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.6))
            }
            .frame(maxHeight: .infinity)
        }
    }

    // MARK: - 进度

    private var progressSection: some View {
        VStack(spacing: 8) {
            SlimProgressBar(
                value: Binding(
                    get: { player.currentTime },
                    set: { player.seek(to: $0) }
                ),
                range: 0...max(player.duration, 1)
            )
            HStack {
                Text(formatTime(player.currentTime))
                Spacer()
                Text("-" + formatTime(max(player.duration - player.currentTime, 0)))
            }
            .font(.caption)
            .foregroundStyle(.white.opacity(0.85))
            .monospacedDigit()
        }
    }

    private var controls: some View {
        PlaybackControls()
            .padding(.vertical, 16)
    }

    private var volumeSection: some View {
        HStack(spacing: 14) {
            // 左侧小喇叭：音量极低时显示静音图标
            Image(systemName: volume <= 0.01 ? "speaker.slash.fill" : "speaker.fill")
                .font(.caption)
                .foregroundStyle(.white.opacity(0.8))
            SlimProgressBar(
                value: Binding(
                    get: { Double(volume) },
                    set: { v in
                        volume = Float(v)
                        setVolume(Float(v))
                    }
                ),
                range: 0...1
            )
            // 右侧大喇叭：随音量动态切换声波数量，按音量键时脉冲放大
            Image(systemName: speakerIcon(for: volume))
                .font(.caption)
                .foregroundStyle(.white.opacity(0.8))
                .scaleEffect(volumePulse ? 1.35 : 1.0)
                .animation(.spring(response: 0.3, dampingFraction: 0.6), value: volumePulse)
        }
    }

    private func setVolume(_ v: Float) {
        let mp = MPVolumeView(frame: .zero)
        if let slider = mp.subviews.first(where: { $0 is UISlider }) as? UISlider {
            slider.value = v
        }
    }

    // MARK: - 底部按钮区（复刻参考视频：AirPlay / 歌词切换 / 队列）

    private var bottomActions: some View {
        HStack {
            // 隔空播放 / AirPlay
            Button {
                showAirPlayMenu = true
            } label: {
                Image(systemName: "airplayaudio")
                    .font(.title3)
                    .foregroundStyle(.white.opacity(0.85))
            }

            Spacer()

            // 歌词切换（高亮态）
            Button {
                withAnimation(.easeInOut(duration: 0.3)) {
                    showLyrics.toggle()
                }
            } label: {
                Image(systemName: "quote.bubble")
                    .font(.title3)
                    .fontWeight(showLyrics ? .bold : .regular)
                    .foregroundStyle(showLyrics ? .white : .white.opacity(0.55))
            }

            Spacer()

            // 队列
            Button {} label: {
                Image(systemName: "list.bullet")
                    .font(.title3)
                    .foregroundStyle(.white.opacity(0.85))
            }
        }
        .padding(.top, 16)
        .sheet(isPresented: $showAirPlayMenu) {
            AirPlayPickerView()
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
    }
}

/// 隔空播放设备选择面板（复刻参考视频里的底部上滑菜单）
struct AirPlayPickerView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section("扬声器与电视") {
                    Label("iPhone", systemImage: "iphone")
                    Label("客厅 Apple TV", systemImage: "appletv")
                    Label("卧室 HomePod", systemImage: "homepodmini")
                }
            }
            .navigationTitle("隔空播放")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("完成") { dismiss() }
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}

/// 120Hz ProMotion 管理器
final class ProMotionManager {
    static let shared = ProMotionManager()
    private var displayLink: CADisplayLink?

    func enableHighRefresh() {
        guard UIScreen.main.maximumFramesPerSecond >= 120 else { return }
        displayLink?.invalidate()
        displayLink = CADisplayLink(target: self, selector: #selector(tick))
        displayLink?.preferredFrameRateRange = CAFrameRateRange(
            minimum: 80, maximum: 120, preferred: 120
        )
        displayLink?.add(to: .main, forMode: .common)
    }

    func restore() {
        displayLink?.invalidate()
        displayLink = nil
    }

    @objc private func tick() {}
}

/// 监听系统输出音量变化（硬件音量键 / 控制中心调节），驱动 UI 动画反馈
final class VolumeObserver: ObservableObject {
    @Published var volume: Float = AVAudioSession.sharedInstance().outputVolume
    private var observation: NSKeyValueObservation?

    func start() {
        let session = AVAudioSession.sharedInstance()
        volume = session.outputVolume
        observation = session.observe(\.outputVolume, options: [.new]) { [weak self] session, _ in
            DispatchQueue.main.async {
                self?.volume = session.outputVolume
            }
        }
    }

    func stop() {
        observation?.invalidate()
        observation = nil
    }
}

/// 自绘音量 HUD 浮层：按音量键时在顶部弹出，显示喇叭图标 + 音量填充条
struct VolumeHUD: View {
    let volume: Float

    var body: some View {
        VStack(spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: speakerIcon(for: volume))
                    .font(.subheadline)
                    .foregroundStyle(.white)
                // 音量填充条
                GeometryReader { geo in
                    let w = geo.size.width
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.white.opacity(0.25))
                        Capsule().fill(Color.white)
                            .frame(width: w * CGFloat(volume))
                    }
                }
                .frame(width: 140, height: 5)
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 12)
        .background(
            Capsule()
                .fill(Color.black.opacity(0.55))
                .background(.ultraThinMaterial, in: Capsule())
        )
        .frame(maxWidth: .infinity)
        .padding(.top, 8)
        .padding(.horizontal, 60)
    }
}
