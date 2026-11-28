# 安装指南（给别人看的版本）

本项目产物是**未签名 ipa**，iOS 不允许直接安装未签名应用。下面三条路线按门槛从低到高排列，先看对比表决定走哪条。

| | 路线 A：巨魔商店 | 路线 B：免费账号自签 | 路线 C：网页版 |
|---|---|---|---|
| 需要电脑 | 装 TrollHelper 时一次 | 首次一次（SideStore 可之后免电脑） | 不需要 |
| 有效期 | 永久 | 7 天，到期重签 | 永久 |
| 系统要求 | iOS 14.0 – 16.6.1 / 17.0 | iOS 14+ | 任意 |
| 同时装几个 App | 不限 | 免费账号最多 3 个（含签名工具本身） | 不限 |
| 门槛 | 中（要先有巨魔） | 中（配对文件 / AltServer） | 最低 |

> **给普通用户的首选是路线 C**：不用装任何东西，浏览器打开就能用。路线 A/B 只适合愿意折腾、且要原生 App 手感的人。

---

## 路线 C：网页版（推荐给大多数人）

1. Safari 打开 <https://step.handemu.com/>
2. 用 Demu 账户登录（与 App 同一套账号，数据互通）
3. 想要"像 App"一点：点分享 → **添加到主屏幕**，之后从桌面图标进入

管理员后台是 <https://step.handemu.com/classic.html>。

网页版与 App 的差别：没有本地缓存、没有原生手势，功能（刷步 / 自动化 / 记录 / 积分 / 管理）一致。

---

## 路线 A：巨魔商店（TrollStore，永久签名）

**前提**：设备系统在支持范围内（iOS 14.0 – 16.6.1、17.0）。iPhone 7 / iOS 15.x 属于支持范围。

### A1. 已经有巨魔

1. 下载 `DemuSteps-x.y.z-unsigned.ipa`
2. 用「文件」App 或巨魔商店打开该 ipa → **Install**
3. 完成，永久可用，不会掉签

### A2. 没有巨魔，但愿意用一次电脑

思路：先用任意自签工具装 **TrollHelper**，由它把巨魔装进系统，之后一切永久。

1. Windows 装 [Sideloadly](https://sideloadly.io/)（或 AltStore），准备一个免费 Apple ID
2. 下载 TrollHelper 的 ipa（项目 Release 页），用 Sideloadly 签名安装到手机
3. 手机上打开 TrollHelper → **Install TrollStore**（会提示安装 ldid / persistence helper，按提示点）
4. 桌面出现 TrollStore 图标后，本指南回到 A1

> 注意：TrollHelper 这条路装完就可以把 Sideloadly 那步的 7 天限制抛在脑后，后续全用巨魔安装。

---

## 路线 B：免费 Apple ID 自签（无巨魔）

免费账号的限制先讲清楚，避免装到一半踩坑：

- 证书 **7 天**过期，到期要重签（App 会闪退打不开）
- 同时最多 **3 个**自签 App（签名工具本身占 1 个）
- 每周最多 **10 个** App ID
- 需要 iOS 16+ 的设备打开「设置 → 隐私与安全性 → 开发者模式」

### B1. SideStore（装一次，之后手机上自签）

1. 电脑装 [iloader](https://github.com/nab138/iloader/releases)（Linux 用 AppImage/DEB，Windows 有 exe），并装好 `usbmuxd` 驱动
2. 手机连电脑，iloader 里安装 SideStore，并生成 **配对文件**（Pairing File）传到手机
3. 手机装 **LocalDevVPN**（App Store 里有），打开并连接
4. SideStore 里导入配对文件 → 登录 Apple ID → **导入 ipa** → 安装
5. 7 天后 SideStore 里点 Refresh 续签（全程不用再连电脑）

### B2. AltStore（需要电脑常在同一网络）

1. Windows/Mac 装 AltServer，手机连电脑装 AltStore
2. AltStore 里 `+` 导入 ipa，用免费 Apple ID 签名
3. 每 7 天手机与电脑同一 Wi-Fi 时自动/手动 Refresh

### B3. Sideloadly（最简单粗暴，但每次要电脑）

1. 手机连电脑，Sideloadly 拖入 ipa，填 Apple ID
2. 装完去「设置 → 通用 → VPN与设备管理」信任开发者描述文件
3. 7 天后重复一次

> 免费账号首次签名后，如果提示"不受信任的开发者"，必须去上面那一步手动信任，否则点开就闪退。

---

## 不建议的做法

- **共享企业证书 / 第三方"永久签名"服务**：证书随时被苹果吊销，且这类服务通常要求上传 Apple ID 或安装描述文件，账号和隐私风险很高。
- **把 ipa 传到不明网盘再由网页"在线安装"**：本质仍是企业签，同上。

## 常见问题

**Q：装完图标是白的？**
A：v1.0.0 骨架版没带图标，v1.1.0 起已内置 AppIcon，重装即可。

**Q：打开闪退？**
A：先看是不是 7 天到期（路线 B）；再看系统版本，本包最低 iOS 15.0。仍闪退就把崩溃日志发给作者。

**Q：登录能进，但刷步失败？**
A：多半是 Zepp 侧密码/风控问题，与安装方式无关；先在网页版试同一个账号，能复现就是账号侧。

**Q：微信运动没变化？**
A：微信只读"绑定设备"的单值，需要先在微信里把数据来源绑到 Zepp 设备，这步只能手动做一次。
