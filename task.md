# 忆匣 从头重做（阶段1–7 一次做完）
之前的源码、文档、日志在电脑重启时全部丢失。现在从头完整重做。现有 app/ 目录里的内容可以参考，也可以重建。

## 产品
忆匣是宏源一个人自用的私人智能信息保险箱。用 Flutter 开发，只做 Android，以后再扩展到 Windows/macOS，不做 iOS。界面用深色风格。它保存密码、银行卡、证件等高敏感信息。

## 功能（按你的判断分成 7 个阶段，一路做完）
1. 基础框架与界面：深色 UI、各条目类型、搜索、分类。
2. 加密保险箱：libsodium、Argon2id 主密码派生、加密 SQLite、Android Keystore 和生物识别解锁、自动锁定、剪贴板自动清除。
3. AI 配置与功能：用文字和图片模型做资料提取和识图，例如拍证件或银行卡后自动填表。
4. 验证码中心：读取 Gmail 和 QQ 邮箱里的验证码。
5. 端到端加密同步与备份导入导出。
6. Android 系统集成：自动填充服务、分享入口、快捷方式、通知等。
7. 打磨、测试和打包 release APK。
质量要做到能实际使用、功能完整，不能是演示页面。不擅自删减重大需求；演示数据要明确标注；测试中不用真实敏感数据。因为是自用，不需要商业级的审查文档，必要的测试和加密实现照常做。

## AI
默认使用豆包 pro：模型 doubao-seed-2-1-pro-260915，接口为火山方舟的 /api/v3（OpenAI 兼容）。key 只能运行时从 /workspace/.secrets/ark.env 读取（开发和测试时），App 里由用户在设置中填写。key 绝不能写进代码、日志、文档或 git。模型名和 base URL 都要做成可配置的。

## 规则
- 只在 /workspace/yixia-codex 工作，不要碰 /workspace/yixia 和 /workspace/yixia-claude。
- 不用等批准，7 个阶段一路做完。可以偏离方案，但要把决定记到 docs/DECISIONS.md。
- 需要 Gmail/QQ 授权、真实密钥或真机测试的地方，先留出可以填写的配置项，然后继续做。最后在 docs/TODO_宏源.md 里列清单，写明宏源要自己填什么、测什么，以及怎么做。
- 备份：在 /workspace/yixia-codex 里 git init（.gitignore 要排除 build 产物和任何密钥）。每完成一个小步骤就 git commit，并运行 `bash /workspace/yixia-codex/backup.sh`。这个脚本由你先写好：把整个 /workspace/yixia-codex（含 .git、docs、codex.log，排除 build 和 .dart_tool）打成 tar.gz，放到 /workspace/backups/yixia-codex/yixia-codex-YYYYmmdd-HHMMSS.tar.gz，只保留最近 10 份。
- 每个阶段完成时 touch docs/PHASE_N_DONE，全部完成时 touch ALL_DONE。release APK 放到 deliver/，截图放到 deliver/screenshots/。最终报告写到 docs/FINAL_REPORT.md。
\n另见 docs/AI_ENDPOINT_UPDATE.md（AI 接口更正，必须遵守）。
另见 docs/REPO_HANDOFF_REQUIREMENT.md（必须遵守）。
