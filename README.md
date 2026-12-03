# 奶油风扇精灵v1.0beta

让电脑的忙与闲，变成桌面上一只会转、会换表情的小风扇。

一个 macOS 桌面陪伴应用：角色随 CPU 负载改变动画，鼠标悬停即可查看真实 CPU、内存和资源占用前三名。支持奶油、银蓝金属、像素打工仔、蓬松羊毛毡四套皮肤。

![四套桌面皮肤](docs/images/skins.png)

## 功能

- 悬停查看资源，点击固定面板，拖动移动，自动保存位置。
- 每两秒后台采样，显示整机 CPU、已用内存和应用排行，支持 CPU / 内存排序。
- 合并同一应用的可读取辅助进程。
- 角色与面板同步换肤，重启记住选择。
- 菜单栏支持显示、隐藏、换肤、固定面板、打开系统活动监视器与退出。
- 尊重减少动态效果设置；隐藏角色暂停旋转，休眠暂停采样。

角色动画映射 CPU 负载，**不读取硬件风扇 RPM，也不控制硬件风扇**。资源排行用于查看当前负载，并不证明风扇噪声的具体原因。

## 下载安装

[下载奶油风扇精灵v1.0beta（通用版 DMG）](https://github.com/whaler2030/why-is-my-fan-running/releases/download/v0.2.1-beta.1/FanCompanion-0.2.1-beta.1-universal.dmg) · [发布说明](https://github.com/whaler2030/why-is-my-fan-running/releases/tag/v0.2.1-beta.1) · [安装说明](docs/INSTALL.txt)

适用于 macOS 13+，包内包含 Intel x86_64 与 M 系列 arm64。双击 DMG，将应用拖到 Applications，再从「应用程序」打开。无需安装 Xcode 或自行编译。

**当前是未公证测试版**：只有本地 ad-hoc 签名，没有 Developer ID 签名及 Apple 公证，首次打开可能被系统拦截。请先阅读安装说明，自行确认来源后决定是否允许运行；无需关闭 Gatekeeper 或 SIP。Intel Mac 已做 GUI 实测，M 系列完成交叉编译，实机运行仍欢迎反馈。

## macOS 原生应用

项目：[`fan-companion-macos`](fan-companion-macos/README.md)。

需要 macOS 13 或更新版本、Swift 6 工具链及 macOS SDK，可使用 Xcode 或匹配的命令行工具。

```sh
git clone https://github.com/whaler2030/why-is-my-fan-running.git
cd why-is-my-fan-running/fan-companion-macos
swift test
bash scripts/build-app.sh
open build/奶油风扇精灵.app
```

构建后可将 `.app` 拖到「应用程序」。脚本会检查四套素材，默认构建当前 Mac 架构并做本地临时签名。制作双架构应用与 DMG：

```sh
bash scripts/build-app.sh release universal
bash scripts/package-dmg.sh v0.2.1-beta.1
```

安装包及 SHA-256 文件输出到 `fan-companion-macos/dist/`。如本机已配置 Developer ID，可通过 `FAN_SIGN_IDENTITY` 指定证书；公证仍需 Apple 开发者账户及独立公证步骤。此测试版未公证。

支持真实 CPU / 内存监测、应用及辅助进程合并排行、悬停显示、点击固定、拖动移动、菜单栏入口，以及打开系统活动监视器。动画根据 CPU 负载变化；不读取或控制硬件风扇 RPM。

## 设计原型

项目：[`fan-companion`](fan-companion/README.md)。

浏览器交互预览用于验证所选奶油色 / 鼠尾草绿角色与界面，使用示例数据。

```sh
cd fan-companion
npm ci
npm run dev
```

构建与路由测试：`npm run build`、`npm run test:sites`。网页不会读取本机实际进程，真实监测位于 macOS 原生应用。

## 项目结构

```text
fan-companion-macos/
  Sources/FanCompanion/    AppKit / SwiftUI 角色与面板
  Sources/FanMetrics/      采样、计算与应用分组
  Sources/CSystemMetrics/  只读 Mach / libproc 接口
  Sources/FanMetricsProbe/ 本地资源测量工具
  Assets/                 四套分层角色、字体与许可
  Tests/                  指标边界测试
  scripts/                构建与性能测量
fan-companion/            React / Vite 网页原型
docs/                     公开预览与验证说明
```

## 数据与隐私

原生监测使用 macOS 公开只读 Mach / libproc API，在本机完成，不需要管理员权限。应用没有遥测、上传、后台网络服务或自动添加开机启动项。

CPU 按整机所有逻辑核心容量归一化为 0–100%，与活动监视器按单个核心计算的单进程百分比不同。系统保护、已退出或无法读取的进程会跳过，榜单仅覆盖可读取进程。角色使用 Core Animation 连续合成，不逐帧刷新 SwiftUI。

本地测试、测量方法及限制见 [验证说明](docs/VERIFICATION.md)。

## 开源与素材

项目代码及项目内生成的角色素材使用 [MIT License](LICENSE)。字体和第三方库保留原有许可，见 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)。角色素材由 ImageGen 辅助生成，应用运行时无需调用生成服务。

公开仓库包含构建所需的代码、测试与素材。个人提供的材质参考照片、本机实时进程截图、日志、依赖缓存和构建产物保留在本机，不纳入提交。

欢迎通过 Issue 分享反馈，或通过 PR 改进皮肤、可访问性和平台兼容性。
