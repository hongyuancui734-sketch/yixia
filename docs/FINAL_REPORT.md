# 忆匣 1.0.0 重建交付报告

本轮按宏源的七阶段要求重建，使用 Flutter，仅发布 Android；默认深色，正式包首次启动为空库。复用了残存工程中适合保留的设计与代码，并补齐实际存储、云端接口和 Android 原生功能。旧文档在 `docs/archive/`，旧 APK 在 `deliver/legacy/`，不属于本轮版本。

## 交付物

- 推荐安装：[`yixia-1.0.0-arm64-v8a.apk`](../deliver/yixia-1.0.0-arm64-v8a.apk)。另有 armeabi-v7a、x86_64，最低 Android 9 / API 28，target SDK 36。
- 校验值：[`deliver/SHA256SUMS`](../deliver/SHA256SUMS)，执行 `sha256sum -c deliver/SHA256SUMS`。
- 24 张有虚构资料水印的截图：[`deliver/screenshots/`](../deliver/screenshots/)。由 Flutter 测试渲染器生成，不能作为真机验证证据。
- 操作与授权步骤：[`TODO_宏源.md`](TODO_宏源.md)；实现取舍：[`DECISIONS.md`](DECISIONS.md)；实际安全边界：[`SECURITY.md`](SECURITY.md)。

## 七阶段实现

| 阶段 | 实际功能 |
| --- | --- |
| 1 基础与界面 | 深色/浅色、五类资料、自定义敏感字段、标签分类、收藏、本地搜索、预览确认、历史比较与恢复、随机密码生成、窄屏与大字体适配。 |
| 2 加密保险箱 | libsodium Argon2id 64 MiB/3 次、随机主密钥、XChaCha20-Poly1305、SQLCipher 整库加密、Keystore 包装、强生物识别 CryptoObject、主密码修改、后台/闲置锁定、30 秒剪贴板清理。 |
| 3 AI | 可配置 URL/模型/Key/协议、独立或共用图片模型、可编辑空白提示词、连接测试、文字和图片资料提取、人工核对保存、无正文调用记录。 |
| 4 验证码 | Gmail 官方 OAuth/API、QQ IMAP TLS 只读、多邮箱、验证码提取/复制/过期提示、安全邮件预览、链接检查、已处理标记、注册资料草稿。 |
| 5 备份与同步 | 独立口令加密 .yxb、随机恢复码、锁屏恢复、历史和可选配置导入导出、WebDAV 端到端加密同步、ETag 防覆盖、冲突副本、删除传播。 |
| 6 Android 集成 | 自动填写及保存建议、域名/包名核对、文字/图片分享、系统相机与文件选图、SAF 备份文件选择器、桌面快捷方式、无敏感内容通知。 |
| 7 打磨与交付 | 自动化测试、界面截图、独立 release 签名、三架构 APK、哈希/密钥扫描、源码备份恢复核验；Android 模拟器最终结果在下方单列。 |

## 已执行的验证

| 验证 | 结果与证据 |
| --- | --- |
| Dart 格式与静态分析 | 通过，`deliver/logs/format.log`、`analyze-final.log`；分析无问题。 |
| Flutter 自动化 | **92 项通过**，含 24 张截图基线、加密/存储/备份/同步、配置、布局和锁定竞态，`test-final.log`。 |
| 真正的密码与数据库实现 | 测试调用真实 libsodium 和 SQLCipher；错误密码、密文篡改、无密钥读库、丢失设备密钥后从备份恢复、修改主密码均覆盖。桌面测试只替换 Android 平台边界。 |
| 平台只读缓冲区回归 | Android 联调暴露只读平台消息清理异常；两个回归用例修复前失败、复制成自有缓冲区后通过，覆盖 Keystore、图片和备份导入。日志 `platform-buffer-regression-before.log` / `after.log`。 |
| WebDAV 并发行为 | 用受控传输验证条件写入、412 拒绝、编辑/删除冲突和过时本地快照拒绝；未连接宏源的真实服务器。 |
| 方舟真实接口 | 从指定 ark.env 运行时读取 Key；文字、base64 图片均 HTTP 200；按 App 的 JSON 约束进行两种结构化提取，虚构字段值正确。`ark-smoke-plan.log`、`ark-extraction.log`。 |
| release 构建与签名 | 三架构构建成功，RSA 3072 私有发布证书，APK v2 验证通过。`build-release.log`、`signature-*.log`、`release-metadata.log`。 |
| Android 16 KiB 对齐 | ARM64 的 Flutter、App、libsodium、SQLCipher 四个原生库 LOAD 段均至少 16 KiB 对齐，APK zipalign 16 KiB 检查通过；`elf-alignment.log`、`zipalign-arm64.log`。 |
| 密钥扫描 | 当前受版本控制文件、Git 全历史 blob、日志和解包后的 release APK 均未发现开发 Ark Key 或签名口令。`secret-scan.log`。 |
| 源码备份恢复 | 已把滚动 tar.gz 解压到隔离临时目录，核验必需文件和 Git fsck；`backup-restore.log`。 |

### Android 运行验证

**Android 9 软件模拟器的 1 项完整集成测试通过**，日志 `deliver/logs/android-integration-lowres.log`。实际执行原生 Keystore 包装/解封、SQLCipher 建库/持久化、初始化自动解锁、错误密码拒绝、重新解锁、加密备份往返、密文文件检查，以及 Flutter 首页与锁定界面切换。没有替换 Android 平台实现，也没有使用真实敏感资料。

该测试发现的 Flutter 平台消息只读缓冲区问题已修复，并经这次 Android 运行验证。环境方面，KVM 创建虚拟 CPU 崩溃、早先软件模拟器图形服务卡死、Google Play 服务首次优化阻塞安装；最终用低分辨率单核软件模拟器、停止无关 Google 后台任务后跑通。环境失败日志保留，未计作通过。此测试不验证 Google 授权、真机生物识别或各厂商自动填写兼容性。

## 需要宏源完成的配置与验证

真实 Gmail/QQ 授权、自有 WebDAV、手机强生物识别、系统自动填写兼容性、后台剪贴板限制、文件选择器和相机流程，均需自己的账号或真机。已提供可填写的配置和实际调用实现，具体步骤、Google 包名/签名指纹、QQ 专用授权码、测试顺序均写在 TODO，未用演示成功状态代替。

按宏源追加的接口说明，默认模型为 `doubao-seed-2-1-pro-260915`，默认地址为 `https://ark.cn-beijing.volces.com/api/plan/v3`，两者都能修改。开发 Key 没有打进 APK；请在手机设置中填写。云端 AI 会看到本次确认发送的资料；同步与离线备份的服务端只接收密文。

## 备份与复现

Git 已初始化，各实现检查点分别提交并运行 `backup.sh`；归档在 `/workspace/backups/yixia-codex/`，只保留最近 10 份，包含 `.git`、docs、`codex.log`、源码和交付物，排除构建缓存及本机密钥。已执行解压恢复与 Git 完整性检查。

独立发布签名位于本机忽略目录 `.local/signing/`，**不在普通源码备份中**。后续覆盖升级需要同一签名，请按 TODO 单独加密保管。公开 SHA-256 指纹：`9dee4eadb1e78caace5da248c96885d4644557519b77d26a5c13703f91efaaac`。

复现命令见 README 和 `scripts/verify.sh`。Android 原生集成测试为 `app/integration_test/android_vault_test.dart`，仅使用独立临时目录、随机 Keystore 别名和虚构数据。没有实施 iOS；Windows/macOS 的正式平台接入留待以后扩展。
