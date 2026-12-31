# BAE 0.2.14 · macOS 简体中文独立分发

从 [GitHub Release](https://github.com/dayumeida/BetterEffects/releases/tag/macos-0.2.14-zh-CN.1) 下载 [Apple 芯片版](https://github.com/dayumeida/BetterEffects/releases/download/macos-0.2.14-zh-CN.1/BAE-0.2.14-macOS-arm64-zh-CN.dmg) 或 [Intel 版](https://github.com/dayumeida/BetterEffects/releases/download/macos-0.2.14-zh-CN.1/BAE-0.2.14-macOS-x86_64-zh-CN.dmg)。如需核对下载文件，可使用本目录的 [SHA256SUMS.txt](SHA256SUMS.txt)。

本分支基于 [FELIXDAD/BetterEffects v0.2.14](https://github.com/FELIXDAD/BetterEffects/commit/6293902b54164057d024ef7569bd9843b9d41b78)。原作者为 [爱学习的LLLL（FELIXDAD）](https://github.com/FELIXDAD)。感谢作者和社区贡献者提供内置中文翻译。本次分发保留上游 Rust 源码和 Apache 2.0 许可。所作修改均在打包阶段完成。

- Apple 芯片版沿用上游 arm64 可执行文件。Intel 版从同一提交编译 `bae` 与 `bae-aex-runner`，目标为 `x86_64-apple-darwin`。
- 两个版本都设置了 `BAE_LANG=zh` 启动默认值。手动指定的界面语言优先。包内的 `files.json` 标记为独立分发，安装上游更新会替换签名和启动设置。
- 两个架构均已完成 Developer ID 签名、Apple 公证、票据粘附及 Gatekeeper 验证。安装包内保留 LICENSE、ThirdPartyNotices 和相应的 DISTRIBUTION.txt。

本次更新支持后台保存 .aep、保留 AE 渲染队列和解开预合成。详见[原作者发布说明](https://github.com/FELIXDAD/BetterEffects/releases/tag/v0.2.14)。

## 编译 Intel 版

在配有 Xcode 和 rustup 的 Mac 上，先将当前目录切换到本说明所在的目录。以下示例使用单独检出的干净上游源码。构建时使用 Rust 1.100.1、锁定的 Cargo 依赖、Release 配置和 ThinLTO，最低系统版本为 macOS 12。

```sh
WD="$(mktemp -d)"
git clone --depth 1 --branch v0.2.14 https://github.com/FELIXDAD/BetterEffects.git "$WD/source"
rustup target add --toolchain stable x86_64-apple-darwin
./build-intel.zsh "$WD"
```

构建脚本会先核对提交号，生成的两个程序位于 `$WD/target/x86_64-apple-darwin/release`。请用独立的临时目录保存 [上游 Apple 芯片版 DMG](https://github.com/FELIXDAD/BetterEffects/releases/download/v0.2.14/BAE-0.2.14-aarch64-macos.dmg)，按 `upstream.sha256` 核验，并从磁盘映像复制两份干净的 BAE.app 到不同的暂存目录。下例中 `ARM_APP` 和 `INTEL_APP` 分别指向这两个副本。

```sh
python3 manifest.py "$ARM_APP" --prepare
python3 manifest.py "$INTEL_APP" --prepare --intel-binaries "$WD/target/x86_64-apple-darwin/release"
```

## 打包和验证

重新分发前请按实际情况更改分发声明和安装背景中的签名身份。先用自己的 Developer ID 签名插件辅助程序，再签名外层应用，两者均启用 Hardened Runtime 和可信时间戳。仅辅助程序使用 `runner.entitlements`。完成应用公证和票据粘附后，分别运行以下检查。

```sh
python3 manifest.py "$ARM_APP"
python3 manifest.py --intel "$INTEL_APP"
```

使用 `xcrun swift Installer.swift` 生成 Apple 芯片版安装背景，Intel 版加 `--intel`。生成只读 DMG 后还要对磁盘映像单独签名、公证并粘附票据。签名时使用的证书、私钥和公证凭据均由分发者保管。重新签名会产生新的时间戳和文件校验值。

## 0.2.14 实测

在 Apple M1 Max 上用原生 arm64 和 Rosetta 2 的 x86_64 各跑一遍上游的 `t2.aep`、`t11.aep`、`t27.aep` 样例。两个架构读出的 JSON 逐字节相同。另存为 AE 26.x 工程并重读后，8 个合成、75 个图层、15 个效果的名称和数量一致。两版都通过了 1280 × 720 Metal 离屏渲染测试。上游渲染队列的 5 项源码测试已通过。另用含 Lumetri 调色的样例验证，两个版本另存后，渲染队列与输出模块数据均和原件逐字节一致。部分 Lumetri 调色参数暂不支持，外部 LUT 需另行加载，请对照原片检查画面。未在 Intel Mac 实机上验证，未做逐帧画面对比或全面第三方插件测试。
