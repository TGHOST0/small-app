# small-app

这是一个由 AI 开发的、面向手机端的 App 软件，主要功能为便签功能，并在设定的时间弹出提示。

## 应用信息

| 项 | 值 |
|---|---|
| 应用名称 | 提醒便签 |
| 包名 | com.example.reminder_app |
| 当前版本 | v0.0.1 |
| 开发框架 | Flutter 3.x（Android / iOS 一套代码双端） |

## 简介

一款个人工作提醒 App。支持相对时间与指定日期时间、重复提醒、后台系统通知与全屏弹窗提醒。
**所有数据只保存在本机**，没有账号、不联网、不上传任何信息。

## 功能

- **新建提醒**：内容、时间（几分钟后 / 明天 / 指定日期时间）、重复规则（每天 / 每周 / 自定义星期几）
- **四种提醒方式**：前台横幅、后台系统通知、振动、全屏弹窗（像来电一样盖住锁屏与当前页面）
- **重复提醒**：点「收到」是顺延到下一次，不是结束
- **批量管理**：左滑卡片露出删除按钮；长按卡片 2 秒升起多选面板（支持全选 / 反选）
- **自定义**：横幅位置、按钮文案、稍后提醒延后时长、提醒振动总开关、长按震动反馈
- **关于页**：隐私说明、使用技巧与常见问题、开源许可与组件致谢

## 技术栈

| 项 | 选型 |
|---|---|
| 框架 | Flutter 3.x（Android / iOS 双端） |
| 本地存储 | sqflite（SQLite） |
| 偏好设置 | shared_preferences |
| 定时通知 | flutter_local_notifications + timezone |
| 侧滑操作 | flutter_slidable |
| 状态管理 | provider |

## 目录结构

```
lib/
├── main.dart                    应用入口
├── models/reminder.dart         提醒模型
├── db/db_helper.dart            数据库
├── providers/reminder_provider.dart  业务逻辑
├── services/notification_service.dart 定时通知与通知渠道
├── pages/                       首页 / 编辑 / 设置 / 关于
├── widgets/                     横幅弹窗 / 版本更新弹窗
└── utils/                       app_info（版本号等）/ settings_store（偏好）
assets/release_notes.md          ★ 版本更新弹窗的内容文档
```

## 构建

```bash
flutter pub get
flutter build apk --release     # 产物：build/app/outputs/flutter-apk/app-release.apk
flutter run                     # 调试
```

### 发布签名

release 包的签名信息从 **`android/key.properties`** 读取，密钥库为 **`android/app/upload-keystore.jks`**
（这两个文件都已被 `.gitignore` 排除，**不会提交到仓库**）。

如果缺少这两个文件，构建会**自动回退到 debug 签名**，保证任何人 clone 后都能直接编译。

首次生成自己的密钥库：

```bash
keytool -genkeypair -v -keystore android/app/upload-keystore.jks \
  -keyalg RSA -keysize 2048 -validity 10000 -alias upload -storetype JKS
```

然后创建 `android/key.properties`：

```properties
storePassword=你的密码
keyPassword=你的密码
keyAlias=upload
storeFile=upload-keystore.jks
```

> ⚠️ 密钥库一旦丢失，**将无法为已发布的应用发布更新**，请务必备份到安全的地方。

## 版本更新弹窗

应用启动时若「上次展示的版本」与当前版本不一致（首次运行或版本号变化），会弹出更新说明弹窗，
内容来自 **`assets/release_notes.md`** —— 修改该文件即可改变弹窗内容，无需改代码。

版本号统一维护在 `lib/utils/app_info.dart`（与 `pubspec.yaml` 的 version 保持一致）。

## 常见问题

- **到点没横幅/没声音**：检查通知权限与精确闹钟权限，设置页可直达系统授权页
- **全屏提醒盖不住锁屏**：Android 14+ 需手动开启「全屏通知」权限
- **屏幕亮着时只有顶部横幅**：Android 的设计，亮屏且正在使用设备时不抢占界面，灭屏/锁屏才全屏弹出

## 开源许可

本项目使用了 Flutter / Dart、sqflite、path、shared_preferences、flutter_local_notifications、
flutter_slidable、timezone、intl、provider 等开源组件，各组件许可见其项目主页。
