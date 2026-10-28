# 忆匣 · Android 阶段一

深色 Flutter 私人资料库演示，后续规划 Windows/macOS。当前没有加密持久化，所有示例和修改仅存在于内存，请勿输入真实敏感信息。

```bash
cd /workspace/yixia-codex
source scripts/env.sh
cd app
flutter pub get
flutter analyze
flutter test
flutter run -d <Android设备ID>
flutter build apk --debug
```

一键执行分析、50 项测试、Android APK 构建与验签：在根目录运行 `./scripts/verify.sh`。本次只构建 Android；Linux 环境通过 `deliver/screenshots/` 下的 16 张实际 Flutter 渲染图片检查界面。

完整运行方法、功能边界、验证记录见 [阶段一交付报告](../docs/04_阶段一交付报告.md)。截图测试位于 `test/screenshots_test.dart`，基线与交付截图位于 `../deliver/screenshots/`。字体许可证在 `assets/fonts/LICENSE`。
