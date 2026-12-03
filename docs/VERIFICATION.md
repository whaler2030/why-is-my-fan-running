# 验证说明

本地验证环境：macOS 26.5.2、Swift 6.3.2、Intel x86_64、8 个逻辑核心。当前原生应用版本 0.2.1。

## 原生应用

```sh
cd fan-companion-macos
swift test
bash scripts/build-app.sh
open build/奶油风扇精灵.app
```

已验证 release 构建、plist、本地临时签名及实际启动。指标测试覆盖首次 CPU 基线、计数器回绕、逻辑核心归一化、计数器重置、PID 重用、辅助进程合并和内存统计边界。

本地交互检查覆盖悬停、固定/收起、拖动、CPU/内存排序、四皮肤切换、选择记忆、活动监视器入口，以及新版羊毛毡与奶油之间的层级/遮罩恢复。

## 性能测量

应用运行时，在原生项目目录使用：

```sh
python3 scripts/profile-app.py --label panel-closed --seconds 15
python3 scripts/profile-app.py --label panel-open --seconds 15
```

运行前先将面板置于对应状态。脚本只测量应用进程的 CPU 时间差和内存，不改变 UI。一次羊毛毡第二版的 15 秒观察中，面板收起/打开时物理占用均约 35 MB，CPU 约为单个逻辑核心的 2.58% / 1.67%，即当时 8 核整机容量的 0.32% / 0.21%。

这些是短窗口观察，不是长期功耗保证；结果随机器、系统负载、缓存和内存压力变化，不包含 WindowServer / GPU 合成成本。本机原始日志不随仓库发布。

## 网页原型

```sh
cd fan-companion
npm ci
npm run build
npm run test:sites
```

网页交互使用明确标注的示例数据；真实系统监测仅在原生应用中进行。

## 后续平台覆盖

Apple Silicon 实机运行、Developer ID 签名/公证、跨机器安装、多显示器、系统休眠/唤醒和长时间运行仍需更多覆盖。代码包含休眠、唤醒和减少动态效果处理器，未完成覆盖不作为已验证能力宣称。

## 开源发布前检查（2026-12-03）

- 原生指标测试：5 项通过，0 失败。
- 网页生产构建通过；静态路由与打包测试：4 项通过，0 失败。
- 浏览器复查了替换为 Phosphor 图标后的实际页面、活动监视器示例弹窗和 Escape 关闭。
- 待提交清单已扫描凭据格式、本机绝对路径，以及参考照片、日志、依赖缓存和构建产物；未纳入这些本机数据。

## 奶油风扇精灵v1.0beta（2026-12-03）

- `v0.2.1-beta.1` 为未公证测试版；使用 ad-hoc 本地签名，没有 Developer ID 签名或 Apple 公证。
- release 分别编译 x86_64 / arm64，合成 Universal 二进制；`lipo` 确认双架构，两个架构的最低系统版本均为 macOS 13.0。
- 检查二进制仅依赖系统框架与系统动态库；两个架构的严格签名验证通过。
- DMG 完整性验证与 SHA-256 校验通过；挂载后确认应用、Applications 链接、实际版本安装说明和 MIT 许可均存在。
- 在 Intel Mac 上直接从只读 DMG 启动，验证实时 CPU / 内存资源面板和羊毛毡皮肤切换。arm64 为交叉编译验证，尚未在 M 系列 Mac 上运行。
- DMG 内应用在羊毛毡、面板收起状态下观察 15 秒：物理占用约 33 MB，CPU 约单个逻辑核心 1.35%（本机 8 核整机容量约 0.17%）。同样不包含 WindowServer / GPU 合成成本。
- 安装包 SHA-256：`f8c16f287be07e1df7dad400ceaa220adbbe88dcb6c16e399aa3837c37d4ade7`。

构建命令：`bash fan-companion-macos/scripts/package-dmg.sh v0.2.1-beta.1`。产物和本机验证记录不纳入源代码仓库；DMG 与校验文件由 GitHub Releases 分发。
