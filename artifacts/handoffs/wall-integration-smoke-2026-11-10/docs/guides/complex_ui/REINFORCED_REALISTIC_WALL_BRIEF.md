# 钢筋水泥写实版整墙预览

- 最新要求：先用偏写实的素材拼一面墙看看。暂停粗像素方向的进一步制作，本次不重新生成图像。
- 母版：reinforced_concrete_aged_v1/a1—a6-fine-rejected.png；文件名保留追溯，用户本轮明确选用该组查看整体风格，不表示最终采用。
- 布局：3×2，上排 a1/a3/a2，下排 a4/a6/a5，每张一次；原图只读。
- 允许变化：排列与顶面、底侧面裁切；内部不重复画底侧面，最下外沿保留。
- 保持：写实灰色水泥、裂纹、剥落露筋、青苔及苔上植被；不改游戏或其他墙材。
- Godot 脚本：artifacts/wall-world-preview/reinforced_realistic_wall.gd；参数与源图哈希保存到同目录 reinforced-realistic-wall-layout.json。
- 输出：[整墙预览](../../../artifacts/wall-world-preview/reinforced-realistic-wall.png)。只验六张加载与出图，未优化接缝，也未接入游戏。
