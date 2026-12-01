import SwiftUI

/// 空音乐库提示视图
struct EmptyLibraryView: View {
    @EnvironmentObject var library: MusicLibrary

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "music.note.list")
                .font(.system(size: 48))
                .foregroundStyle(.secondary)
            Text("暂无音乐")
                .font(.headline)
            Text("通过「文件」App 将音乐文件放入\n本应用的「音乐」文件夹，或在搜索页导入")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Button("重新扫描") {
                library.scan()
            }
            .buttonStyle(.bordered)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
    }
}
