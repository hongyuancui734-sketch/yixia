# 宏源真机反馈 第 1 轮（2026-10-28，真机安卓，系统版本较高，arm64 release 1.0.0）
截图：docs/feedback/r1_settings.jpg、r1_assistant.jpg

1. 指纹/人脸解锁开关打不开。设置页底部弹出提示「Android 设备密钥不可用。请勿卸载或清除应用数据。」这是最严重的 bug：排查真机上 Keystore/BiometricPrompt（高版本安卓、StrongBox/强生物识别、setUserAuthenticationParameters、密钥失效、版本兼容等），修好后指纹能开启并能解锁。已存数据不能因修复而丢失（若必须迁移，平滑迁移；用户手机上已设主密码）。
2. 自动锁定太频繁：现在每次切到后台就立即锁定。改为：只在 App 进程被真正杀掉/从最近任务划掉后再进入才要求解锁；切后台再回来不要求解锁（仍保留"无操作 N 分钟自动锁定"设置，文案同步改）。
3. 去掉重复入口：AI 助手页的「模型、密钥与提示词设置」跳转链接删掉，只在设置页配置。全 App 检查其他类似的重复入口一并精简，追求简洁。
4. 修完：测试、重新打 release（同一签名，版本号升到 1.0.1，versionCode 递增，确保能覆盖安装 1.0.0），git commit 并 bash backup.sh（会推 GitHub），把 APK 发到 GitHub Release v1.0.1，完成后 touch docs/feedback/ROUND1_DONE，在 ROUND1.md 末尾写修复说明。
规则同之前：只在 /workspace/yixia-codex 工作；key 只运行时从 /workspace/.secrets/ark.env 读；不碰签名备份 Release。

## 追加要求（05:01，重要，覆盖第 4 条的发布部分）
宏源不要很多版本，只要一个能用的版本：修完并自测通过后只发布一次。GitHub 上只保留一个 App 版本 Release：发布新版本后删除旧的 v1.0.0 Release 及其 tag（signing-key-backup 那个 Release 不要动）。中途不要发任何测试版本或中间版本。versionCode 仍需递增，确保能覆盖安装。
