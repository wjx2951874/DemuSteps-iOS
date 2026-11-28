# DemuSteps-iOS

Demu 刷步的 iOS 客户端。**纯 API 客户端**：Zepp Life 凭据、刷步请求、定时任务全在服务端（`step.handemu.com` / `account.handemu.com`），本地只保存登录 token。

## 为什么不需要 HealthKit

iOS 版不碰「健康」App，也不往系统写步数——刷的是 Zepp 账号的云端数据，微信运动从绑定设备读值。因此：

- 不需要 HealthKit entitlement（免费 Apple 账号拿不到）
- 不需要越狱
- 不需要 $99 开发者计划

## 技术栈

- SwiftUI，部署目标 **iOS 15.0**（iPhone 7 / iPhone X 一套包通吃）
- XcodeGen 生成工程（仓库里不存 `.xcodeproj`）
- GitHub Actions `macos-15` 出**未签名 ipa** → SideStore 用免费 Apple ID 自签安装

## 安装（无 Mac）

三种路线的对比与详细步骤见 **[INSTALL.md](INSTALL.md)**：网页版零安装 / 巨魔商店永久签名 / 免费 Apple ID 自签（7 天）。下面只保留开发者视角的最短路径。

1. Linux 上装 `usbmuxd` + [iloader](https://github.com/nab138/iloader/releases)（DEB / RPM / AppImage）
2. iloader 连 iPhone，用它装 SideStore
3. iPhone 装 LocalDevVPN；iOS 16+ 需打开「开发者模式」（iOS 15 不需要）
4. 从 Actions artifact 下载 `.ipa`，SideStore 导入并自签安装

## CI

推 push 到 `main` 即触发：

1. `xcodegen generate`
2. `xcodebuild ... CODE_SIGNING_ALLOWED=NO`
3. **iOS 15 门禁**：构建日志出现 `is only available in iOS 16+` 直接失败，防止"编译通过、真机闪退"
4. 打包 `Payload/` → `DemuSteps-unsigned.ipa` 上传 artifact

## 接口

| 用途 | 方法 | 路径 |
|---|---|---|
| 登录 | POST | `account.handemu.com/api/auth/login` |
| 我的信息 | GET | `account.handemu.com/api/auth/me` |
| 账号列表 | GET | `step.handemu.com/api/accounts` |
| 添加账号 | POST | `step.handemu.com/api/accounts` |
| 单账号刷步 | POST | `step.handemu.com/api/accounts/{id}/steps` |
| 批量刷步 | POST | `step.handemu.com/api/steps/batch` |
| 刷步历史 | GET | `step.handemu.com/api/steps/history` |
| 积分余额 | GET | `step.handemu.com/api/points/balance` |

## 路线图

- [x] 登录 / Keychain 存 token
- [x] 账号列表 / 添加账号
- [x] 单账号固定/随机刷步、批量刷步
- [x] 刷步历史（分页）
- [ ] 积分页（充值 / 兑换码 / 订单）
- [ ] 自动化规则管理（多时段、频率、分账号策略）
- [ ] App 图标与启动图

## v1.1.0 功能清单（与安卓版全量对齐）

界面为原生 iOS 风格（`insetGrouped` 列表、系统控件、原生 TabView），交互与字段跟安卓版一一对应：

**刷步**
- 批量刷步：目标步数 + 全部刷步 + 按账号的积分预估文案
- Zepp 账户列表：备注 / 脱敏账号 / 随机区间；点击卡片编辑，右滑删除
- 单账号刷步弹层：固定步数 / 随机，就地显示成功或失败原因
- 添加账户：先验证 Zepp Life 账号密码，验证通过才落库；编辑时可改备注、改密码（需重新验证）、改随机上下限

**自动化**
- 规则列表：名称、频率摘要·时段摘要·步数策略、启用开关、右滑删除
- 规则编辑器：7 种频率（`daily / weekday / weekend / custom_weekdays / date_list / every_n_days / monthly`，含星期选择、日期列表、每 N 天 + 起始日期、每月多日）
- 多时段 slots：时间点、0~180 分钟随机窗口、1~3 段分段提交、1~10 分钟段间隔
- 步数策略：固定 / 全局随机 / 分账号（每账号 fixed 或 random）
- 执行选项：失败重试次数与间隔、账号错峰秒数、跳过今日已成功账号

**记录**
- 来源（全部/手动/批量/自动化/快捷/网页）、时间（全部/7 天/30 天）、账号筛选
- 分页加载、行内成功/失败色条、点击看明细

**积分中心**
- 余额、累计充值、今日已用、累计已用、按账号的今日次数与预计扣费
- 积分规则文案、16 位兑换码、爱发电订单认领、我的订单（待核销/已到账/已驳回）、老用户补发（原单号直兑 30 积分 + 已兑记录）

**管理后台**（仅管理员可见入口）
- 统计：总用户 / 管理员 / 平台积分 / 累计执行 / 今日执行 / 成功执行
- 用户管理：搜索分页、改角色、改邮箱、重置密码、调积分（带备注）、改状态、查看积分流水 / 兑换记录 / 订单
- 生成兑换码（面额 × 数量 + 备注，可一键复制）、订单核销（通过可指定积分 / 驳回）、执行记录分页、老用户补发（预览 + 邮箱验证码换全量导出）、积分规则文案与爱发电链接编辑

**设置**
- 资料编辑（昵称 / 头像直链）、换绑邮箱（原邮箱 + 新邮箱双验证码）、修改密码
- 主题（跟随系统 / 浅色 / 深色）、积分中心、管理后台
- 隐私说明、版本号、GitHub 源码、作者、退出登录

**图标**
- Tab 栏「刷步」沿用安卓端自绘跑步路径（CoreGraphics 渲染为模板图标）
- App 图标为同风格跑步人（蓝渐变底，各尺寸已入 `Assets.xcassets`）

## 已知边界

- iOS 不读写本机「健康」数据，排行榜生效前提是微信里把数据来源绑到 Zepp 设备（需用户手动设置一次）
- 后端 PUT 规则为**全量替换**，iOS 端开关也整条回传，避免字段被默认值覆盖
- 快捷指令入口（`/api/shortcut`）未接；iOS 侧后续可用 Shortcuts + App Intents（需 iOS 16+）另做
