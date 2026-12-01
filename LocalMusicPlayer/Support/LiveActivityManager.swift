import Foundation
import ActivityKit

/// 灵动岛管理器：播放时启动 Live Activity，显示封面+歌曲信息
@available(iOS 16.1, *)
final class LiveActivityManager {
    static let shared = LiveActivityManager()
    private var currentActivity: Activity<PlaybackAttributes>?

    func start(title: String, artist: String, artworkData: Data?, duration: TimeInterval) {
        let attributes = PlaybackAttributes(artworkData: artworkData)
        let state = PlaybackAttributes.ContentState(
            title: title, artist: artist, isPlaying: true, elapsed: 0, duration: duration
        )
        do {
            let activity = try Activity.request(
                attributes: attributes,
                contentState: state,
                pushType: nil
            )
            currentActivity = activity
        } catch {
            print("Live Activity start failed: \(error)")
        }
    }

    func update(title: String, artist: String, isPlaying: Bool, elapsed: TimeInterval, duration: TimeInterval) {
        let state = PlaybackAttributes.ContentState(
            title: title, artist: artist, isPlaying: isPlaying, elapsed: elapsed, duration: duration
        )
        Task {
            await currentActivity?.update(using: state)
        }
    }

    func end() {
        Task {
            await currentActivity?.end(dismissalPolicy: .immediate)
            currentActivity = nil
        }
    }
}
