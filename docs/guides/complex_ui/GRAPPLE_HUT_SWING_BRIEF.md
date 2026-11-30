# 抓钩小屋吊钩摆动

- 范围为截图绿框中悬挂的短绳、连接件和金属抓钩。木臂和滑轮承担固定支撑，建筑烟雾、灯光和抓钩玩法沿用原实现。
- 母版为 `game/assets/pixel_v2/facilities/grapple_workshop_v2.png`，SHA-256 为 `29DA8C56F5782A9624045C64864BDA3A17EFBCBF6174C96F74C3ED7EA0A7DCF5`。原图裁切框为 (299, 142, 1099, 775)，建筑显示宽度为 100。
- 在裁切框内，以 (976, 195) 为轴。短绳和抓钩沿用原图像素，采样区域由 (936, 195, 163, 45) 和 (850, 240, 249, 300) 两个矩形组成。底图在加载时清空这两块，绘制时叠在摆件前方。
- 待机摆角为 14° × sin(2πt / 2.4)，t 以秒计。世界和布局界面共用建筑绘制入口。发射时使用同一张钩子贴图和实际抓钩位置，收回后接续待机摆动。
- 下方抓钩预览录制时使用素材库中的 CC0 云图。游戏当前使用 `game/assets/pixel_v2/sky/clouds.png` 的四种云形；ImageGen 母版、提示词、Godot 独立预览脚本和 6 秒动图保存在 `artifacts/game/cloud-preview-v2/`。
- 在图形环境运行 `godot --path game --script res://tests/grapple_hut_preview.gd` 可重建 96 帧预览，逐帧核对待机、飞出、回收及运动区外的像素。为方便看清，预览中抓钩飞行以半速播放。
- 当前预览在 `artifacts/game/grapple-flight/grapple-clouds.gif` 和同名 MP4。编码使用 `game/art_templates/complex_ui/export_preview.py`。
