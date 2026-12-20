# Mac Mouse Highlighter · Unofficial Community Build

This community-maintained fork of [Mac Cursor Highlighter Thingy](https://github.com/nikhilbhansali/mac-mouse-highlighter) by **Nikhil Bhansali** highlights the pointer and animates clicks on macOS. This distribution is maintained independently of upstream.

## Download and install

[Release v1.0.0-community.1](https://github.com/miaowenhai22/mac-mouse-highlighter/releases/tag/v1.0.0-community.1) · [DMG](https://github.com/miaowenhai22/mac-mouse-highlighter/releases/download/v1.0.0-community.1/MouseHighlighter-v1.0.0-community.1-universal-x86_64-arm64.dmg) · [ZIP](https://github.com/miaowenhai22/mac-mouse-highlighter/releases/download/v1.0.0-community.1/MouseHighlighter-v1.0.0-community.1-universal-x86_64-arm64.zip) · [SHA256SUMS](https://github.com/miaowenhai22/mac-mouse-highlighter/releases/download/v1.0.0-community.1/MouseHighlighter-v1.0.0-community.1-universal-x86_64-arm64-SHA256SUMS)

1. Download the DMG or ZIP and the checksum file. Compare the corresponding entry with the output of `shasum -a 256` followed by the downloaded archive path.
2. Quit other mouse highlighters. Open the disk image or extract the ZIP, then copy **MouseHighlighter-Community-Preview.app** into Applications. The local preview name is retained to keep this app separate from the original.
3. Launch the app. Use its circular menu bar icon to control highlighting and click effects. Control–Option–Command–H toggles highlighting.

The app is locally **ad-hoc signed**, without Developer ID or Apple notarization. Gatekeeper may block downloaded copies. Verify the source and checksums before opening. Keep macOS security protections enabled.

## What changed

- Restore the current pointer position on launch, after rebuilding display overlays and when re-enabling highlighting. See [upstream PR #4](https://github.com/nikhilbhansali/mac-mouse-highlighter/pull/4).
- Advance click ripples on the main run loop using elapsed time. Apply 30/60 FPS changes during animation. Thanks to **dviersel** for [PR #1](https://github.com/nikhilbhansali/mac-mouse-highlighter/pull/1), adapted here with additional timing and regression coverage.

Tested on **Intel x86_64, macOS 12.7.6, Xcode 14.2** with a Retina display and a 1× external display. Automated tests ran with the external display above the built-in Retina display. In follow-up hands-on testing, the maintainer reported no issues with the external display below, to the left or to the right, after unplugging and reconnecting it, or after putting the Mac to sleep and waking it. The Universal binary includes arm64, which has not been run on Apple Silicon. We did not reproduce the older persistent vertical offset on the upstream baseline.

[Community source](https://github.com/miaowenhai22/mac-mouse-highlighter/tree/release/community-preview) · [Original documentation](https://github.com/nikhilbhansali/mac-mouse-highlighter/blob/385412eeb4c75b272a19b4eda1d7ae739c8f7b85/README.md) · [MIT license](LICENSE)

## 中文说明

这是基于 Nikhil Bhansali 原项目独立维护的非官方社区版。启动、显示器配置变化及重新启用时会恢复指针位置。感谢 dviersel 提供波纹残留修复思路，本版还调整了 30/60 FPS 动画计时和动态切换。

实测环境为 Intel Mac、macOS 12.7.6。自动化测试覆盖了外接屏在上方的实机布局。维护者随后手动验证了外接屏在下方、左侧和右侧的布局，以及实际拔插显示器和 Mac 休眠唤醒，均未发现异常。Apple Silicon 尚未实机验证。

下载上方 DMG 或 ZIP 并核对校验值，退出旧版，打开镜像或解压后将应用复制到“应用程序”。本版仅使用本地临时签名，未经 Apple 公证，系统可能拦截下载的应用。请保持系统安全保护开启。
