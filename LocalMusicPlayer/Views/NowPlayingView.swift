import SwiftUI
import UIKit
import QuartzCore
import AVFoundation
import MediaPlayer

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
        }
        .animation(.easeInOut(duration: 0.3), value: showLyrics)
        .preferredColorScheme(.dark)
        .onAppear { ProMotionManager.shared.enableHighRefresh() }
        .onDisappear { ProMotionManager.shared.restore() }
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
            Slider(
                value: Binding(
                    get: { player.currentTime },
                    set: { player.seek(to: $0) }
                ),
                in: 0...max(player.duration, 1)
            )
            .tint(.white)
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
            Image(systemName: "speaker.fill")
                .font(.caption)
                .foregroundStyle(.white.opacity(0.8))
            Slider(
                value: Binding(
                    get: { Double(volume) },
                    set: { v in
                        volume = Float(v)
                        setVolume(Float(v))
                    }
                ),
                in: 0...1
            )
            .tint(.white)
            Image(systemName: "speaker.wave.2.fill")
                .font(.caption)
                .foregroundStyle(.white.opacity(0.8))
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
