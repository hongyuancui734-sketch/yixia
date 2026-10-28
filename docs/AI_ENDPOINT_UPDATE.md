# AI 接口更正（宏源，10-28 01:29）
- 这把 key 是套餐 key，base URL 要用 https://ark.cn-beijing.volces.com/api/plan/v3（不是 /api/v3）。/workspace/.secrets/ark.env 里的 ARK_BASE_URL 已经改好了。
- 这个地址下载不了国外图片链接，识图一律用 base64 的 data URL 传图。
- base URL 仍然要做成可配置的，开发和测试时的默认值从 env 读取。
- 把文字提取和识图的实测都重新跑一遍，结果记录下来（不要记 key）。
