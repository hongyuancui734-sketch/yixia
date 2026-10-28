# 忆匣 1.0.1 · ROUND1 返工交付报告

本报告只记录本轮新增改动和本轮验证。1.0.0 的七阶段历史报告保存在 [archive/FINAL_REPORT_1.0.0.md](archive/FINAL_REPORT_1.0.0.md)，其中旧测试数字不作为本轮证据。

## 修复内容

1. **生物识别授权顺序**：每次使用认证的 Keystore Cipher 先交给系统强生物识别 CryptoObject；认证成功后才执行 GCM `updateAAD` 与 `doFinal`。原代码在授权前调用 `updateAAD`，会提前触发 Keystore 操作。保留 API 30+ 的每次强认证参数及 API 28/29 的兼容路径，不强制 StrongBox，也不退化为弱人脸或无认证密钥。补齐 AndroidX 在 API 28/29 查询 FingerprintManager 所需的 USE_FINGERPRINT 权限范围。
2. **错误与资料保护**：生物密钥暂不可用/失效分别提示使用主密码，避免误报主密码设备密钥损坏。取消或开启失败不修改原主密码包装，旧认证回调不能完成新的认证请求。生物特征变化或生物密钥失效后可用原主密码进入设置关闭并重新开启。
3. **会话策略**：切后台不立即锁定，后台时间仍计入无操作 1/5/15 分钟。手动锁定、闲置超时、引擎销毁清理界面和密钥；进程终止或从最近任务划掉后重新进入需解锁。未将解锁状态或明文密钥持久化。系统相机、选图、文件、OAuth、分享返回通过通知/resume 接收，不依赖重新解锁重建页面。
4. **界面精简**：删除助手模型设置链接、验证码页重复邮箱设置入口、首页设置捷径，以及宽屏侧栏模型/邮箱入口。配置集中在设置页，正常功能导航、手动锁定、锁屏备份恢复保留。更新锁定文案和侧栏版本号，检查更新后的截图。
5. **兼容升级**：应用版本 `1.0.1+11`，包名仍为 `com.yixia.yixia`。三个 ABI 的 versionCode 为 1011 / 2011 / 4011，分别高于 1.0.0 的 1010 / 2010 / 4010。发布证书保持原 SHA-256 `9dee4eadb1e78caace5da248c96885d4644557519b77d26a5c13703f91efaaac`。数据库格式、主密码别名、KDF、AAD 和密钥信封均不变，不需要迁移或重建资料库。

## 本轮验证

| 检查 | 结果与证据 |
| --- | --- |
| 完整发布检查 | `bash scripts/verify.sh` 通过；`deliver/logs/round1-verify.log`。首次构建 daemon 意外退出后，将 Gradle 堆上限调整为 3 GB、限制并发，再次完整验证通过。 |
| 格式与静态分析 | 通过；`format.log`、`analyze-final.log`。 |
| Flutter 测试 | **98 项通过**，含 24 张截图基线；`test-final.log`。新增/更新回归覆盖后台保留草稿、后台超时、引擎销毁、原主密码恢复、取消启用、失效生物密钥重新启用和平台错误分类。 |
| 保留会话后的系统回传 | 分享连续更新、选图后保留文字及图片显示、OAuth 返回后重新获取授权回归通过；`round1-handoff-regression.log`。系统真实相机/OAuth 仍需宏源真机验证。 |
| Android 原生集成 | **Android 9 / API 28 软件模拟器 1 项完整集成通过**，真实生物识别可用性查询、Keystore、libsodium、SQLCipher、错误密码拒绝、重新解锁、加密备份往返、密文检查及锁屏界面；`round1-android28-native-pass.log`。只使用随机别名、独立目录和虚构资料。 |
| 强指纹完整认证 | **Android 9 / API 28 模拟器 1 项通过**：系统录入模拟指纹，真实 BiometricPrompt / CryptoObject 完成启用、指纹解锁、删除生物密钥后原主密码恢复、重新启用并再次解锁；主密码包装和虚构资料保持一致；`round1-android28-biometric.log`。 |
| 签名恢复脚本 | **4 项虚构密钥测试通过**；`signing-restore-tests.log`。本轮使用本克隆已有原签名，未解密或改动 signing-key-backup。 |
| 构建及覆盖安装静态条件 | 三架构 release 构建通过；证书、包名、递增版本号、16 KiB ZIP 对齐通过；`build-release.log`、`release-upgrade-check.log`、`signature-*.log`。 |
| 实际覆盖安装 | **Android 9 / x86_64 通过**：正式签名 1.0.0 原位安装 1.0.1，4010 → 4011，应用 UID 及独立虚构 no_backup 标记保留，新版 Activity/进程启动正常；`round1-release-upgrade.log`。这是系统安装/数据目录保留检查，资料加密和主密码恢复另由上述集成及回归验证。 |
| 密钥扫描 | 受版本控制文件、Git 历史、日志、APK 解包内容通过；`secret-scan.log`。AI Key 仅扫描时从指定外部文件运行时读取，没有注入源码或 APK。 |

## 交付与真机边界

APK、SHA256SUMS 在 `deliver/`；虚构资料截图在 `deliver/screenshots/`，是 Flutter 渲染截图，不能作为手机硬件验证证据。推荐 arm64-v8a。已安装 1.0.0 的手机应直接覆盖安装，不要卸载或清除数据。

本轮没有连接宏源的真实手机，不能宣称已在其厂商固件、StrongBox 或人脸硬件上通过。Android 15 软件模拟器曾出现系统卡顿/ANR，未完成认证，不能计为通过。真实 Gmail/QQ、WebDAV 服务器、相机/文件选择器和厂商自动填写仍按 [TODO_宏源.md](TODO_宏源.md) 复测。新增 `app/integration_test/android_biometric_test.dart` 已在录入模拟强指纹的 Android 9 设备通过：实际执行认证包装、解封、生物密钥撤销后主密码恢复及重新启用；无生物硬件时明确失败，不把跳过计为成功。

## 最终发布核验（2026-10-28）

已只发布一个最终 [v1.0.1](https://github.com/hongyuancui734-sketch/yixia/releases/tag/v1.0.1)，没有中间/测试版本。标签指向验证完成的源码提交 `96fffc97cf0311bb07f100af0f9de20d75244379`。三个 APK、SHA256SUMS 和 `yixia-1.0.1-validation.zip` 共五个资产全部上传完成，GitHub 返回的 SHA-256 和大小与本地逐项一致。验证归档含精选日志和 24 张已检查的虚构资料截图。

随后删除了旧 v1.0.0 Release 及远端/本地 tag，远端列表现在只有 v1.0.1 与 signing-key-backup。签名备份的 Release ID、更新时间、资产 ID、文件名、大小及 SHA-256 与操作前快照完全一致，未改动签名备份。核验日志：`deliver/logs/round1-release-published.log`。

各源码检查点已 git commit 并运行 `bash backup.sh` 推送。修复说明追加至 `docs/feedback/ROUND1.md`，完成标记为 `docs/feedback/ROUND1_DONE`；这份发布后的交付记录另外提交，不改变已验证的 APK。
