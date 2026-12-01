import SwiftUI
import UIKit
import QuartzCore
import AVFoundation
import MediaPlayer

/// 沉浸式正在播放页：封面色渐变背景 + 逐行歌词高亮 + 进度 + 控制 + 音量（120Hz ProMotion）
struct NowPlayingView: View {
    @EnvironmentObject var player: PlayerEngine
    @State private var volume: Float = AVAudioSession.sharedInstance().outputVolume

    var body: some View {
        ZStack {
            if let song = player.currentSong {
                CoverBackground(artworkData: song.artworkData)
            } else {
                Color.black.ignoresSafeArea()
            }

            VStack(spacing: 0) {
                header
                Spacer()
                artworkAndInfo
                Spacer()
                lyricsSection
                progressSection
                controls
                volumeSection
                bottomActions
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 8)
        }
        .preferredColorScheme(.dark)
        .onAppear { ProMotionManager.shared.enableHighRefresh() }
        .onDisappear { ProMotionManager.shared.restore() }
    }

    private var header: some View {
        HStack {
            Button {
                // 返回由外层 fullScreenCover 控制
            } label: {
                Image(systemName: "chevron.down")
                    .font(.title3)
                    .foregroundStyle(.white)
            }
            Spacer()
            Text(player.currentSong?.album ?? "")
                .font(.caption)
                .foregroundStyle(.white.opacity(0.7))
            Spacer()
            Menu {
                Button {} label: { Label("前往艺人", systemImage: "mic") }
                Button {} label: { Label("前往专辑", systemImage: "square.stack") }
            } label: {
                Image(systemName: "ellipsis")
                    .font(.title3)
                    .foregroundStyle(.white)
            }
        }
        .padding(.top, 8)
    }

    private var artworkAndInfo: some View {
        VStack(spacing: 16) {
            if let song = player.currentSong {
                ArtworkView(data: song.artworkData, size: 260)
                    .cornerRadius(12)
                    .shadow(color: .black.opacity(0.4), radius: 20, y: 10)
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(song.displayTitle)
                            .font(.title3)
                            .fontWeight(.bold)
                            .foregroundStyle(.white)
                            .lineLimit(1)
                        Text(song.displayArtist)
                            .font(.subheadline)
                            .foregroundStyle(.white.opacity(0.7))
                            .lineLimit(1)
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
    }

    @ViewBuilder
    private var lyricsSection: some View {
        if let song = player.currentSong, song.hasLyrics {
            LyricsView(lyrics: song.lyrics, currentTime: player.currentTime)
                .frame(height: 150)
        } else {
            Text(player.currentSong == nil ? "" : "暂无歌词")
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.6))
                .frame(height: 80)
        }
    }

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

    private var bottomActions: some View {
        HStack {
            Button {} label: {
                Image(systemName: "quote.bubble")
                    .font(.title3)
                    .foregroundStyle(.white.opacity(0.85))
            }
            Spacer()
            Button {} label: {
                Image(systemName: "airplayaudio")
                    .font(.title3)
                    .foregroundStyle(.white.opacity(0.85))
            }
            Spacer()
            Button {} label: {
                Image(systemName: "list.bullet")
                    .font(.title3)
                    .foregroundStyle(.white.opacity(0.85))
            }
        }
        .padding(.top, 16)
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
