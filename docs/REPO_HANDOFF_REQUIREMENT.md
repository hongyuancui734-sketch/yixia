# 仓库自足要求（宏源，10-28 04:03）
以后任何 AI 只要克隆 hongyuancui734-sketch/yixia 就能继续开发和打包，不需要依赖这台电脑上的任何东西。收尾时请确保：
- 根目录有 AGENTS.md 和 README：项目结构、架构、开发环境（Flutter/Android SDK 版本）、构建和测试命令、发版步骤、待办和已知问题都要写清楚。
- 需求（REQUIREMENTS）、决策（DECISIONS）、最终报告（FINAL_REPORT）、TODO_宏源、安全说明（SECURITY）都要放进仓库。
- 签名：密钥已经加密上传到这个仓库的 Release `signing-key-backup`。文档里写清楚怎么解密到 .local/signing，再怎么签名打包（密码由宏源提供）。密钥明文和任何 key 都不能进仓库。
- AI 配置：写清楚从 ark.env 一类的环境变量读取哪些项（只写变量名），以及默认用 /api/plan/v3、识图走 base64 的约定。
- 全部推送到 GitHub 之后再 touch ALL_DONE。
