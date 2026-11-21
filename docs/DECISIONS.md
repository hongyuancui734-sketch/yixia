# 重建决策记录

以 2026-10-28 本轮指令为准；REQUIREMENTS.md 为历史输入，iOS 不在范围内。

- 2026-10-28：发现残存的 Flutter 工程（0.2.0），复用已存在的设计系统、资料编辑、libsodium 和 Keystore 代码，但重新验证，不把历史 APK 当作本轮交付。旧阶段文档仅供历史参考。
- 阶段顺序：1 工程/UI/搜索分类；2 加密/解锁/自动锁定；3 豆包文字和图片提取；4 Gmail/QQ 验证码；5 加密备份/恢复/WebDAV 同步；6 Android 自动填充/分享/快捷方式/通知；7 测试和 release。
- 使用已存在的共享 Flutter、JDK、Android SDK 作为工具链；所有项目实现、构建、日志、临时文件位于本工作区。不访问另两个忆匣项目。
- Git 排除所有密钥和本机配置。备份含 .git、docs、日志和交付物，额外排除工具缓存、本机签名密钥及环境密钥文件，防止密钥进入普通源码备份。签名密钥单独本机保管，最终文档说明备份方式。
- AI 使用用户明确指定的火山方舟，不调用 OpenAI，不创建新 API Key。仅运行时读取指定 ark.env；App 中由用户填写，加密存储。
- 自动化只使用明确标记的虚构资料；真实邮箱、硬件生物识别等授权依赖写入 TODO，不伪称实测。
- 阶段 2：使用 sqlite3 3.8 的 SQLCipher 官方构建钩子，数据库页级加密和 libsodium XChaCha20-Poly1305 记录级认证同时启用。数据库密钥从随机主密钥经 libsodium KDF 域分离派生；Argon2id 参数 64 MiB/3 次，非 UI isolate 派生。检测不到 SQLCipher 时拒绝运行，不降级到明文。
- 旧版普通 SQLite 不静默迁移；本轮从空库开始。旧 APK 仅为历史产物，最终交付会移入 legacy。原版尚无用户数据的情况下不冒险设计原地覆盖。
- 阶段 3：默认火山方舟的 OpenAI 兼容接口，额外提供 Anthropic 协议适配；文字/图片各一个角色，提示词编辑器初始为空。固定提取 JSON 输出约束用于数据解析，不给模型工具或资料库写权限。
- 2026-10-28 接口更正：按宏源写入的 docs/AI_ENDPOINT_UPDATE.md，套餐密钥改用 https://ark.cn-beijing.volces.com/api/plan/v3；测试从 ark.env 运行时读取 ARK_BASE_URL。App 默认同步更正且仍可编辑；图片使用 base64 data URL。
- 邮箱使用 Gmail AuthorizationClient（Google Play 服务保管授权，App 不落盘 access token）和 QQ IMAP EXAMINE + BODY.PEEK，只读最近 2 天最多 30 封；邮件不执行 HTML/脚本、不加载远端图片。验证码是启发式提取，多个候选不猜测。
- 同步使用用户自己的 HTTPS WebDAV 文件，无专有服务器账号。仅已获同步口令的设备能解密；强 ETag 条件写入防覆盖，冲突保留副本，删除墓碑传播删除。同步不迁移邮箱和 AI 凭据，离线备份可显式包含。同步手动触发以避免后台保留解密密钥。
- Android 最低 API 28，以支持原生自动填写保存的 IntentSender 回调；target/compile API 36。release 使用独立 RSA 3072 签名，禁止退回调试签名。
- 备份恢复从锁屏可用，不要求旧主密码或旧 Keystore。恢复保留旧库加密归档；中断目录不会被误认成可静默重建的空库。
- 截图由 Flutter renderer 生成并显式水印，不能充当真机截图。真实 Gmail/QQ、硬件强生物识别和服务器配置留待宏源测试。
- 虚拟设备验证：宿主 KVM 在 KVM_CREATE_VCPU 时发生 SIGSEGV（已通过受限系统调用跟踪定位），另尝试软件模拟 Android 9。该环境问题与 App 编译通过分开记录，不伪称真机测试。
- Android 联调发现 Flutter 3.47 的平台消息为只读 ByteData，直接清理会抛 UnsupportedError。统一在 Keystore、图片和备份导入边界复制成自有可清理缓冲区，并用只读消息回归测试覆盖；引擎持有的原始消息由引擎回收，不能承诺手动清零。
- 验证码增加加密保存的“已处理”记录（仅邮件 ID，不保存邮件正文）；AI 设置显示最近调用的无内容审计记录。自动填写认证结果保留 SaveInfo，以继续接收系统保存建议。
- 最终 Android 9 集成测试通过：480×800、单核 TCG 软件模拟器，停止无关的 Google Play 首次 dex 优化后运行。真实 Keystore、SQLCipher、密码解锁、备份、密文检查和锁屏 UI 均通过；没有以测试替身替代 Android 边界。Gmail 授权和硬件生物识别仍须宏源验证。
- 宏源在收尾时更新 backup.sh，停用本地 tar，改推送 GitHub 私有仓库；已通过 GitHub 元数据确认仓库 isPrivate=true。随后新增 REPO_HANDOFF_REQUIREMENT，补齐根 AGENTS/README/当前 REQUIREMENTS，保留历史原文，脚本改为从克隆目录定位文件。
- 发布签名备份由宏源上传 signing-key-backup Release，OpenSSL AES-256-CBC/PBKDF2/600000 次。恢复脚本核验固定密文哈希和原发布证书，拒绝路径穿越、符号链接、覆盖已有签名，并自动改写路径；4 项虚构签名恢复测试通过。真实备份密码仍由宏源提供，不写入仓库。
- 独立克隆验证发现宿主只在原目录的临时工具路径提供 GNU make；新克隆正确暴露缺失依赖。README 已列公开构建依赖，verify.sh 增加明确前置检查。验证时仅给新克隆提供已声明的工具链和原签名副本，不复用原 App 的 build/.dart_tool；真实签名解密仍需要宏源密码。

- ROUND1 / 1.0.1：保留 v1 数据库、主密码 Keystore 别名、Argon2id 参数、GCM AAD 和密钥信封格式，无需迁移、重建或清空资料。生物识别每次使用的 Cipher 在 BiometricPrompt 成功回调中才调用 updateAAD/doFinal；原先授权前 updateAAD 会触发 Keystore 操作。API 30+ 继续使用 setUserAuthenticationParameters(0, AUTH_BIOMETRIC_STRONG)，28/29 使用 -1 每次认证。不强制 StrongBox，不降级到弱人脸或无认证密钥。依据 [Android 生物认证](https://developer.android.com/identity/sign-in/biometric-auth)、[密钥认证参数](https://developer.android.com/reference/android/security/keystore/KeyGenParameterSpec.Builder)。
- ROUND1：生物密钥不可用/永久失效单独提示主密码回退，不再误报主密码设备密钥损坏；失败开启只回收新生物别名，保留旧信封和资料。原生取消回调按请求身份隔离，避免旧回调结束新认证。
- ROUND1 最新指令覆盖旧后台策略：切后台保持内存会话，仍累计闲置时间；手动/超时/引擎销毁锁定，进程重启和任务移除后重新进入必须解锁。相机、文件、OAuth、分享结果通过通知及 resume 接收，不再依赖锁屏重建页面。后台任务预览仍启用 FLAG_SECURE。
- ROUND1：AI、邮箱配置只保留设置页入口；删除助手链接、验证码页重复配置按钮、首页设置捷径和宽屏侧栏的模型/邮箱直达入口。普通功能导航、手动锁定及锁屏备份恢复保留。
- ROUND1 追加要求：验证全部完成后仅发布一次最终 v1.0.1；确认新资产可用后删除 v1.0.0 Release 和 tag，不操作 signing-key-backup。源码检查点提交与 backup.sh 推送不等同发布中间 App 版本。

- ROUND1 兼容性复核：AndroidX BiometricManager 在 API 28/29 仍会调用 FingerprintManager，因此移除 USE_FINGERPRINT 的错误 maxSdkVersion=27 限制，保留与 USE_BIOMETRIC 并行声明。原生集成测试新增未录入时可用性查询不会抛权限异常的检查。依据 [AndroidX 实现](https://android.googlesource.com/platform/frameworks/support/+/f2e05c341382db64d127118a13451dcaa554b702/biometric/biometric/src/main/java/androidx/biometric/BiometricManager.java)。

- ROUND1 系统回传回归补充：同一验证码页面在 Gmail OAuth 返回后重建并重新获取 token，不再要求重新解锁；多邮箱一次仅发起一个系统授权窗口，返回后继续其余账号；保留助手文字以承接选图。带邮箱配置的窄屏回归发现筛选下拉框溢出，同时设置 isExpanded 让长邮箱省略显示。
- 2026-11-21 用户决定（覆盖上文阶段 3「不给模型工具或资料库写权限」旧口径）：忆匣内置 AI 授予全部权限，可接触保险库全部数据，用于录入解析、整理、查找、维护等主流程，把 AI 的存在感提上来当核心工具用；内置 AI 的提示词按场景逐个写好，结构化输出、全中文、字段口径对齐模板注册表与术语表，拿不准的信息标注交用户确认、不编造。豆包通道配置与加密存储设计不变。
- 2026-11-21 用户补充（内置提示词的人设与来源）：内置 AI 的提示词由开发方**提前写好、随 App 内置**，不再用「提示词编辑器初始为空」的默认；AI 的人设是用户的管家，在与用户的文字交互中称呼用户为 **Boss**，系统提示词里写死这一定位与称呼。随后用户再定：提示词写死内置、自动生效，软件内不再开放提示词编辑接口（设置里的提示词编辑框撤掉）；AI 的对话上下文与历史记录每天固定删除一次，不长期累积。提示词定稿见 docs/AI_PROMPTS.md。
