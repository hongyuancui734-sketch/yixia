宏源指示：阶段二完成后，继续把阶段三到七全部做完，不用等逐阶段批准。按你自己的判断做，可调整设计和顺序，重要决定和偏离方案处记入 docs/DECISIONS.md。只在 /workspace/yixia-codex 工作，不动 /workspace/yixia 和 /workspace/yixia-claude。只做 Android（后续规划 Windows/macOS）。需要宏源账号授权（如 Gmail OAuth 客户端）、真实密钥、付款或真机操作时，不要申请或代填，在 docs/BLOCKERS.md 和日志写明并跳过、用可配置接口和测试替身完成其余部分。每完成一个阶段写 docs/0N_阶段N交付报告.md，并在 /workspace/yixia-codex/codex.log 末尾追加一行“== 阶段N完成 ==”。每阶段跑 scripts/verify.sh 通过，更新截图和 deliver/ 中 arm64 APK。全部七个阶段完成后 touch /workspace/yixia-codex/ALL_DONE。

【宏源更正】遇到需要账号授权（Gmail/QQ）、真实 AI 密钥或真机验证的地方，不要停下等待：把配置项留空，做成可填写的配置或占位，代码和流程照常写完，继续后续阶段。最终交付报告（docs/FINAL_交付报告.md）里列清单：哪些地方待宏源填写或自行测试、具体怎么填/怎么测。

【宏源补充】软件只有宏源本人使用。重点是把功能和体验做好、做扎实、好用；不要花额度做额外的形式化审查流程或冗长审计文档（必要的测试和安全实现照做）。
