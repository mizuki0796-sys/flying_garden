# 厚墙撞击试玩录制

- 用户要求：看看实际试玩撞击画面。
- 范围：只新增录制脚本，调用主场景的实际驾驶、碰撞、耐久、墙体推进和绘制；不改玩法或视觉效果。
- 母版：当前主场景及现有素材，无新位图或补绘。建筑、飞轮、烟雾保持原实现。
- 演示初态：25 格初始岛，准备建造费用，通过现有研究与建造方法放置一级动力室；不读写玩家存档。
- 输入：持续向北推进，首次撞击后松开，保留三秒查看受损及突破结果。
- 尺寸/时序：1152×648，20 FPS，逐帧调用模拟并等待实际渲染；非无缝循环。
- 验证：实际碰撞必须产生深度和地块耐久损耗；保存帧数、撞击帧和数值到 capture.json。录制不编辑任何源素材，不增加震动、粒子或其他特效。
- 复现：`godot --path game --script res://tests/thick_wall_preview.gd`，随后用 `game/art_templates/complex_ui/export_preview.py` 编码 `artifacts/game/thick-wall-impact/frames/`，参数 `--fps 20`。
- 输出：实际 PNG 帧、撞击截图、GIF、MP4，保存在 `artifacts/game/thick-wall-impact/`。
