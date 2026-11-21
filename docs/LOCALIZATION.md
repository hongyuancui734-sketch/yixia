# 文案维护

应用固定使用简体中文。`app/lib/localization.dart` 是三处 MaterialApp 和界面之外错误消息的唯一配置入口，代理和文案均来自官方 gen-l10n。

在 `app/lib/l10n/app_zh.arb` 维护文案，键按页面域命名（如 unlock、library、mail、backup），句子参数使用有类型的占位符，避免拼接。修改后在 app 运行 `flutter gen-l10n`，将生成文件一起保留。术语遵守 TERMINOLOGY.md。

模板字段、自动填写字段、存储键、协议标识和既有 AI 提示词保持原值，不作翻译。原生本阶段涉及的三个入口使用 `res/values/strings.xml`。

在仓库根目录运行 `python3 scripts/check-localization.py` 检查新增硬编码和 ARB/原生缺键；完整发布脚本 `scripts/verify.sh` 已接入。检查器覆盖生产 Dart 中的中英文字符串，`scripts/localization-data-literals.json` 仅记录经过审阅的机器/数据字面量及允许次数；新数据值需说明用途，不能用它豁免界面文案。ARB 缺少被引用键、翻译键集不一致或占位符不一致均报错；随后 `flutter gen-l10n && flutter analyze` 验证生成接口和调用。

检查器自身测试：`python3 -m unittest discover -s scripts/tests -p test_localization.py -v`。

参考资料采用按域命名、统一资源来源及类型生成/硬编码检查的做法；沿用既定官方 gen-l10n，不引入其他本地化框架。
