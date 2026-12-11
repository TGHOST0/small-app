# small-app

![Build APK](https://github.com/TGHOST0/small-app/actions/workflows/build-apk.yml/badge.svg)
![License: GPL v3](https://img.shields.io/badge/License-GPLv3-blue.svg)
![Flutter](https://img.shields.io/badge/Flutter-3.50.2-blue.svg)
![Platform](https://img.shields.io/badge/platform-Android%20%7C%20iOS-lightgrey.svg)

## 这是一个由 AI 开发的、面向手机端的 App 软件，主要功能为便签功能，并在设定的时间弹出提示
## 这是一个我自己第一次用AI来做项目 这是一次很新奇的尝试 因为app的开发对我来说是一个黑盒 
## 我并没有学习过相关语言或者开发环境，全部的代码均由AI完成 我只提供了一点思路
## 这个app我计划是自己用 但由于我个人并未学习过此类开发 故选择开源 并希望此专业的大佬给我一点意见建议
## 这个项目的最终形态是 通过设置待办事项和提示时间 在手机待机或者干其他事情时能够弹窗提醒 弹窗样式类似AirPods连接的弹窗
## 在使用手机或电脑 完成一些工作时 会有一些更重要的事需要做（比如在摸鱼的时候提醒自己该干活了）
## 强制弹窗更加醒目 但我仿佛还没有做出来一个很好的效果
## 我不知道是否存在ios版本 我在计划时应该只做了安卓版本
## 希望这个app能给开发相关软件的开发者提供一点思路或代码帮助
## 如果有优化这个项目的思路或者完善版本请@我
## 本软件完全开源 并希望再次创作者保持开源 虽然这只是一个AI的作品 但是其功能是便利我们所有人的
## 感谢你愿意测试 使用 再开发这个app

## 应用信息

| 项 | 值 |
|---|---|
| 应用名称 | 提醒便签 |
| 包名 | com.tghost0.reminder |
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



## 版本更新弹窗

应用启动时若「上次展示的版本」与当前版本不一致（首次运行或版本号变化），会弹出更新说明弹窗，
内容来自 **`assets/release_notes.md`** —— 修改该文件即可改变弹窗内容，无需改代码。

版本号统一维护在 `lib/utils/app_info.dart`（与 `pubspec.yaml` 的 version 保持一致）。

## 常见问题

- **到点没横幅/没声音**：检查通知权限与精确闹钟权限，设置页可直达系统授权页
- **全屏提醒盖不住锁屏**：Android 14+ 需手动开启「全屏通知」权限
- **屏幕亮着时只有顶部横幅**：Android 的设计，亮屏且正在使用设备时不抢占界面，灭屏/锁屏才全屏弹出

## 反馈问题

遇到 Bug、想要新功能，或者觉得哪里用着别扭，欢迎提 **Issue**：
👉 https://github.com/TGHOST0/small-app/issues

提之前可以先搜一下有没有重复的问题，附上手机型号、系统版本和复现步骤会快很多。

## 贡献指南

欢迎任何形式的贡献，包括提 Issue、提 PR、补文档、翻译界面。

**本地开发**

```bash
git clone https://github.com/TGHOST0/small-app.git
cd small-app
flutter pub get
flutter run
```

                      # 测试通过（如有新增功能，请补上对应测试）
```

**代码风格**：遵循 Dart 官方规范，`dart format .` 格式化后再提交。


## 许可证

本项目采用 **GNU General Public License v3.0（GPL-3.0）** 许可，完整条款见 [LICENSE](LICENSE) 文件。

简单说：你可以自由使用、修改、分发本项目，但**基于本项目的衍生作品也必须以 GPL-3.0 开源**，
并且要保留原作者的版权声明。如果你不想让衍生作品受此约束，请不要直接使用本项目代码。

## 致谢

本项目使用了 Flutter / Dart、sqflite、path、shared_preferences、flutter_local_notifications、
flutter_slidable、timezone、intl、provider 等开源组件，各组件许可见其项目主页。

特别感谢 [flutter_local_notifications](https://pub.dev/packages/flutter_local_notifications) 的作者，
Android 17 上定时通知的问题正是他们升级到 23.x 后解决的。

