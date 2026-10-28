# 阶段一实际渲染截图

由 Flutter golden 测试在 Linux 软件渲染生成，显式加载中文和 Material 图标字体；非设计稿、非真机截图。尺寸是逻辑像素，截图倍率 1。

|文件|内容|
|---|---|
|01_home_mobile.png|深色首页，430×1080|
|02_library_mobile.png|私人资料库，430×1080|
|03_detail_mobile.png|资料详情与字段操作，430×1120|
|04_home_desktop.png|宽屏侧栏与概览栏，1440×1080|
|05_security_mobile.png|验证码与安全中心，430×1000|
|06_editor_mobile.png|新建资料，430×1120|
|07_models_mobile.png|模型配置与两个空白提示词编辑器，430×1500|
|08_empty_mobile.png|无匹配结果，430×1080|
|09_error_mobile.png|可重试的演示错误，430×1080|
|10_confirm_mobile.png|删除确认，430×1080|
|11_light_mobile.png|浅色首页，430×1080|
|12_field_sheet_mobile.png|自定义字段底部抽屉，430×1080|
|13_home_text130.png|首页，360×1080，系统字号 130%|
|14_home_text200.png|首页，360×1200，系统字号 200%，快捷入口单列|
|15_home_narrow_text160.png|窄屏首页，320×1080，系统字号 160%，标题徽章换行|
|16_loading_mobile.png|可退出的加载状态，430×1080|

正常回归运行 `flutter test`。有意调整设计后使用根目录 `scripts/update-screenshots.sh` 更新，再人工检查图像。滚动页面截图只包含当前视窗；页面余下内容可滚动访问。
