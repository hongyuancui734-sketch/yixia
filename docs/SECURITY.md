# 实际安全边界

主密码用 libsodium Argon2id v1.3（随机 16 字节盐，64 MiB 内存、3 次计算）派生包装密钥；随机 256 位数据密钥再由 Android Keystore AES-GCM 包装，不把主密码直接当数据库密码。派生在独立 isolate 执行，解锁失败不会重置原文件。参考：[libsodium 密码派生](https://libsodium.gitbook.io/doc/password_hashing/default_phf)。

数据密钥经 libsodium KDF 分离出 SQLCipher 用钥；运行时验证 SQLCipher 存在，整库加密，禁用明文临时表和内容日志。每条资料、历史和设置还用 XChaCha20-Poly1305，AAD 绑定库、记录和版本，认证目录检查丢失/替换记录。参考：[SQLCipher API](https://www.zetetic.net/sqlcipher/sqlcipher-api/)。

主密码包装层依赖本机 Keystore。生物识别用每次认证的强生物识别 CryptoObject 解封独立包装密钥，注册新生物特征会使其失效。主密码更改撤销旧生物包装；禁用系统自动备份。参考：[Android Keystore](https://developer.android.com/privacy-and-security/keystore)。

按 ROUND1 的使用要求，切后台不立即锁定，解密密钥和临时界面仅保留在当前内存会话；后台时间计入闲置超时，恢复前检查期限。手动锁定、闲置超时或引擎销毁时销毁已解锁导航树、关闭数据库、释放 SecureKey、清除索引及图片缓存。进程被杀/从最近任务划掉后，新引擎初始化始终进入锁定页；不把解锁状态或明文密钥写入磁盘。Dart/Java 的托管 String、Flutter 引擎只读平台消息以及系统/第三方输入法缓存无法承诺逐字节清零；需要清理的字节在平台边界复制成 App 自有缓冲区。设备被 root、恶意键盘、解锁态屏幕被拍摄等不在加密静态文件的保护范围。剪贴板只对自己写入的条目清理，不破坏其他 App 后续写入；进程被系统杀死时无法保证 30 秒任务执行。

备份是与设备密钥无关的 Argon2id + XChaCha20-Poly1305 信封，先验证格式、大小、KDF 参数和认证标签，再提供预览/恢复。锁屏恢复先完成新库写入，再切换活动目录，保留旧库加密归档。不存在客服、服务器或隐藏密码绕过恢复。

WebDAV 传输使用正常证书校验的 HTTPS，拒绝跳转；服务端只接收认证密文。强 ETag 条件写入拒绝过时覆盖，编辑和删除冲突保留副本。已解锁设备拥有全部解密能力；同步口令泄露时需要轮换并撤销旧副本。服务器可观察长度和时间、拒绝服务或重放历史文件；独立离线备份仍必要。

AI 只接收用户当前输入/选图，没有读取整库、工具调用或写库权限；云端会看到所发送明文。提示词注入不能自动修改资料，所有结果经过结构校验、编辑预览和确认。HTTPS 客户端不追随跳转，响应限长、限时，错误不包含响应正文、授权头或服务异常原文。

Gmail 使用官方只读范围和 AuthorizationClient；access token 不写入本地数据库。QQ 专用授权码保存在加密设置，连接使用 TLS，EXAMINE/BODY.PEEK 只读。邮件 HTML 只提取纯文本，不执行脚本、不下载图片。参考：[Android Google 授权](https://developer.android.com/identity/authorization)。

自动填写每次从系统提供的包名/域名建立短期请求，打开非导出的认证 Activity，解锁后人工选择、核对目标再返回字段；常驻服务不缓存整库。分享入口不能触发解锁、直接保存或直接 AI 上传。参考：[Android 自动填写服务](https://developer.android.com/identity/autofill/autofill-services)。

测试使用虚构资料；自动化验证不替代具体手机的 Keystore、系统权限和第三方账户验证。详细边界和用户步骤见 TODO，测试证据见 FINAL_REPORT。

开发发布签名与 App 数据恢复相互独立。签名明文仅保存在被忽略的 `.local/signing/`，宏源另存的 GitHub Release 备份用 OpenSSL 加密。恢复需提供备份密码，并核验已固定的密文 SHA-256 与原发布证书；恢复脚本不会盲目解包到任意路径，也不会覆盖现有签名。该格式不替代 App 的 Argon2id + AEAD 数据备份格式。
