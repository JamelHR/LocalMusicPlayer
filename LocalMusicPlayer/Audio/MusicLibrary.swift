import Foundation
import AVFoundation

/// 本地音乐库：扫描 App 沙盒 Documents 目录下的音频文件，解析元数据
final class MusicLibrary: ObservableObject {
    @Published private(set) var songs: [Song] = []
    @Published var isLoading = false

    private let fileManager = FileManager.default

    static let supportedExtensions: Set<String> = [
        "mp3", "m4a", "aac", "alac", "flac", "wav", "aiff", "aif", "ogg", "opus", "caf", "wma"
    ]

    var documentsURL: URL {
        let paths = fileManager.urls(for: .documentDirectory, in: .userDomainMask)
        return paths[0]
    }

    var musicFolderURL: URL {
        let folder = documentsURL.appendingPathComponent("音乐", isDirectory: true)
        return folder
    }

    /// 确保音乐文件夹存在
    func ensureMusicFolder() {
        let folder = musicFolderURL
        if !fileManager.fileExists(atPath: folder.path) {
            try? fileManager.createDirectory(at: folder, withIntermediateDirectories: true)
        }
    }

    /// 首次启动时将内置演示歌曲复制到 Documents/音乐 目录
    func seedDemoSongsIfNeeded() {
        ensureMusicFolder()
        let folder = musicFolderURL
        let seededMarker = folder.appendingPathComponent(".seeded")
        guard !fileManager.fileExists(atPath: seededMarker.path) else { return }

        // 演示歌曲可能位于 bundle 根目录或 DemoMusic 子目录
        var bundleURLs: [URL] = []
        if let root = Bundle.main.resourceURL {
            bundleURLs.append(root)
            bundleURLs.append(root.appendingPathComponent("DemoMusic", isDirectory: true))
        }
        for bundleURL in bundleURLs {
            let keys: [URLResourceKey] = [.isRegularFileKey]
            if let enumerator = fileManager.enumerator(at: bundleURL, includingPropertiesForKeys: keys) {
                for case let url as URL in enumerator {
                    let ext = url.pathExtension.lowercased()
                    guard ext == "wav" || ext == "lrc" || ext == "mp3" || ext == "m4a" || ext == "png" || ext == "jpg" else { continue }
                    let dst = folder.appendingPathComponent(url.lastPathComponent)
                    if !fileManager.fileExists(atPath: dst.path) {
                        try? fileManager.copyItem(at: url, to: dst)
                    }
                }
            }
        }
        try? Data("seeded".utf8).write(to: seededMarker)
    }

    /// 扫描音乐目录
    func scan() {
        ensureMusicFolder()
        seedDemoSongsIfNeeded()
        isLoading = true
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self else { return }
            let found = self.enumerateAudioFiles(in: self.musicFolderURL)
            let parsed = found.compactMap { self.parseSong(at: $0) }
            let sorted = parsed.sorted { $0.title.localizedStandardCompare($1.title) == .orderedAscending }
            DispatchQueue.main.async {
                self.songs = sorted
                self.isLoading = false
            }
        }
    }

    private func enumerateAudioFiles(in folder: URL) -> [URL] {
        var result: [URL] = []
        let keys: [URLResourceKey] = [.isRegularFileKey, .isDirectoryKey]
        guard let enumerator = fileManager.enumerator(
            at: folder,
            includingPropertiesForKeys: keys,
            options: [.skipsHiddenFiles]
        ) else { return result }
        for case let url as URL in enumerator {
            let ext = url.pathExtension.lowercased()
            if Self.supportedExtensions.contains(ext) {
                result.append(url)
            }
        }
        return result
    }

    private func parseSong(at url: URL) -> Song? {
        let asset = AVURLAsset(url: url)
        let duration = CMTimeGetSeconds(asset.duration)
        guard duration.isFinite, duration > 0 else { return nil }

        var title = ""
        var artist = ""
        var album = ""
        var artworkData: Data?
        var lyricsText: String?

        let metadata = asset.commonMetadata
        for item in metadata {
            guard let key = item.commonKey else { continue }
            switch key {
            case .commonKeyTitle: title = item.stringValue ?? ""
            case .commonKeyArtist: artist = item.stringValue ?? ""
            case .commonKeyAlbumName: album = item.stringValue ?? ""
            case .commonKeyArtwork: artworkData = item.dataValue
            default: break
            }
        }
        // FLAC 等格式的歌词可能存放在自定义字段
        for item in asset.metadata {
            if let key = item.key as? String,
               key.lowercased().contains("lyric") {
                lyricsText = item.stringValue ?? item.dataValue.flatMap { String(data: $0, encoding: .utf8) }
            }
        }

        // 尝试读取同名 .lrc 文件
        if lyricsText == nil {
            let lrcURL = url.deletingPathExtension().appendingPathExtension("lrc")
            if let data = try? Data(contentsOf: lrcURL),
               let text = String(data: data, encoding: .utf8) {
                lyricsText = text
            }
        }

        let lyrics = lyricsText.map { LyricParser.parse($0) } ?? []

        return Song(
            url: url,
            title: title,
            artist: artist,
            album: album,
            duration: duration,
            artworkData: artworkData,
            lyrics: lyrics,
            fileExtension: url.pathExtension.lowercased()
        )
    }

    /// 通过文件共享导入文件
    func importFiles(_ urls: [URL]) {
        ensureMusicFolder()
        let folder = musicFolderURL
        for src in urls {
            let dst = folder.appendingPathComponent(src.lastPathComponent)
            do {
                if fileManager.fileExists(atPath: dst.path) {
                    try fileManager.removeItem(at: dst)
                }
                try fileManager.copyItem(at: src, to: dst)
            } catch {
                print("import failed: \(error)")
            }
        }
        scan()
    }

    /// 是否位于 Documents 目录内（沙盒可读）
    func isSongInLibrary(_ song: Song) -> Bool {
        song.url.path.hasPrefix(documentsURL.path) || song.url.path.hasPrefix(musicFolderURL.path)
    }
}
