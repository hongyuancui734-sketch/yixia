# 忆匣 · 私人智能信息保险箱

Flutter / Android，默认深色、本地优先，正式包为空库。当前版本 **1.0.1**，Android 9（API 28）以上。不做 iOS，Windows/macOS App 留待以后扩展。

- [安装包与验证材料](https://github.com/hongyuancui734-sketch/yixia/releases/tag/v1.0.1)（私有仓库，需授权）；本机安装包在 `deliver/`，通常选择 arm64-v8a。
- [宏源操作清单](docs/TODO_宏源.md) · [最终报告](docs/FINAL_REPORT.md) · [当前需求](REQUIREMENTS.md) · [决策记录](docs/DECISIONS.md) · [安全说明](docs/SECURITY.md)
- 给后续开发者/AI：[AGENTS.md](AGENTS.md)。历史文档仅在 `docs/archive/`；旧 APK 不属于当前交付。

下载既有版本时可把资产放入本克隆的 `deliver/` 后校验：

```bash
gh release download v1.0.1 --repo hongyuancui734-sketch/yixia --dir deliver --pattern '*.apk' --pattern SHA256SUMS --clobber
sha256sum -c deliver/SHA256SUMS
```

## 项目结构与架构

| 位置 | 作用 |
| --- | --- |
| `app/lib/domain`、`data` | 五类资料、自定义字段、本地搜索、事务式仓库与加密历史 |
| `app/lib/security`、`storage`、`application` | libsodium Argon2id/XChaCha20、SQLCipher、Keystore 包装、会话锁定 |
| `app/lib/services` | AI、Gmail/QQ、备份、WebDAV、受限 HTTPS |
| `app/lib/features`、`design` | 页面、深浅色设计系统、交互与表单 |
| `app/lib/platform`、`app/android/app/src/main/kotlin` | Flutter 桥、Android 生物识别/自动填写/分享/SAF/剪贴板/OAuth |
| `app/test`、`app/integration_test` | 虚构资料单元/界面测试和真实 Android 组件测试 |
| `scripts`、`deliver`、`docs` | 构建恢复脚本、交付物、需求及交接文档 |

资料与设置均加密存储；随机数据主密钥经过密码派生层及设备 Keystore 包装。备份使用独立口令，可在没有旧设备密钥时恢复。WebDAV 只上传密文，用强 ETag 防覆盖并保留冲突副本。AI 只接收用户当前确认的文字/图片，结果核对后保存；邮件不自动发给 AI。

## 从新机器开始

推荐 Linux；macOS 安装等价工具后使用相同 Bash 命令，Windows 开发 Android 可使用 WSL2。无需原电脑的缓存、SDK 路径或签名明文。需要正常网络下载公开依赖，以及访问本私有仓库的 GitHub 账号。

1. 安装 Git、GitHub CLI、Python **3.12+**、OpenSSL **3.x**、JDK **17**。Ubuntu 的本机构建依赖：

   ```bash
   sudo apt-get install build-essential cmake ninja-build pkg-config libssl-dev perl curl unzip xz-utils libglu1-mesa
   ```

2. 从 [Flutter 官方 SDK 归档](https://docs.flutter.dev/install/archive) 安装 **Flutter 3.47.8**（含 Dart **3.13.7**）。本轮 framework revision 为 `737ba8f885`。将 Flutter 的 `bin` 加入 PATH，或设置 `FLUTTER_ROOT`。
3. 通过 Android Studio SDK Manager 或 [官方命令行工具](https://developer.android.com/tools/sdkmanager) 安装 SDK，设置 `ANDROID_HOME` 和 `JAVA_HOME`。命令行工具的 `cmdline-tools/latest/bin` 加入 PATH 后执行：

   ```bash
   sdkmanager "platform-tools" "platforms;android-36" "build-tools;36.0.0" "ndk;28.2.13676358"
   sdkmanager --licenses
   ```

4. 获取源码并验证环境：

   ```bash
   gh auth login
   gh repo clone hongyuancui734-sketch/yixia
   cd yixia
   source scripts/env.sh
   flutter --version
   java -version
   flutter doctor -v
   cd app
   flutter pub get
   flutter analyze
   flutter test
   ```

依赖锁文件 `app/pubspec.lock` 已入库；Gradle wrapper 为 **9.3.1**，AGP **9.1.0**，Kotlin **2.4.0**。Flutter 会生成本机的 `app/android/local.properties`，该文件不能提交。Linux 编译 libsodium/SQLCipher 时需要 make/C/C++ 工具链，不依赖本轮 `.tooling` 缓存。

`scripts/env.sh` 优先采用显式环境变量。原环境 `/workspace/toolchain/` 仅为可选自动探测，不是其他机器的前置条件。构建脚本从自身位置定位仓库，可从不同目录调用。

## 恢复原发布签名

宏源已将加密备份放在私有 Release [signing-key-backup](https://github.com/hongyuancui734-sketch/yixia/releases/tag/signing-key-backup)，资产名 `yixia-signing-key.tar.gz.enc`。解密密码由宏源单独提供，不在仓库中。

在根目录的交互终端执行：

```bash
source scripts/env.sh
bash scripts/restore-signing.sh
```

脚本通过 `gh` 下载，检查已核验的密文 SHA-256，使用 **OpenSSL AES-256-CBC / PBKDF2 / 600000 次**解密；OpenSSL 会隐藏密码输入。归档成员经限制后，使用 keytool 核验原发布证书，原子恢复到 `.local/signing/` 并改写当前路径。已有签名目录不会被覆盖。也可先下载，再把密文路径作为脚本唯一参数。

密码不要写在命令行参数、文档或聊天记录里。不要运行 `set -x`。脚本失败时不会打印 keytool 原文或密码。OpenSSL 参数含义见[官方说明](https://docs.openssl.org/3.0/man1/openssl-enc/)。

- 加密资产 SHA-256：`6a84e96c1c14231da079d0946ac4ba9ddede8a31907233a275193a047e3e8cca`
- 发布证书 SHA-256：`9dee4eadb1e78caace5da248c96885d4644557519b77d26a5c13703f91efaaac`
- 恢复结果：`.local/signing/yixia-release.jks`、`.local/signing/release.properties`，文件权限 600，均被 Git 忽略。

如果宏源重新加密上传备份导致密文哈希变化，先核实替换，再更新脚本固定哈希；不可随意绕过证书核验。备份解密需要宏源的密码；自动化只用临时测试签名验证恢复逻辑，不声称已解开这份真实备份。

**继续本项目必须恢复原签名。** `create-release-key.sh --new-identity` 仅用于明确新建另一发布身份，不能作为本项目签名恢复失败的替代方案，否则无法覆盖旧安装。

## 运行、测试与发版

开发调试不需要发布密钥或 AI Key：在 `app/` 中运行 `flutter run -d 设备ID`。核心资料库离线可用，云端功能由用户配置后开启。

```bash
# 根目录；独立检查签名恢复逻辑（只生成临时虚构测试密钥）
source scripts/env.sh
python3 -m unittest discover -s scripts/tests -v

# 根目录；需已恢复原签名
bash scripts/verify.sh

# app/；连接 Android 设备或模拟器后运行真实平台组件测试
flutter test integration_test/android_vault_test.dart -d 设备ID --timeout 10m

# 仅在已录入强生物识别的测试设备运行，每次系统提示需认证
flutter test integration_test/android_biometric_test.dart -d 设备ID --timeout 10m
```

`verify.sh` 运行格式、静态分析、全部 Flutter 测试、签名恢复测试、三架构 release 构建、原发布证书/包名/递增版本号/16 KiB 对齐、哈希和已知密钥泄露扫描；正常验证不会更新截图基线。只有需要更新 UI 设计时才运行 `scripts/update-screenshots.sh`，人工检查后再正常测试。

发新版本时：更新 `app/pubspec.yaml` 的版本及递增构建号；恢复同一签名；执行验证和相关 Android/真机测试；核验 `deliver/SHA256SUMS`；更新 FINAL_REPORT、TODO 和 Release 说明；提交并推送源码；把三个 APK、SHA256SUMS 和脱敏验证材料上传相应私有版本 Release。不要混入 `.local`、环境文件、签名明文或真实资料。

测试截图在 `deliver/screenshots/`，24 张全部标注虚构资料，是 Flutter 渲染截图。原生集成测试使用随机别名和独立临时库。已知环境限制：本轮宿主 KVM 不可用，最终在 Android 9 软件模拟器通过真实 Keystore/SQLCipher 集成和完整系统指纹认证回归；真机强生物识别、Gmail/QQ 授权、具体 WebDAV 和自动填写兼容性按 TODO 操作。

## AI 开发配置

手机 App 在设置中填写配置并加密保存。开发脚本仅运行时读外部环境文件，不把 Key 注入 APK。变量名：

- `ARK_ENV_FILE`：开发环境文件路径；本轮指定文件为 `/workspace/.secrets/ark.env`。
- `ARK_API_KEY`：推荐的凭据变量名；兼容读取 `ARK_KEY`、`VOLCENGINE_API_KEY`、`OPENAI_API_KEY`、`API_KEY`。
- `ARK_BASE_URL`、`ARK_MODEL`：可覆盖接口和模型。

默认接口 `https://ark.cn-beijing.volces.com/api/plan/v3`，默认模型 `doubao-seed-2-1-pro-260915`；调用 `/chat/completions`，图片使用 base64 data URL，不上传公开图片地址。提示词编辑器初始为空。运行 `scripts/ark-smoke.py` / `scripts/ark-extraction-smoke.py` 需 Python Pillow（可在 `.local` 下的虚拟环境安装 `Pillow>=10.1`），只发虚构测试文字/图片，输出状态和字段校验结果，不打印密钥或响应正文。

## 备份、交付与后续事项

按宏源最新修改，`backup.sh` **仅推送 Git 到私有 GitHub 仓库**，不再产生本地 tar。已有 `/workspace/backups/yixia-codex/` 历史归档保留，但后续不会自动更新。`scripts/check-backup.py` 只用于复核这些旧归档，可用 `YIXIA_ARCHIVE_DIR` 指定其他归档目录。

Git 保存源码、文档、截图、依赖锁和脚本；APK 与精选验证日志在版本 Release；签名仅以加密形式放在独立备份 Release。普通运行日志、构建缓存、明文凭据不进入 Git。核心数据没有服务器找回通道，使用前先完成 [TODO_宏源](docs/TODO_宏源.md) 的备份恢复演练。
