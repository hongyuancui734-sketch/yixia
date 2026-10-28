# 忆匣 · 私人智能信息保险箱

Android / Flutter，默认深色，本地优先。正式包不包含演示资料。当前版本 **1.0.0**，Android 9（API 28）以上；不做 iOS，桌面平台未发布。

- 安装包：[arm64-v8a](deliver/yixia-1.0.0-arm64-v8a.apk)，另有 32 位 ARM 和 x86_64 包。校验值见 `deliver/SHA256SUMS`。
- [宏源操作清单](docs/TODO_宏源.md) · [最终报告](docs/FINAL_REPORT.md) · [决策记录](docs/DECISIONS.md)
- `deliver/screenshots/` 是 Flutter 渲染的测试截图，全部资料为虚构。`deliver/legacy/` 为重建前的旧 APK，不是本轮交付。

## 构建与验证

```bash
cd /workspace/yixia-codex
source scripts/env.sh
cd app
flutter pub get
flutter analyze
flutter test
flutter build apk --release --split-per-abi
```

本机工具链在 `/workspace/toolchain/`；其他机器可调整 `scripts/env.sh` 指向自己的 Flutter / JDK / Android SDK。依赖锁定在 `app/pubspec.lock`。Flutter 3.47.8 / Dart 3.13.7 / JDK 17 / compile & target SDK 36。首次 release 需要 `bash scripts/create-release-key.sh`；已有签名密钥时**不要重新生成**，否则不能覆盖更新。

连接 Android 测试设备后可在 `app/` 执行 `flutter test integration_test/android_vault_test.dart -d 设备ID --timeout 10m`。该测试只使用隔离目录和虚构资料；真实 Gmail/QQ 与生物识别另按 TODO 验证。

`bash scripts/verify.sh` 执行格式、分析、测试、release 构建、签名/哈希与密钥泄露检查。`bash backup.sh` 生成包含 Git、文档、日志、交付物的滚动备份，保留最近 10 份。工具缓存、编译产物、本机密钥不进入源码备份。

## 实现

- 五类资料、自定义字段、标签、搜索/自然语言本地查找、收藏、历史比较/恢复/清除、随机密码生成。
- libsodium Argon2id（64 MiB、3 次）派生；XChaCha20-Poly1305 认证加密；SQLCipher 整库加密；Android Keystore、强生物识别 CryptoObject、后台立即锁定、闲置锁定、敏感剪贴板清除。
- 可配置文字/图片模型、连接测试、空白提示词编辑器、文本与 base64 图片提取、修改预览后确认保存。默认豆包 Pro，套餐地址 `/api/plan/v3`。
- Gmail OAuth + API、QQ 只读 IMAP/TLS、多邮箱验证码与安全邮件。邮件只在解锁会话内保留，不自动发送给 AI。
- 独立口令加密备份、随机恢复码、锁屏恢复、WebDAV 端到端加密同步、删除传播、冲突副本、ETag 防覆盖。
- 系统自动填写/保存建议、分享入口、相机/相册、系统文件选择器、快捷方式、私密状态通知。

云端 AI 接收你本次确认发送的明文；这一处理不属于端到端加密同步。恢复依赖已有加密备份及对应口令，没有服务端找回通道。真机和第三方账户待测项在 TODO 中逐项列出。
