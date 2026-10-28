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

最终 x86_64 **release APK 已在同一 Android 模拟器安装并启动成功**，系统返回 `Status: ok`，进程存活，崩溃缓冲区为空，系统 UI 层读取到初始“设置主密码”页面。证据：`android-release-smoke.log`、`android-release-crashes.log`、`android-release-screen.txt`。清理测试包时系统报告旧包不存在（集成测试已清理），随后 release 安装与启动成功；未将该清理提示当作应用失败。

## 需要宏源完成的配置与验证

真实 Gmail/QQ 授权、自有 WebDAV、手机强生物识别、系统自动填写兼容性、后台剪贴板限制、文件选择器和相机流程，均需自己的账号或真机。已提供可填写的配置和实际调用实现，具体步骤、Google 包名/签名指纹、QQ 专用授权码、测试顺序均写在 TODO，未用演示成功状态代替。

按宏源追加的接口说明，默认模型为 `doubao-seed-2-1-pro-260915`，默认地址为 `https://ark.cn-beijing.volces.com/api/plan/v3`，两者都能修改。开发 Key 没有打进 APK；请在手机设置中填写。云端 AI 会看到本次确认发送的资料；同步与离线备份的服务端只接收密文。

## 备份与复现

Git 已初始化，各检查点均提交。早期执行本地 tar 滚动备份并完成解压/Git fsck；收尾时宏源将 `backup.sh` 改为 **GitHub 私有仓库推送**，已经保留并改成支持任意克隆路径。旧本地 tar 不再自动更新。仓库隐私属性已通过 GitHub 查询确认。

新增 `docs/REPO_HANDOFF_REQUIREMENT.md` 的要求已落实到根 `AGENTS.md`、`README.md`、当前 `REQUIREMENTS.md` 和可迁移脚本。历史需求原文保留在 archive。后续开发者只需克隆仓库、按 README 安装公开工具链和依赖，获得宏源提供的签名备份密码后即可恢复同一发布身份。

宏源已经上传 `signing-key-backup` Release；本轮核验其加密资产哈希和加密参数，新增 `scripts/restore-signing.sh`，通过交互式密码解密、固定证书检查后恢复到 `.local/signing/`。**4 项虚构签名恢复测试通过**：移机路径重写、证书不匹配拒绝、禁止覆盖、路径穿越/符号链接拒绝。没有读取或猜测宏源的真实备份密码，真实密文解密需由密码持有人执行。签名明文和 API Key 均不进 Git。

版本 `v1.0.0` 私有 Release 承载最终三个 APK、校验文件及精选验证日志；源码、文档、24 张截图和测试脚本保存在 Git。公开签名证书 SHA-256 为 `9dee4eadb1e78caace5da248c96885d4644557519b77d26a5c13703f91efaaac`。

复现命令见 README 和 `scripts/verify.sh`。Android 原生集成测试为 `app/integration_test/android_vault_test.dart`，仅使用独立临时目录、随机 Keystore 别名和虚构数据。没有实施 iOS；Windows/macOS 的正式平台接入留待以后扩展。

## 独立克隆验收

已在全新克隆目录执行完整 `scripts/verify.sh`：92 项 Flutter 测试、4 项签名恢复测试、格式/静态分析、三架构 release 构建、签名及密钥扫描全部通过。没有拷贝原工程 build 或 .dart_tool，只提供 README 中声明的公开工具链，以及本机已有原签名的受保护副本来模拟签名恢复后的状态；真实加密签名备份仍需要宏源输入密码。

对三个克隆构建 APK 与已进行 Android 启动测试的交付 APK 逐个解压比较，**所有文件内容完全一致**，发布证书相同；整体 APK 哈希不同，因此交付仍使用已安装验证过的文件及其对应 SHA256SUMS。证据为 `handoff-clone-verification.log`、`handoff-payload-comparison.log`。

## 最终发布状态

七阶段实现与交付均已完成，`docs/PHASE_1_DONE` 至 `docs/PHASE_7_DONE` 已创建。源码和交接文档已推送 GitHub 私有仓库；[v1.0.0 Release](https://github.com/hongyuancui734-sketch/yixia/releases/tag/v1.0.0) 的三个 APK、SHA256SUMS、验证材料均已上传，逐个核验 GitHub 返回的资产 SHA-256 与本机文件一致。根 `ALL_DONE` 按宏源要求，仅在这些推送完成后创建并同步。

验证汇总：92 项 Flutter 测试、1 项 Android 原生集成、4 项签名恢复测试；真实方舟文字与图片结构化提取通过；release Android 安装启动通过；新克隆构建通过。真实邮箱授权、WebDAV 服务和手机硬件/厂商集成仍按 TODO 完成，不包含在上述通过项目中。
