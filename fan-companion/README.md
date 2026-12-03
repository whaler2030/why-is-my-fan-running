# 奶油风扇精灵

基于所选奶油色与鼠尾草绿概念图制作的桌面陪伴交互原型。

真实系统监测的 macOS 原生版本见 [`../fan-companion-macos`](../fan-companion-macos/README.md)。本目录保留原来的浏览器设计预览。

## 已实现

- 外壳、扇叶、表情分层，扇叶根据示例 CPU 负载平滑加减速。
- 放松、忙碌、高负载三种表情，以及可连续调整的示例负载。
- 悬停显示资源排行；点击角色或图钉固定面板；收起与 Escape 关闭。
- 活动监视器示例弹窗、进程搜索、无结果状态。
- 小屏布局、键盘操作、减少动态效果，以及页面隐藏时暂停动画。

所有资源数据均为示例。浏览器预览没有连接系统进程，也没有读取或控制硬件风扇。活动监视器按钮打开的是原型内的示例视图。

## 开发

```sh
npm install
npm run dev -- --host 127.0.0.1 --port 4173
npm run build
```

## 设计来源

- 最初按奶油色 / 鼠尾草绿概念制作，角色公开预览见 [`../docs/images/skins.png`](../docs/images/skins.png)。本机设计迭代记录不随开源源码发布。
- `public/assets/fan-housing.png`、`fan-rotor.png`、`face-*.png`：通过内置 ImageGen 从所选概念图制作的分层角色素材。
- 公开版示例应用与活动监视器按钮使用 Phosphor 图标；从本机复制的系统应用图标不随源码发布。
- 界面图标：Phosphor Icons（MIT）。
- 标题字体：ZCOOL KuaiLe（SIL Open Font License）。

验证方法见 [`../docs/VERIFICATION.md`](../docs/VERIFICATION.md)。原型保留静态构建与可选托管结构；没有部署到公开网站。
