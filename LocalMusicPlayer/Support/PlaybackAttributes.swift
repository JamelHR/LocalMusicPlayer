import Foundation
import ActivityKit

/// 播放 Live Activity 属性（App 侧定义，与 Widget 扩展中的定义保持字段一致）
@available(iOS 16.1, *)
struct PlaybackAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        var title: String
        var artist: String
        var isPlaying: Bool
        var elapsed: TimeInterval
        var duration: TimeInterval
    }

    var artworkData: Data?
}
