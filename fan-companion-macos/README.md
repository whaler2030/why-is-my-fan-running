# 奶油风扇精灵v1.0beta

可拖动的桌面风扇角色，悬停显示实时资源面板，点击固定面板。支持奶油、银蓝金属、像素打工仔和羊毛毡四套分层皮肤。

## 使用

构建完成的应用在 `build/奶油风扇精灵.app`，双击即可在本机运行。

直接下载安装包：[奶油风扇精灵v1.0beta](https://github.com/whaler2030/why-is-my-fan-running/releases/tag/v0.2.1-beta.1)。当前为未公证测试版；安装步骤、Intel / M 系列说明与首次打开提示见 [`../docs/INSTALL.txt`](../docs/INSTALL.txt)。

- 悬停角色：查看整机 CPU、已用内存和占用前三名。
- 点击角色或图钉：固定 / 取消固定资源面板。
- 拖动角色：移动位置，退出后保留。
- 切换 CPU / 内存：按对应资源排序。
- 面板底部“换肤”、右键角色或菜单栏的“更换皮肤”：选择四套皮肤，角色和面板一起切换，重启后保留选择。
- “打开活动监视器”：打开真正的 macOS 活动监视器。
- 右键角色或菜单栏风扇：显示、隐藏、固定面板或退出。

## 数据口径

- 每 2 秒后台采样。CPU 首次读取需要两个采样点，启动时短暂显示“正在读取状态”。
- 整机 CPU 来自 Mach 负载计数器的时间差。
- 进程 CPU 来自 `proc_pid_rusage` 的 CPU 时间差，按逻辑核心总数归一化，因此与整机 0–100% 口径一致。活动监视器单进程 CPU 通常以一个核心为 100%，两者数值不能直接对比。
- 同一最外层 `.app` 的辅助进程合并为一个应用。
- 已用内存从 VM 页统计计算，扣除可回收和文件缓存页；应用内存使用物理占用 `ri_phys_footprint`。
- 系统保护、退出或无法读取的进程不会伪装为 0%；榜单仅覆盖当前可读取进程。
- 角色动画依据 CPU 负载。此版本不读取硬件 RPM，也不控制硬件风扇。

所有资源数据在本机处理，没有网络请求、遥测或上传。无需管理员权限，没有自动添加开机启动项。

## 构建与验证

需要 Xcode / macOS SDK 和 Swift 6 工具链。

```sh
swift test
bash scripts/build-app.sh
.build/release/FanMetricsProbe
.build/release/FanMetricsProbe --pid <应用PID> --seconds 15
```

`build-app.sh` 默认构建当前机器架构；`bash scripts/build-app.sh release universal` 分别编译 x86_64 / arm64 并合并为通用应用。最低目标为 macOS 13。默认使用本地临时签名；可通过 `FAN_SIGN_IDENTITY` 指定本机已有的 Developer ID 证书，启用 hardened runtime 和安全时间戳。

`bash scripts/package-dmg.sh v0.2.1-beta.1` 生成只读压缩 DMG、Applications 拖放入口、安装说明和 SHA-256 校验文件。输出目录为 `dist/`。当前测试发布没有 Developer ID 签名或 Apple 公证。

持续旋转由 Core Animation 合成，不按帧刷新 SwiftUI。图像在运行时解码为最多 512px 的缩略图；隐藏角色时停止旋转，系统减少动态效果设置也会停止旋转。休眠时停止采样，唤醒后重建基线。

四套皮肤各有独立外壳、扇叶和放松 / 专注 / 忙碌表情。脸部与外壳保持朝向，只有扇叶旋转；切换皮肤不重启采样、不清除排行或固定状态。首次启动默认奶油皮肤，未知的旧偏好值也回退到奶油。素材全部随应用离线打包，构建脚本会检查四套素材是否齐全。公开预览见根目录 `docs/images/`。

羊毛毡现为第二版：按用户提供的软绒实物参考重做，采用粉蓝饱满机身、奶黄扇叶、薄荷绿脚和粉色按钮，保留轮廓边缘的卷曲细毛。内衬为实心羊毛材质，扇叶在其前方旋转；小脸保留自然绒毛透明边缘。公开完整设计见 `../docs/images/felt-concept.png`，当前分层素材在 `Assets/skins/felt/`；本机参考照片与旧版迭代记录不随开源仓库发布。

原生代码位于 `Sources/`，指标边界测试位于 `Tests/`。公开测量与人工检查说明见 `../docs/VERIFICATION.md`。

当前验证记录：[`../docs/VERIFICATION.md`](../docs/VERIFICATION.md)。四皮肤版本在本机各 15 秒观察中，羊毛毡第二版面板收起 / 打开时 CPU 分别约为单个逻辑核心的 2.58% / 1.67%（整机约 0.32% / 0.21%），物理内存占用均约为 35 MB。切换皮肤会释放上一套已解码图片缓存。完整口径与限制见记录。

可在应用运行时重新测量：

```sh
python3 scripts/profile-app.py --label panel-closed --seconds 15
python3 scripts/profile-app.py --label panel-open --seconds 15
```

运行对应命令前，手动把资源面板切换到相应状态；测量脚本只读取本项目应用的 CPU 时间和内存，不改变界面。

## 参考

- 角色素材来自用户选中的第一张概念图以及已有分层 ImageGen 素材。
- ZCOOL KuaiLe 字体及许可证在 `Assets/`。
- 监测口径参考本机 macOS SDK 的 Mach/libproc 头文件，以及 [Stats 内存统计实现](https://github.com/exelban/stats/blob/master/Modules/RAM/readers.swift)。
