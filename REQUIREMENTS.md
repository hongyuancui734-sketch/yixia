# 忆匣当前需求基线

以宏源 2026-10-28 的七阶段重建指令、`docs/AI_ENDPOINT_UPDATE.md`、`docs/REPO_HANDOFF_REQUIREMENT.md` 及随后工作区改动为准。原始长篇需求完整保存在 `docs/archive/REQUIREMENTS_历史原文.md`，其中被本轮明确调整的部分不再作为当前范围。

- 宏源个人自用的私人智能信息保险箱，Flutter，仅 Android；以后扩展 Windows/macOS，不做 iOS。默认深色，必须能实际保存和使用资料。
- 五类资料：账号密码、金融银行卡、身份证件、设备/Wi-Fi、其他笔记；自定义字段、标签、搜索、收藏、历史查看与恢复。
- 标准加密：libsodium、Argon2id、加密 SQLite、Android Keystore、强生物识别、进程重启/闲置锁定、剪贴板自动清除。
- AI 支持文字和图片提取，URL、模型、Key 可配置。两个模型角色默认共用，可独立配置图片模型；提示词初始为空。先说明发送范围，结果核对后保存，不允许模型直接修改库。
- 默认模型 `doubao-seed-2-1-pro-260915`；按套餐接口补充说明使用 `https://ark.cn-beijing.volces.com/api/plan/v3`；图片为 base64 data URL。开发测试 Key 仅运行时从指定 ark.env 读取，手机上由用户填写并加密保存。
- Gmail 官方 OAuth/API 与 QQ IMAP/TLS 验证码中心；读取、复制、过期提示、安全邮件与待处理事项；不做完整邮件客户端。
- 端到端加密同步、离线加密备份、导入导出、独立恢复口令/恢复码、冲突处理与跨设备恢复。
- Android 自动填写、系统保存建议、文字/图片分享、拍照/选图、文件选择器、快捷方式、通知。
- 七阶段全部实现后交付签名 release APK、截图、必要测试、最终报告、决策与宏源操作清单。演示/测试资料明确标记，不用真实敏感资料测试。
- 真实 Gmail/QQ 授权、WebDAV 服务器和真机功能配置不足时提供可填写入口，并在 TODO 说明如何填写、如何测试，不伪称通过。
- 当前 GitHub 私有仓库为项目备份入口；`backup.sh` 按宏源更新执行 Git push，原本的本地 tar 自动轮转已停用，已有归档保留。每个实现检查点提交并运行该脚本。
- 仓库必须能够独立克隆、继续开发和打包，包含 AGENTS、README、需求、决策、安全说明、报告、TODO。签名从 `signing-key-backup` Release 的加密备份恢复，密码由宏源提供，任何明文密钥不得进入 Git。
- 完成阶段时创建 `docs/PHASE_N_DONE`；所有交付推送 GitHub 后才创建 `ALL_DONE`，随后提交并同步该标记。

- ROUND1 真机返工：切后台保留内存会话；闲置超时、手动锁定仍清理会话，进程终止/划掉任务后重新进入需解锁。配置入口统一在设置。只发布最终 v1.0.1，核验成功后删除旧 v1.0.0 Release 和 tag；保留 signing-key-backup。
