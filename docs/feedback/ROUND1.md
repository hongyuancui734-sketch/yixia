# 宏源真机反馈 第 1 轮（2026-10-28，真机安卓，系统版本较高，arm64 release 1.0.0）
截图：docs/feedback/r1_settings.jpg、r1_assistant.jpg

1. 指纹/人脸解锁开关打不开。设置页底部弹出提示「Android 设备密钥不可用。请勿卸载或清除应用数据。」这是最严重的 bug：排查真机上 Keystore/BiometricPrompt（高版本安卓、StrongBox/强生物识别、setUserAuthenticationParameters、密钥失效、版本兼容等），修好后指纹能开启并能解锁。已存数据不能因修复而丢失（若必须迁移，平滑迁移；用户手机上已设主密码）。
2. 自动锁定太频繁：现在每次切到后台就立即锁定。改为：只在 App 进程被真正杀掉/从最近任务划掉后再进入才要求解锁；切后台再回来不要求解锁（仍保留"无操作 N 分钟自动锁定"设置，文案同步改）。
3. 去掉重复入口：AI 助手页的「模型、密钥与提示词设置」跳转链接删掉，只在设置页配置。全 App 检查其他类似的重复入口一并精简，追求简洁。
4. 修完：测试、重新打 release（同一签名，版本号升到 1.0.1，versionCode 递增，确保能覆盖安装 1.0.0），git commit 并 bash backup.sh（会推 GitHub），把 APK 发到 GitHub Release v1.0.1，完成后 touch docs/feedback/ROUND1_DONE，在 ROUND1.md 末尾写修复说明。
规则同之前：只在 /workspace/yixia-codex 工作；key 只运行时从 /workspace/.secrets/ark.env 读；不碰签名备份 Release。

## 追加要求（05:01，重要，覆盖第 4 条的发布部分）
宏源不要很多版本，只要一个能用的版本：修完并自测通过后只发布一次。GitHub 上只保留一个 App 版本 Release：发布新版本后删除旧的 v1.0.0 Release 及其 tag（signing-key-backup 那个 Release 不要动）。中途不要发任何测试版本或中间版本。versionCode 仍需递增，确保能覆盖安装。


## 本轮修复完成（2026-10-28）

- **指纹/强人脸**：修正 Keystore 的认证顺序，先由系统 BiometricPrompt 授权 CryptoObject，成功后才调用 GCM updateAAD/doFinal；补齐 API 28/29 指纹权限兼容。区分生物密钥失效/不可用和主密码设备密钥错误，失效后可以用原主密码进入并重新启用。主密码包装、数据库格式和已有资料不迁移、不重建。
- **后台会话**：普通切后台保留会话及草稿；无操作 1/5/15 分钟仍锁定（包含后台时间），手动锁定保留，进程终止/划掉任务后重新进入需解锁。未持久化解锁密钥。同步修复分享、图片和邮箱 OAuth 返回的接收与串行授权。
- **入口精简**：删除助手“模型、密钥与提示词设置”、验证码页重复邮箱设置、首页设置捷径和宽屏重复配置入口；配置集中在设置页，锁定文案同步更新。
- **验证**：完整 verify.sh 通过；98 项 Flutter 测试（含 24 张截图基线）、4 项签名恢复测试通过。Android 9 模拟器真实 Keystore/SQLCipher/备份集成 1 项通过；系统指纹启用、解锁、撤销生物密钥后原主密码恢复、重新启用并解锁 1 项通过。正式 1.0.0 → 1.0.1 实际覆盖安装通过，UID 与虚构数据目录标记保留且新版启动正常。三架构签名、递增版本号、16 KiB ZIP 对齐和密钥扫描通过。
- **发布与清理**：仅发布一次最终 [v1.0.1](https://github.com/hongyuancui734-sketch/yixia/releases/tag/v1.0.1)，版本 1.0.1+11，原签名不变。三个 APK、哈希和验证归档的远端大小/摘要已核对。随后删除 v1.0.0 Release 及 tag，远端仅保留一个 App 版本。signing-key-backup 的 Release/资产标识、时间、大小和哈希与操作前一致，未改动。
- **交付**：源码各检查点已提交并执行 backup.sh；APK 在 deliver/，截图在 deliver/screenshots/，日志在 deliver/logs/，完整证据与限制见 FINAL_REPORT。已创建 ROUND1_DONE。已有正式 1.0.0 请直接覆盖安装，勿卸载或清除资料。

本轮未连接宏源原反馈手机；上述指纹实测来自 Android 9 模拟器，不代表已在该手机的厂商固件、StrongBox 或强人脸硬件验证。Android 15 软件模拟器因系统卡顿/ANR 未完成验证，未计为通过；需要本人手机/账号的项目仍列在 TODO_宏源。
