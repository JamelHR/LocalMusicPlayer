import SwiftUI
import UniformTypeIdentifiers

/// 搜索页 + 文件导入入口
struct SearchView: View {
    @EnvironmentObject var library: MusicLibrary
    @EnvironmentObject var player: PlayerEngine
    @State private var searchText = ""
    @State private var showImporter = false

    private var results: [Song] {
        if searchText.isEmpty { return library.songs }
        return library.songs.filter {
            $0.displayTitle.localizedCaseInsensitiveContains(searchText) ||
            $0.displayArtist.localizedCaseInsensitiveContains(searchText)
        }
    }

    var body: some View {
        NavigationStack {
            Group {
                if library.songs.isEmpty {
                    emptyState
                } else {
                    List(results) { song in
                        SongRow(song: song)
                    }
                    .listStyle(.plain)
                }
            }
            .navigationTitle("搜索")
            .searchable(text: $searchText, prompt: "搜索音乐")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        showImporter = true
                    } label: {
                        Image(systemName: "square.and.arrow.down")
                    }
                }
            }
            .fileImporter(
                isPresented: $showImporter,
                allowedContentTypes: audioTypes,
                allowsMultipleSelection: true
            ) { result in
                switch result {
                case .success(let urls):
                    library.importFiles(urls)
                case .failure(let error):
                    print("import error: \(error)")
                }
            }
        }
    }

    private var audioTypes: [UTType] {
        [.mp3, .mpeg4Audio, .audio, .wav, .aiff]
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "music.note.list")
                .font(.system(size: 56))
                .foregroundStyle(.secondary)
            Text("音乐库为空")
                .font(.title3)
                .fontWeight(.semibold)
            Text("点击右上角按钮导入音频文件，\n或通过「文件」App 将音乐放入本应用文件夹")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Button {
                showImporter = true
            } label: {
                Text("导入音乐")
                    .font(.headline)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 12)
            }
            .buttonStyle(.borderedProminent)
            .tint(Color.accentColor)
        }
        .padding()
    }
}
