import SwiftUI

/// 专辑列表（按专辑分组）
struct AlbumListView: View {
    @EnvironmentObject var library: MusicLibrary
    @EnvironmentObject var player: PlayerEngine

    private var albums: [(name: String, songs: [Song])] {
        let grouped = Dictionary(grouping: library.songs) { $0.album.isEmpty ? "未知专辑" : $0.album }
        return grouped
            .map { (name: $0.key, songs: $0.value) }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    var body: some View {
        List {
            ForEach(albums, id: \.name) { album in
                Section {
                    ForEach(album.songs) { song in
                        SongRow(song: song)
                    }
                } header: {
                    HStack {
                        if let first = album.songs.first {
                            ArtworkView(data: first.artworkData, size: 40).cornerRadius(4)
                        }
                        Text(album.name).font(.headline)
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("专辑")
        .navigationBarTitleDisplayMode(.large)
    }
}

/// 艺人列表（按艺人分组）
struct ArtistListView: View {
    @EnvironmentObject var library: MusicLibrary

    private var artists: [(name: String, songs: [Song])] {
        let grouped = Dictionary(grouping: library.songs) { $0.displayArtist }
        return grouped
            .map { (name: $0.key, songs: $0.value) }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    var body: some View {
        List {
            ForEach(artists, id: \.name) { artist in
                Section {
                    ForEach(artist.songs) { song in
                        SongRow(song: song)
                    }
                } header: {
                    Text(artist.name).font(.headline)
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("艺人")
        .navigationBarTitleDisplayMode(.large)
    }
}
