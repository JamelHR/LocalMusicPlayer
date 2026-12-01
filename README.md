# 本地音乐播放器 (LocalMusicPlayer)

一款 iOS 本地音乐播放器，UI 与交互参考 Apple Music（iOS 17），支持多格式音频、歌词显示、灵动岛、120Hz ProMotion。

## 功能特性

- **多格式支持**：MP3 / M4A(AAC·ALAC) / FLAC / WAV / AIFF / OGG / CAF 等（基于 AVFoundation）
- **本地音乐库**：不依赖 Apple Music 资料库，音乐存放于 App 沙盒「文件」App 中的「音乐」文件夹，支持从文件导入
- **Apple Music 风格 UI**：
  - 资料库页（红图标菜单 + 最近添加）
  - 歌曲列表页（大标题 + 搜索 + 播放/随机播放）
  - 沉浸式歌词页（封面色渐变背景 + 逐行歌词高亮 + 进度 + 控制 + 音量）
- **胶囊迷你播放器底栏**：封面 + 歌名 + 上一首/播放/下一首
- **下拉展开动画**：从底部升起大圆角全屏播放器卡片，顶部 grabber 指示条，支持下拉收起
- **灵动岛 Live Activity**：播放信息 + 歌曲封面上动态岛 / 锁屏实时活动
- **120Hz ProMotion**：CADisplayLink 高刷新率适配
- **黑白 App 图标**：黑色背景 + 白色音符（Apple Music 风格）
- **后台播放** + 锁屏/控制中心控制

## 音乐存放位置

安装后，通过「文件」App → 本应用文件夹 → `音乐` 子文件夹放入音乐文件；或在 App 内「搜索」页右上角导入。首次启动会自动内置 3 首演示曲目（含歌词）。

## 构建打包（GitHub Actions）

仓库配置了 `.github/workflows/build.yml`：

1. 推送到 GitHub 仓库 `main` 分支，或手动触发 `workflow_dispatch`
2. 在 macOS runner 上用 XcodeGen 生成工程、`xcodebuild archive` 编译
3. 产出 **未签名 IPA**（`LocalMusicPlayer-unsigned.ipa`），作为 artifact 下载

### 本地构建（Xcode）

```bash
brew install xcodegen
xcodegen generate
open LocalMusicPlayer.xcodeproj
```

在 Xcode 中选真机运行（需开发者签名），或按需导出 IPA。

### TrollStore（巨魔）安装

本项目产物为未签名 IPA，可直接用 TrollStore 安装（适用于 iOS 17.3.1 等已安装巨魔的设备）：

1. 下载 GitHub Actions 产出的 `LocalMusicPlayer-unsigned.ipa`
2. 通过 TrollStore 的「Install IPA」导入安装

## 技术栈

- SwiftUI + AVFoundation + MediaPlayer + ActivityKit + WidgetKit
- 最低系统：iOS 16.0（灵动岛功能需 iOS 16.1+，ProMotion 需 120Hz 设备）

## 目录结构

```
LocalMusicPlayer/
├── project.yml                 # XcodeGen 工程定义
├── .github/workflows/build.yml # CI 打包
├── LocalMusicPlayer/
│   ├── LocalMusicPlayerApp.swift
│   ├── Models/Song.swift       # 数据模型 + 歌词解析
│   ├── Audio/                  # 音乐库扫描 + 播放引擎
│   ├── Views/                  # UI 视图
│   ├── Support/                # 灵动岛管理器 + Info.plist
│   ├── Resources/DemoMusic/    # 内置演示音乐
│   └── Assets.xcassets/        # 图标资源
└── DynamicIsland/              # 灵动岛 Widget 扩展
```
