import Foundation
import AVFoundation
import MediaPlayer
import Combine
import UIKit

/// 播放引擎：基于 AVPlayer，支持后台播放、锁屏/控制中心、播放进度
final class PlayerEngine: NSObject, ObservableObject {
    static let shared = PlayerEngine()

    @Published var currentSong: Song?
    @Published var queue: [Song] = []
    @Published var isPlaying = false
    @Published var currentTime: TimeInterval = 0
    @Published var duration: TimeInterval = 0
    @Published var repeatMode: RepeatMode = .off
    @Published var shuffleMode: Bool = false

    enum RepeatMode {
        case off, all, one
    }

    private var player: AVPlayer?
    private var timeObserver: Any?
    private var periodicObserver: Any?
    private var audioSessionConfigured = false
    private var cancellables = Set<AnyCancellable>()

    override init() {
        super.init()
        configureAudioSession()
        setupRemoteCommandCenter()
        setupPeriodicObserver()
    }

    // MARK: - Audio Session

    private func configureAudioSession() {
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.playback, mode: .default, options: [])
            try session.setActive(true)
            audioSessionConfigured = true
        } catch {
            print("audio session error: \(error)")
        }
    }

    // MARK: - Playback Control

    func play(_ song: Song) {
        if currentSong?.id == song.id {
            togglePlay()
            return
        }
        // 若队列中不包含该歌曲，则建立单曲队列
        if !queue.contains(song) {
            queue = [song]
        }
        currentSong = song
        loadAndPlay(song)
    }

    func playQueue(_ songs: [Song], startAt index: Int) {
        queue = songs
        guard index >= 0, index < songs.count else { return }
        currentSong = songs[index]
        loadAndPlay(songs[index])
    }

    private func loadAndPlay(_ song: Song) {
        let item = AVPlayerItem(url: song.url)
        player?.pause()
        player = AVPlayer(playerItem: item)
        duration = song.duration
        currentTime = 0
        addTimeObserver()
        observeItemEnd(item)
        player?.play()
        isPlaying = true
        updateNowPlayingInfo()
        if #available(iOS 16.1, *) {
            startLiveActivity(for: song)
        }
    }

    func togglePlay() {
        guard let player else { return }
        if player.timeControlStatus == .playing {
            player.pause()
            isPlaying = false
        } else {
            player.play()
            isPlaying = true
        }
        updateNowPlayingInfo()
    }

    func pause() {
        player?.pause()
        isPlaying = false
        updateNowPlayingInfo()
    }

    func seek(to time: TimeInterval) {
        let cm = CMTime(seconds: time, preferredTimescale: 600)
        player?.seek(to: cm, toleranceBefore: .zero, toleranceAfter: .zero)
        currentTime = time
        updateNowPlayingInfo()
    }

    func next() {
        guard !queue.isEmpty else { return }
        guard let current = currentSong,
              let idx = queue.firstIndex(of: current) else { return }
        if shuffleMode {
            playRandom()
            return
        }
        let nextIdx = idx + 1
        if nextIdx < queue.count {
            let song = queue[nextIdx]
            currentSong = song
            loadAndPlay(song)
        } else if repeatMode == .all {
            let song = queue[0]
            currentSong = song
            loadAndPlay(song)
        } else {
            // 队列末尾，停止
            player?.pause()
            isPlaying = false
        }
    }

    func previous() {
        guard !queue.isEmpty else { return }
        guard let current = currentSong,
              let idx = queue.firstIndex(of: current) else { return }
        // 超过 3 秒则重播当前曲目
        if currentTime > 3 {
            seek(to: 0)
            return
        }
        let prevIdx = idx - 1
        if prevIdx >= 0 {
            let song = queue[prevIdx]
            currentSong = song
            loadAndPlay(song)
        } else {
            seek(to: 0)
        }
    }

    private func playRandom() {
        guard !queue.isEmpty else { return }
        let candidates = queue.filter { $0.id != currentSong?.id }
        let pool = candidates.isEmpty ? queue : candidates
        let song = pool.randomElement()!
        currentSong = song
        loadAndPlay(song)
    }

    private func addTimeObserver() {
        if let periodicObserver { player?.removeTimeObserver(periodicObserver) }
        periodicObserver = player?.addPeriodicTimeObserver(
            forInterval: CMTime(seconds: 0.1, preferredTimescale: 600),
            queue: .main
        ) { [weak self] time in
            guard let self else { return }
            self.currentTime = CMTimeGetSeconds(time)
            if #available(iOS 16.1, *) {
                self.syncLiveActivity()
            }
        }
    }

    private func observeItemEnd(_ item: AVPlayerItem) {
        NotificationCenter.default.publisher(for: .AVPlayerItemDidPlayToEndTime, object: item)
            .sink { [weak self] _ in
                guard let self else { return }
                if self.repeatMode == .one {
                    self.seek(to: 0)
                    self.player?.play()
                } else {
                    self.next()
                }
            }
            .store(in: &cancellables)
    }

    private func setupPeriodicObserver() {
        // 兜底：若移除 addTimeObserver 未生效
    }

    // MARK: - Live Activity (灵动岛)

    @available(iOS 16.1, *)
    private func startLiveActivity(for song: Song) {
        LiveActivityManager.shared.end()
        LiveActivityManager.shared.start(
            title: song.displayTitle,
            artist: song.displayArtist,
            artworkData: song.artworkData,
            duration: song.duration
        )
    }

    @available(iOS 16.1, *)
    private func syncLiveActivity() {
        guard let song = currentSong else { return }
        LiveActivityManager.shared.update(
            title: song.displayTitle,
            artist: song.displayArtist,
            isPlaying: isPlaying,
            elapsed: currentTime,
            duration: duration
        )
    }

    // MARK: - Now Playing / Lock Screen

    private func updateNowPlayingInfo() {
        guard let song = currentSong else { return }
        var info: [String: Any] = [
            MPMediaItemPropertyTitle: song.displayTitle,
            MPMediaItemPropertyArtist: song.displayArtist,
            MPMediaItemPropertyAlbumTitle: song.album,
            MPMediaItemPropertyPlaybackDuration: duration,
            MPNowPlayingInfoPropertyElapsedPlaybackTime: currentTime,
            MPNowPlayingInfoPropertyPlaybackRate: isPlaying ? 1.0 : 0.0
        ]
        if let data = song.artworkData,
           let image = UIImage(data: data) {
            let artwork = MPMediaItemArtwork(boundsSize: image.size) { _ in image }
            info[MPMediaItemPropertyArtwork] = artwork
        }
        MPNowPlayingInfoCenter.default().nowPlayingInfo = info
    }

    private func setupRemoteCommandCenter() {
        let center = MPRemoteCommandCenter.shared()
        center.playCommand.addTarget { [weak self] _ in
            self?.togglePlay()
            return .success
        }
        center.pauseCommand.addTarget { [weak self] _ in
            self?.pause()
            return .success
        }
        center.nextTrackCommand.addTarget { [weak self] _ in
            self?.next()
            return .success
        }
        center.previousTrackCommand.addTarget { [weak self] _ in
            self?.previous()
            return .success
        }
        center.changePlaybackPositionCommand.addTarget { [weak self] event in
            guard let e = event as? MPChangePlaybackPositionCommandEvent else { return .commandFailed }
            self?.seek(to: e.positionTime)
            return .success
        }
    }
}
