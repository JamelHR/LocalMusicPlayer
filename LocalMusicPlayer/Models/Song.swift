import Foundation
import SwiftUI

/// 一首本地歌曲的元数据
struct Song: Identifiable, Hashable {
    let id: UUID
    let url: URL
    let title: String
    let artist: String
    let album: String
    let duration: TimeInterval
    let artworkData: Data?
    let lyrics: [LyricLine]
    let fileExtension: String

    init(
        id: UUID = UUID(),
        url: URL,
        title: String,
        artist: String,
        album: String,
        duration: TimeInterval,
        artworkData: Data?,
        lyrics: [LyricLine],
        fileExtension: String
    ) {
        self.id = id
        self.url = url
        self.title = title
        self.artist = artist
        self.album = album
        self.duration = duration
        self.artworkData = artworkData
        self.lyrics = lyrics
        self.fileExtension = fileExtension
    }

    var displayTitle: String { title.isEmpty ? url.deletingPathExtension().lastPathComponent : title }
    var displayArtist: String { artist.isEmpty ? "未知艺人" : artist }

    var artworkImage: UIImage? {
        guard let data = artworkData else { return nil }
        return UIImage(data: data)
    }

    var hasLyrics: Bool { !lyrics.isEmpty }
}

/// 单行歌词
struct LyricLine: Hashable, Identifiable {
    let id: UUID
    let time: TimeInterval
    let text: String

    init(time: TimeInterval, text: String) {
        self.id = UUID()
        self.time = time
        self.text = text
    }
}

/// 歌词解析器：支持 LRC 与纯文本
enum LyricParser {
    static func parse(_ raw: String) -> [LyricLine] {
        var lines: [LyricLine] = []
        let content = raw.replacingOccurrences(of: "\r\n", with: "\n")
                         .replacingOccurrences(of: "\r", with: "\n")
        let regex = try? NSRegularExpression(
            pattern: "\\[(\\d{1,2}):(\\d{1,2})(?:\\.(\\d{1,3}))?\\]",
            options: []
        )
        for line in content.split(separator: "\n") {
            let text = String(line)
            guard let regex else { continue }
            let range = NSRange(text.startIndex..<text.endIndex, in: text)
            let matches = regex.matches(in: text, options: [], range: range)
            guard !matches.isEmpty else { continue }
            // 提取纯歌词文本（去掉所有时间标签）
            var lyricText = text
            for match in matches.reversed() {
                guard let r = Range(match.range, in: text) else { continue }
                lyricText.removeSubrange(r)
            }
            lyricText = lyricText.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !lyricText.isEmpty else { continue }
            // 每个时间标签都对应一行
            for match in matches {
                guard let r = Range(match.range, in: text) else { continue }
                let timeStr = String(text[r])
                if let t = parseTime(timeStr) {
                    lines.append(LyricLine(time: t, text: lyricText))
                }
            }
        }
        // 若没有 LRC 时间标签，则当作纯文本按行展示
        if lines.isEmpty {
            let plain = content.split(separator: "\n")
            for (i, l) in plain.enumerated() {
                let t = String(l).trimmingCharacters(in: .whitespacesAndNewlines)
                if !t.isEmpty {
                    lines.append(LyricLine(time: Double(i) * 5, text: t))
                }
            }
        }
        return lines.sorted { $0.time < $1.time }
    }

    private static func parseTime(_ s: String) -> TimeInterval? {
        let cleaned = s.trimmingCharacters(in: CharacterSet(charactersIn: "[]"))
        let parts = cleaned.split(separator: ":")
        guard parts.count >= 2,
              let min = Int(parts[0]) else { return nil }
        let secParts = parts[1].split(separator: ".")
        guard let sec = Int(secParts[0]) else { return nil }
        var millis = 0
        if secParts.count > 1, let m = Int(secParts[1].padding(toLength: 3, withPad: "0", startingAt: 0)) {
            millis = m
        }
        return TimeInterval(min * 60 + sec) + TimeInterval(millis) / 1000.0
    }
}
