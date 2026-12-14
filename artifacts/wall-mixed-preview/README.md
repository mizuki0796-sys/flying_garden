# 五材质厚墙独立预览

当前为连接优化V2：木头/砖面连续采样，合金锈斑采用固定种子局部分布，保留原来整格阶梯轮廓与板件朝向；旧版截图和脚本在 `before-v2/`。详细规则以 `docs/guides/complex_ui/MIXED_THICK_WALL_PREVIEW_BRIEF.md` 的V2段落为准。运行 `python artifacts/wall-mixed-preview/verify.py` 检查源图不变、轮廓不变及接缝/锈斑回归。

内到外：原木5 / 碎石4 / 混凝土3 / 整体水泥2 / 合金1，总厚15格，内径20000格。

- [完整厚度近景](01-closeup.png)
- [100格浮岛同尺度](02-island-scale.png)
- [东北45度阶梯边界](03-diagonal.png)
- [整道墙内侧阴影](04-shadow-intact.png)
- [模拟撞缺后露出阴影](05-shadow-breached.png)

阴影单独复现：`godot --path artifacts/wall-mixed-preview --script res://shadow_preview.gd --rendering-method gl_compatibility --audio-driver Dummy`。五层共用一层底面，内侧延伸15格；静态移除64格展示露底，不接入游戏或碰撞。检查记录为 `shadow-verification.json`。

当前文件夹是独立Godot预览工程，未接入游戏。复用已确认素材；取消木头和砖墙逐格错位截图拼贴，合金不再整块按锈蚀等级循环。浮岛图取自此前调用实际草地绘制生成的同尺度截图，只作大小参考。

在项目根目录复现：`godot --path artifacts/wall-mixed-preview --script res://render.gd --rendering-method gl_compatibility --audio-driver Dummy`。

依赖上一层 `wall-world-preview` 的五种当前整墙PNG及 `island-100-comparison.png`。脚本保存输入区域、坐标窗口与倍率；verification.json 记录半径与厚度断言及源文件不变校验。
