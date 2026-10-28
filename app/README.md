# 忆匣 Flutter App

完整说明、构建方法和用户操作清单位于仓库根 README.md 与 docs/。

- `lib/domain`：资料类型与字段
- `lib/data` / `storage` / `security`：仓库、SQLCipher、libsodium、密钥生命周期
- `lib/services`：AI、邮箱、备份、同步与受限 HTTP
- `lib/features` / `design`：深色界面和交互
- `android/app/src/main/kotlin`：Keystore/生物识别、Autofill、系统分享与文件接口
- `test`：仅使用虚构资料的自动化测试和截图
- `integration_test`：Android 实际组件测试，使用独立临时库，禁止填写真实敏感数据

正式入口 main.dart 创建空保险箱，不导入测试资料。web/ 是残留模板，不属于支持的构建目标。
