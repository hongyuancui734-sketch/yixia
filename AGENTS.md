# 忆匣开发交接

## 开始工作

先读 README.md、REQUIREMENTS.md、docs/DECISIONS.md、docs/FINAL_REPORT.md、docs/TODO_宏源.md；最新用户指令优先。docs/archive 是历史资料，不能把已取消的 iOS 或商业审查要求重新加回来。只在当前克隆目录工作，不修改其他忆匣工程。

## 工程与架构

- app/lib/domain：资料模型/类型；data：事务式仓库、索引与历史。
- app/lib/security、storage、application：libsodium、SQLCipher、密钥包装和会话状态。数据库密钥、备份密钥和 Keystore 角色不能混为一体。
- app/lib/services：受限 HTTPS、AI、Gmail/QQ、加密备份与 WebDAV。UI 不直接拼敏感网络请求。
- app/lib/features、design：Flutter 页面和设计系统；platform：原生桥。
- app/android/app/src/main/kotlin/com/yixia/yixia：Keystore/生物识别、Autofill、分享、相机、SAF、剪贴板、Gmail 授权。
- app/test：虚构数据自动化与截图；integration_test：真正的 Android 平台调用。

## 不可退化的行为

SQLCipher 不可用必须失败，不能回退明文；不要把安全组件换成演示实现。AI 按 2026-11-21 用户决定授予全部权限，可接触并处理全部资料（见 docs/DECISIONS.md 同日条目）；AI 输出须结构化，拿不准的字段标注交用户确认，不编造填充。按 ROUND1：切后台保留内存会话；闲置超时/手动锁定/引擎销毁须销毁已解锁界面及临时敏感状态，进程重启或划掉任务后重新进入需解锁。平台回传字节可能只读，需在边界复制成 App 自有缓冲区再清理。同步须保留强 ETag 条件写入和冲突副本，不可静默覆盖。

测试仅用明确虚构数据。普通日志只允许事件码，不能打印 HTTP 响应正文、凭据或敏感字段。不得把 API Key 编入源码/APK，也不得把签名明文提交 Git。AI 测试配置变量见 README；本轮原环境只运行时读取 /workspace/.secrets/ark.env，新机器由宏源指定 ARK_ENV_FILE。

## 构建与验证

Flutter 3.47.8 / Dart 3.13.7，JDK 17，Android platform/build-tools 36、NDK 28.2.13676358；Gradle 9.3.1、AGP 9.1.0、Kotlin 2.4.0 已在工程锁定。Linux/macOS 的环境与依赖安装见 README，不能依赖 /workspace/toolchain 必然存在。

在根目录 source scripts/env.sh，然后在 app/ 运行 flutter pub get、flutter analyze、flutter test。真实 Android：flutter test integration_test/android_vault_test.dart -d 设备ID --timeout 10m。完整 release 检查用 bash scripts/verify.sh；验证不能自动更新 golden。只有确定视觉改动后才运行 scripts/update-screenshots.sh 并人工检查。

发版前必须恢复原签名：bash scripts/restore-signing.sh，由宏源输入加密备份密码。脚本核对固定密文哈希和发布证书指纹，并重写当前克隆的路径。已有 .local/signing 不会覆盖。不要为了绕过签名问题生成新密钥；那会使旧安装无法升级。

## 交付与备份

APK 放 deliver/，截图放 deliver/screenshots/，日志放 deliver/logs/。build、.dart_tool、.local、环境文件、明文签名和 APK 不进 Git。APK 与经过检查的验证日志发布到私有仓库版本 Release；签名的加密备份单独在 signing-key-backup Release。

每个完成的检查点 git commit 后运行 bash backup.sh，当前仅推送 origin HEAD:master。本地历史 tar 是旧备份，不会再自动更新。重要取舍写 DECISIONS，用户需要配置/真机验证的项写 TODO_宏源；已知限制不能写成已实测。继续维护时更新 FINAL_REPORT 和版本号，不把旧报告里的测试数当成新的验证证据。
