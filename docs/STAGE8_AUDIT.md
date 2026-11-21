# 阶段八：动线与基础操作对照

范围：只沿本阶段动线读取相关页面、桥接、服务及测试；不更改通道、模型或加密设计。参照 borrowing-notes 中 Bitwarden 的草稿及模板迁移、KeePassDX 的快捷操作、AuthPass 的表单与服务分层、Keyguard 的统一字段来源；下列为实际对照清单，不把未做的工作写成已完成。

| 标配基础操作 | 忆匣落点 | 结论 |
| --- | --- | --- |
| 先选模板、切换保留已填字段 | editor.dart choose/_populate | 已有 |
| 自定义字段、敏感遮挡、逐字段复制 | editor.dart / detail.dart | 已有 |
| 可调密码生成器并记住参数 | editor.dart generate | 已有 |
| 必填校验并定位错误 | editor.dart save | 已有 |
| 收藏、按类型筛选 | library.dart | 已有 |
| 搜索详情返回保留查询、筛选与位置 | app.dart / library.dart | 已补全 |
| 最近/名称排序真实生效 | library.dart SectionTitle | 已补全：原入口仅提示，现按枚举实际排序 |
| 分享及系统保存进入可编辑草稿 | app.dart / IntegrationHost.kt | 已有，本轮补齐并发带入保护 |
| 解锁前不消费、热启动接新带入 | processPending / onNewIntent | 已有 |
| 自动填写按角色筛选与确认目标 | autofill_page.dart | 已有 |
| 自动填写选择器搜索 | autofill_page.dart | 原缺失，本轮补齐 |
| 填充成功后学习 | native fill 返回 delivered；Dart 仅接受 success | 缺实际成功信号，需方向决定 |
| 复制为新条目/再记一个同类 | detail.dart relatedDraft | 已有 |
| 历史比较及恢复 | centers.dart | 已有 |
| 加密导出、恢复预览、冲突保留 | backup_page.dart / sync_service.dart | 已有 |
| 邮箱验证码复制、授权配置 | mail_page.dart | 已有 |
| 锁定、超时、生物识别、防截屏、主题 | settings.dart / vault_controller.dart | 已有，均接实际方法 |
| 删除后回收站 | repository delete | 缺失，涉及删除/同步/备份语义，交用户定 |
| Android Credential Manager 通行密钥 | 原生 Autofill 服务 | 缺失，需新架构，交用户定 |
| 离线弱密码/重复密码检查 | SecurityPage | 原缺失，本轮补齐 |

## 代码证据与最终处理

### 甲部：6 处，补好 5 处，留给用户定 1 处

1. **资料库搜索→详情→返回**：原页面销毁后查询、收藏/类型筛选及位置丢失；现在由 `app/lib/app.dart` 的 `libraryView`/页面滚动状态保存，`features/library.dart` 的 `LibraryViewState` 复用，详情/历史通过实际返回栈恢复。
2. **资料库排序**：原“最近更新”入口只提示、未排序；`features/library.dart` 的 `LibrarySort` 和 `visible` 对最近/名称/最早实际排序。
3. **分享/立即保存→已有草稿**：新带入可能覆盖正在编辑或 AI 处理的内容；`app.dart:processPending` 在新建/编辑、AI 有输入/结果/来源/图片或请求未完成时延后接收；原生 `IntegrationHost.kt:queue/consumePending/acknowledgePending` 改 FIFO（最多 8 条，每条保持原 5 分钟期限，满队列明确提示重试），确认对应头项后才移除。主动选图用 `requested` 区分，仍能回流到当前 AI 草稿；临时字节副本及时清零。
4. **编辑器→全局导航/系统返回/AI**：全局导航绕过放弃确认，AI 往返可能丢未保存输入；`app.dart:mayLeave/open/back/startAi` 与 `editor.dart:onDirty` 衔接离开确认；主动 AI 携带当前完整草稿，返回保留输入和脏状态。
5. **验证码页重置邮件→查看资料库**：原跳转未携带邮件账号；`mail_page.dart` 的 `search(mail.account)` 接到应用层资料库查询，直接定位相应账号。
6. **待用户决定：自动填写学习成功信号**：`IntegrationHost.kt` 的 `fill` 只能证明数据已交给系统（`delivered`），不能证明对方页面登录成功；Dart 现有学习仍只接受 `success` 且 `pageError == false`，未伪造成功、未放宽回写条件。需定是增加返回后的明确用户确认，还是建立原生可验证的页面成功回流协议。

其余动线按现有调用点核对：`editor.dart:choose/save` 保留模板切换输入并校验定位；`detail.dart:relatedDraft` 区分同类新建与带值副本；`MainActivity.onNewIntent`→`IntegrationHost.captureIntent`→`app.dart:processPending` 保留冷/热启动与解锁后兑现；`autofill_page.dart` 按角色选择，学习走仓库关联元数据；`detail.dart` 复制走 SecureClipboard，`backup_page.dart` 导出/恢复走加密服务；`settings.dart` 的主题、闲置、生物识别、防截屏、邮箱/AI 连接、同步与自动填写入口均接原有控制器/平台方法。本轮没有改加密、同步冲突和安全配置语义。

### 乙部：对标 20 项，原缺 4 项，补 2 项，留给用户定 2 项

- **自动填写选择器搜索**：`features/autofill_page.dart` 输入后过滤候选，复用 `VaultItem.matches` 的非敏感索引，不拿密码参与搜索。
- **本机短密码/重复密码检查**：`domain/password_health.dart` 仅在解锁内存按密码角色计算，`mail_page.dart:SecurityPage` 展示资料标题与问题类别并进入对应编辑页，不持久化/打印/联网发送检查值。
- **大件待定：删除回收站**，需要共同确定删除、墓碑同步、历史和备份的保留/清空语义。
- **大件待定：Credential Manager / 通行密钥**，需要新增凭据提供器及密钥生命周期架构。

借鉴采纳：borrowing-notes 中分享待处理直到确认接收、冷/热/锁定统一进入核对草稿、字段/模板语义保持、服务与表单分层；自动填写“送达不等于成功”。本轮适配这些做法，没有引入其他仓库依赖或改换已定架构。

### 丙部：AI 作为主流程工具

**现状与原因**：原 AI 主要是文字/图片提取页，缺少资料库上下文及主流程入口，结果和编辑/查找/维护衔接弱。

- **录入**：`editor.dart` 把当前未保存草稿送入助手，提取结果回编辑器；`app.dart:receiveDraft` 与 `domain/draft_mapping.dart:incomingNeedsAi/mergeAiDraft` 将规则低置信度、未知字段、残留原文自动交文字 AI 归类，保留原值、原文和来源包名；失败保留规则草稿，不丢输入。
- **查找**：`home.dart` / `library.dart` 的自然语言查找进入 `ai_page.dart`，`services/ai_workspace.dart:run` 使用授权范围内全库资料分批查找，返回现有条目，进入详情再返回保留结果。
- **整理**：首页显式整理入口，AI 提出名称/标签/同类模板建议，每条进编辑器核对后保存，不自动写库。
- **维护**：首页及详情维护入口，AI 对全库或当前资料提示缺少的核心字段/待核对事项；仅建议，不编造字段值；另有不依赖 AI 的本机密码健康检查。

**提示词**：`services/ai_prompts.dart` 的 `AiPrompts.text` / `AiPrompts.vision` 分别内置文档两份原文，`ai_service.dart:complete` 按实际有无图片自动选用；`settings.dart` 已撤提示词编辑框，仅保留连接项；`AiConfig.fromJson/toJson` 和 `AiWorkspace.prepare` 忽略并替换旧自定义提示词，保留地址、模型、密钥与协议。`extract` 原固定 JSON 指令未改。全数据权限与边界已记在 `docs/DECISIONS.md` 的 2026-11-21 决定，不重复另立口径。

**每日清理**：只在加密设置中保存当天最多 30 条 `aiAudit` 事件元数据（时间/任务/状态），不保存请求/响应正文；`aiHistory`/`aiContext` 旧数据也清除。`AiWorkspace.prepare` 按本地日历日跨日首次使用清空，应用解锁、AI 页面/任务及连接测试均接入；`AiPage` 恢复前台/点输入框时清旧输入与结果，辅助输入直接编辑时保留本次新输入，避免执行时吞掉今天刚写的内容。锁定时应用会话与页面销毁照旧。

**解析校验**：结构化 JSON 经 `AiDraft` / `AiWorkspaceResult.parse` 校验对象形状、允许键、列表及长度、作用域内条目 ID、同类有效模板和任务结果类型；整理建议不得混入凭据值。字段用模板 aliases 归一，未知字段原值保留为敏感自定义字段，合并时原草稿值优先且原始分享文本保留。缺必填、格式异常及未知项写入中文待核对提示；建议/提取均进可编辑草稿，由用户确认保存，不自动编造或写入凭据。

**丙部待用户定：无。**

### 最终验收

- `flutter analyze`：**No issues found!**（0 error / warning / info）。
- `flutter test --reporter expanded`：全量执行，修正后的三个受影响测试文件复测 **50 项全部通过**；综合最终结果 **153 项非 golden 全过、7 项 golden 通过、17 项 golden 差异**。
- `python3 scripts/check-localization.py`：通过，无新增界面硬编码、缺失 ARB/resource 键。
- 运行证据保存在 `.local/phase8-logs/analyze-final.log`、`tests.log` 与 `retest.log`；未重跑已通过的其他测试。

全量 `flutter test --reporter expanded` 共执行 177 项：首次 157 通过、20 失败，其中 17 项为 golden 差异；另 3 项分别是旧的“提示词为空”断言、旧的“不附异常核对提示”断言，以及新增的跨日输入清理测试。两条旧断言已按本阶段明确规格更新，跨日日期延迟初始化缺陷已修复；受影响的 `stage8_flows_test.dart`、`widget_test.dart`、`templates_test.dart` 三个测试文件复测全部通过（结果见下）。最终非 golden 测试全部通过；总计 160 项通过、17 项仅 golden 差异，不能将全量命令写成全绿。

本阶段新增 12 项测试（`stage8_ai_test.dart` 7 项，`stage8_flows_test.dart` 5 项），覆盖内置提示词原文、两种协议选取、旧配置迁移、跨日清理、全库 AI 查找、结构与作用域校验、草稿归并、密码检查、维护建议不自动保存、搜索返回/真实排序、编辑保护与选择器搜索；既有 `auth_widget_test.dart` 已补分享排队与主动选图回流断言。

Golden 实际差异共 17 项，仅列清单、不更新基线：

- `screenshot 01_home_mobile`
- `screenshot 02_library_mobile`
- `screenshot 03_detail_mobile`
- `screenshot 04_home_desktop`
- `screenshot 05_security_mobile`
- `screenshot 07_models_mobile`
- `screenshot 08_empty_mobile`
- `screenshot 09_error_mobile`
- `screenshot 10_confirm_mobile`
- `screenshot 11_light_mobile`
- `screenshot 12_field_sheet_mobile`
- `screenshot 13_home_text130`
- `screenshot 14_home_text200`
- `screenshot 15_home_narrow_text160`
- `screenshot 16_loading_mobile`
- `screenshot 20_first_vault`
- `screenshot 22_assistant`

Android 原生改动尚无成功编译证据：上一轮离线 Gradle 在 wrapper 缓存锁路径不可用处终止，未进入 Kotlin 编译；本轮不重复下载重试。没有 commit、push、运行 backup.sh 或更新截图基线；既有阶段截图改动保留原状。
