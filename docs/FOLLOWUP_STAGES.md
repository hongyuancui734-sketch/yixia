# 忆匣待定项落地·阶段记录（2026-11-21 用户定）

本文件是本轮落地的阶段记录，由执行方（Codex）每落地一项就更新对应状态；监控与验收以本文件＋对话回报为准，不以进程存亡判断。

## 阶段甲：第 1 项定 A——填充后手动确认才学关联
- 要求：自动填充完成后问用户一次「登录成功了吗？」；用户点了成功才学习这条关联；未确认不学。不许拿「已交付/未报错」冒充成功信号。
- 验收：填充后出现确认询问；点成功后关联被写入；不点/点失败不学；相关测试通过。
- 状态：已完成（2026-11-21）
- 落点：IntegrationHost.kt 仅暂存字段引用回执；app.dart 在解锁回流后先消费再询问；autofill_confirmation.dart 只将明确成功确认交给原仓库学习路径。旧 delivered/success 回执均不再触发学习。
- 验收：确认状态机、成功后加密落盘与去重、失败/忽略/锁定不学、回流不重复询问，以及选择器仅交付不学共 11 项测试通过；原生编译及真实 App/浏览器回流本轮未验证，仍待构建环境与真机验收。

## 阶段乙：第 2 项定 A——30 天回收站
- 要求：删除的条目先进回收站保留 30 天，到期彻底清除；回收站有入口，可查看、恢复、手动清空；同步仍用现有墓碑（settings['deleted']）传播删除，机制不动。
- 验收：删除后条目在回收站可见且可恢复；手动清空生效；到期清除逻辑有测试覆盖；相关测试通过。
- 状态：已完成（2026-11-21）
- 落点：vault_repository.dart 将加密本体/历史保留在本地回收站，删除即写原墓碑；资料库入口进入 trash_page.dart，可恢复、单条彻底删除、清空。仓库在解锁构造时按 UTC 删除时间清除满 30 天记录。
- 同步语义：快照不含回收站本体；远端墓碑仍照原合并规则生效，本机留存被删本体；恢复沿用冲突副本的新 ID 方式并保留原墓碑，防止恢复资料被旧墓碑再次删除。数据库结构、记录 AAD、备份 format、条件写入均未变。
- 验收：回收站 6 项测试全部通过，覆盖资料库入口导航、恢复及重启、单条彻底删除/清空、30 天精确边界与解锁清理、远端删除留存、搜索与自动填充候选排除；此前与仓库/备份同步回归共 28 项通过，最终全量回归也通过全部非截图用例。

## 最终验收
- analyze 零问题＋全量测试全过；不 commit、不 push，等用户真机验收。
- 状态：已完成自动验收（2026-11-21）；5 项 golden 差异（02_library、08_empty、09_error、10_confirm、16_loading）用户已过目批准，已跑 scripts/update-screenshots.sh 采纳为新基线，重跑全量测试 189 项全过（2026-11-21 19:42）。
- `flutter analyze`：No issues found，零 error / warning / info。
- `flutter test --reporter expanded`：共 189 项，184 通过、5 项 golden 对比失败；165 项非 golden 全部通过，24 项 golden 中 19 项通过。没有其他失败。
- `python3 scripts/check-localization.py`：通过；新增界面文案均来自 ARB，数据/协议键已按现有台账登记。
- golden 差异清单：`screenshot 02_library_mobile`、`screenshot 08_empty_mobile`、`screenshot 09_error_mobile`、`screenshot 10_confirm_mobile`、`screenshot 16_loading_mobile`。
- 原生编译与真实系统填充回流未在本轮完成验证，不能视为已实测；Dart 确认状态机、回流询问和学习条件均已通过单元/widget 测试。
- 未 commit、未 push、未运行 backup.sh；豆包通道配置、加密存储设计、同步墓碑合并/传播机制未改；阶段丙未触碰。

## 交付上传（2026-11-21 20:20 用户指令）
- 本轮全部改动（八阶段＋自查轮＋阶段甲/乙/丙）已按用户指令 commit 并推送到私有仓库 master；此前「未 commit、未 push」是验收时点的状态记录，自此作废。
- 原生 Kotlin 编译与真机端到端仍未在本机验证（本机环境杀 Gradle 守护进程），待真机构建验收。

## 阶段丙：第 3 项定 B——Credential Manager／通行密钥一次到位（2026-11-21 用户定，不考虑额度、只要最好最舒服）
- 用户 2026-11-21 19:22 直接批准开工，免先行报告确认；架构改动点与工作量随手记进本节留档即可。
- 范围：密码保存/填充通道＋通行密钥全套新架构，一次到位。
- 状态：已完成（2026-11-21）。实现与本机自动验收全过：analyze 零问题、全量 Flutter 测试 204 项全过、WebAuthn JVM 检查 34 项通过、本地化检查通过；唯一 golden 差异（19_security_settings 新增凭据提供器入口）已由木木审定采纳为新基线。原生 Kotlin 编译与真机端到端未验证——本机运行环境会杀 Gradle 守护进程（工具链包已齐），留待用户真机构建验收。

### 工作量与架构评估（ChatGPT 侧 2026-11-21 补记）
1. **新凭据提供器（原生 Kotlin，本项主体）**：新增 `YixiaCredentialProviderService`（继承 AndroidX Credential Manager 的 `CredentialProviderService`），AndroidManifest 注册 `androidx.credentials.provider.CredentialProviderService`；build.gradle.kts 新增 `androidx.credentials:credentials` 与 `credentials-provider` 依赖（现仅有 biometric 与 play-services-auth）。处理四类请求：获取密码、保存密码、创建通行密钥、获取通行密钥断言；每个请求经 PendingIntent 拉起选择/确认界面（复用现有 AutofillActivity 的解锁与选择骨架改造）。
2. **WebAuthn 引擎（新增原生模块）**：注册（生成密钥对、attestationObject/clientDataJSON 组装）与断言（authenticatorData、签名计数器、ECDSA P-256 签名）按 FIDO2 规范实现；RP ID 校验分两路——网站走域名校验，安卓应用走来源校验（调用方证书指纹/asset links 特权应用规则），校验不过直接拒绝、不降级。
3. **密钥生命周期**：通行密钥私钥作为保险库内一类新凭据记录存入现有 SQLCipher 库，加密、备份、同步全沿用现有通道（私钥跟资料一样进加密备份与 WebDAV 同步，换机可恢复）；每把私钥绑定 rpId＋用户句柄＋凭据 ID 并建索引供按 rpId 检索；删除走墓碑＋回收站语义；签名计数器随断言递增落盘。保险库主密钥与 Keystore 包装体系不动，不新开密钥库。
4. **与现有 Autofill 的关系**：双通道并存、同一数据源。Credential Manager 是 Android 14+ 系统首选路径，覆盖账号密码与通行密钥；原 Autofill Framework 保留，继续管 CM 覆盖不到的老表单、银行卡、验证码等字段。两侧读同一仓库与关联数据；阶段甲的「填充后手动确认才学关联」只作用于 Autofill 路径，CM 的选择本身即用户确认，不重复询问。
5. **Dart 侧**：platform 通道新增凭据请求桥（请求解析、候选提供、结果回传）；条目模型给通行密钥展示与管理落点（来源站点、创建时间、删除）；设置加凭据提供器状态与系统设置跳转入口。
6. **工作量分档**（B 一次全做，分档只看构成）：档一密码通道约三成；档二通行密钥核心（WebAuthn 引擎＋私钥记录与索引＋网站来源校验）约四成，最硬；档三应用来源校验＋计数器/删除/同步对齐＋设置入口＋测试约三成。
7. **验证边界（先说清）**：Dart 逻辑与 WebAuthn 组包/验签中可 JVM 单测的部分能写单测；但本机始终编译不了 Kotlin（缺 Android 36 平台、Gradle 下载失败，与前几轮同一缺口）且无真机——原生编译与真实浏览器/应用调起验证只能在用户构建环境与真机验收时完成，不算进「已验证」。

### 阶段丙代码证据与最终处理（2026-11-21）
- 原生入口：`YixiaCredentialProviderService.kt` 实现密码/通行密钥 BeginGet、BeginCreate 与 clear-state；Manifest 注册受 `BIND_CREDENTIAL_PROVIDER_SERVICE` 保护的服务和非导出的 `CredentialActivity`，能力声明在 `res/xml/credential_provider.xml`。使用稳定版 `androidx.credentials:credentials:1.6.0`；官方 Maven 中不存在独立 `credentials-provider` 构件，提供器 API 已包含在 credentials 中，故不添加无法解析的依赖。实际系统 service action 是 `android.service.credentials.CredentialProviderService`，并非 AndroidX 类名。
- 请求与解锁：系统 PendingIntent 只携带有界、5 分钟过期、一次消费的随机会话引用；凭据发现先解锁，再返回候选引用供系统展示，选择后走原解锁与确认界面。`CredentialHost.kt` 只接受系统框架解析的请求，取消返回对应 Create/Get cancellation，来源/请求校验失败直接返回失败；异步结果以锁定代次隔离，锁定后清理响应。`MainActivity.kt` 与 `main.dart` 的 acquire 屏障先锁定其他 Flutter 引擎中的仓库，防止旧快照覆盖新写入。
- WebAuthn：`main/java/com/yixia/yixia/webauthn/WebAuthnEngine.java` 实现 P-256/ES256、COSE、CBOR、authenticatorData、none attestation、断言签名与 uint32 计数器。`CredentialWebAuthn.kt` 做 JSON 适配：校验 challenge/type/origin，已有 clientDataJSON 原样使用；特权浏览器提供 clientDataHash 时直接签该哈希，不重建/伪造浏览器的 JSON。UP/UV 基于本次解锁确认；authData 标志位收尾已修正并成对：注册 0x55（UP+UV+BE+AT，不标 BS），断言 0x1d（UP+UV+BE+BS——私钥存保险库并随加密备份/同步，BS 如实标）。
- 来源校验：`CredentialOrigin.kt` 使用系统 CallingAppInfo 和 Google 官方特权调用方名单；网站 RP/HTTPS origin 按公共后缀表（含私有后缀、通配/例外、IDN）限制域名关系。非代理 Android 应用必须通过 RP 的 HTTPS Digital Asset Links 校验包名及当前签名证书指纹；禁止重定向、限制超时/响应大小，校验失败不降级。名单/PSL 内置于 `src/main/assets/credential_privileged_apps.json`、`public_suffix_list.dat`；后续发版需按官方来源更新这两份信任数据，不从不可信来源动态放宽。
- 记录与生命周期：`domain/credentials.dart`、`templates.dart` 定义 passkey 模板，仍使用原 VaultItem 加密记录，包含网站、账号、用户句柄、凭据标识、公/私钥、签名计数器、UTC 创建时间；`vault_repository.dart` 维护仅解锁时存在的 RP 索引。注册先加密落盘再响应；断言先提交严格递增计数再交付，禁止普通编辑/历史恢复篡改密钥，计数更新不堆积历史。同步收到旧计数时保留本库已见最大值，同一凭据的冲突副本只提供一个候选；跨设备离线计数不宣称全局原子单调。SQLCipher 结构、AAD、主密钥/Keystore、备份 format、WebDAV 条件写入与墓碑合并规则均不变；删除/恢复/清空仍走现有 30 天回收站语义。
- Dart 与管理：`credential_bridge.dart`、`credential_flow.dart`、`credential_page.dart` 完成桥接、候选、注册/断言确认、密码保存到原模板/仓库。CM 与 Autofill 共用字段角色、密码资料和已有应用关联；CM 不触发 Autofill 学习或登录成功询问。详情页显示通行密钥站点、账号、创建时间并保留删除；不显示/复制私钥，不提供普通编辑/复制新条目。设置页展示 Android 14+ 支持/启用状态并可跳转系统凭据提供器设置。新增用户文案均在 ARB/原生 strings.xml，本地化检查已覆盖新增 Kotlin 文件。
- 自动验证落点：`app/test/credential_test.dart` 覆盖桥接、加密持久化/备份快照、RP 候选/来源过滤、锁定、回收站、计数器、同步冲突及 CM 不学习，含界面取消和详情保护；`src/test/java/.../WebAuthnEngineTest.java` 由 `bash scripts/test-webauthn.sh` 在 JDK 17 独立运行，无需 Gradle/Android SDK，已接入 `scripts/verify.sh`。
- 最终验收结果：`flutter analyze` 零问题；`flutter test` 全量 204 项最终全过——初跑仅 `screenshot 19_security_settings` golden 差异（新增凭据提供器状态/设置入口，2.42%、12490 像素），木木审定为预期改动后已更新该基线并重跑全绿（2026-11-21 20:19）；`bash scripts/test-webauthn.sh` 的纯 JVM 检查初跑 33 项通过，flags 修正后 34 项通过，`python3 scripts/check-localization.py` 通过。新增 CM 测试 14 项及解锁路由 widget 测试通过；原 Autofill 回流测试补齐新增通道模拟，成功/失败/忽略/锁定断言均通过。原生 Kotlin 编译及真实浏览器/Android 应用调起、系统设置与密码/通行密钥端到端一律**未验证**：工具链包（平台 36、build-tools 36、Gradle 9.3.1、代理配置）已由木木实测补齐，剩余限制是本机运行环境会杀 Gradle 守护进程、flutter build apk 跑不完，留待用户真机构建。
