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
