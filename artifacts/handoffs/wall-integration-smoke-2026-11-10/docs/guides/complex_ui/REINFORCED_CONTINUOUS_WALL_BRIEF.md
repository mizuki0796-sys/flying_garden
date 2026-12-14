# 第四层钢筋水泥整墙效果稿

- 用户要求：接着第四面墙块，生成一面墙看看效果。
- 追加要求：优化连接；去除内部亮边与横向分层线，连续水泥面、裂纹和青苔，仅最下沿保留厚度。
- 参考：`artifacts/wall-world-preview/reinforced-realistic-wall.png`；沿用上一轮六块偏写实素材的灰色水泥、剥落露筋、龟裂青苔和苔上植被。
- 允许变化：新建连成一体的整墙概念图，消除内部方格边框与重复单块侧面，衔接材质和裂纹。
- 保持：近俯视正交视角、左上光、浅前侧面、主要破损大致布局；原有六块源图只读。
- 不添加：门窗、灯、管道、机械、烟雾、其他场景物体或动画。
- 交付：ImageGen 静态透明底概念预览、提示词。属于新生成效果稿，不保证逐像素保留参考；不替换游戏素材、不接入玩法。
- 验证：人工检查连续墙面、材质、透视及破损与植被关系；未进行游戏实际绘制验收。
- 输出：`artifacts/wall-world-preview/reinforced-continuous-wall.png`；同目录保存 `reinforced-continuous-wall-prompt.txt` 与 `reinforced-continuous-wall-verification.json`。透明通道检查和参考原图哈希校验通过。
