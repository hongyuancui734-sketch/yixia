继续在 /workspace/yixia-codex 工作（只在此目录；不得读写、移动或删除 /workspace/yixia 和 /workspace/yixia-claude）。只做 Android。需求见 REQUIREMENTS.md，你的方案见 docs/01~04。
现在执行「阶段二：本地加密资料库」，按 docs/02 的安全方案实现，使用经过验证的密码学库，不自创算法：
- 主密码设置与解锁（强 KDF 如 Argon2id 派生密钥），密钥与普通数据隔离，Android Keystore 包装；生物识别解锁（指纹/人脸，真实系统接入）；可配置自动锁定，切后台/超时锁定。
- 加密本地持久化：资料增删改查、分类模板、自定义字段、自由文本、标签、搜索索引（不泄露明文）。
- 加密历史版本：自动记录、查看比较、恢复、永久删除。
- 完全离线可用。移除阶段一演示模式的内存数据，改为真实加密存储（可保留明确标注的演示数据导入选项）。
- 日志过滤敏感字段；截屏保护（FLAG_SECURE）可配置。
- 单元/集成测试：加解密往返、错误密码、锁定、历史恢复、数据库损坏处理等；测试中不得使用真实敏感数据。
- 运行 scripts/verify.sh 全部通过，打 debug APK，同时 flutter build apk --split-per-abi 输出 arm64 包到 deliver/；更新截图（解锁页、设置主密码页等）。
- 写 docs/05_阶段二交付报告.md：已完成/未完成、安全说明、已知问题与风险、威胁模型更新。
完成后 touch /workspace/yixia-codex/DONE。
