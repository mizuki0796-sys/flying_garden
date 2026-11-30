# 岛屿驾驶视角与马赛克 HUD

游戏逻辑画布为 1152 × 648。按用户标出的游戏区域取矩形 (148, 105, 994, 528)，主岛驾驶的投影中心在该区域中点左侧 32 像素，即 (613, 369)。镜头继续跟随岛屿可见包围盒，保留行驶前视量。精看模式与飞船视角仍使用画布中心。

范围为天气卡、资源栏和左侧工具栏的装饰底图。源图见 artifacts/game/mosaic-hud/source.png，SHA-256 为 DBBFBC8A163F80362D4EEBB81659367CB6C6E0A1FD90825DE721DD9088CA85AE。ImageGen 参考此前 HUD 合并稿和 floating_grass_tile_pixel_master_v1.png，生成三块空白皮肤。提示要点为正交视角、阶梯状方块、左上光、单材质三档明度，叶片、齿轮、蒸汽管和浮石集中在边角。蒸汽为静态纹样。

从工程根目录运行 python artifacts/game/mosaic-hud/pack.py，重建三张有透明通道的 PNG。切片坐标与边缘缩放保存在脚本内；控件在运行时叠加原有图标、数据与交互。使用 Godot 图形模式运行 res://tests/left_ui_test.gd 可重现左工具栏截图。此次实机图为 artifacts/game/mosaic-hud/in-game.png。

柔和配色沿用上述三张 PNG，由 `game/assets/ui/mosaic_palette.tres` 在绘制边框时将青藤调为灰绿，铜管调为暖棕，底色调为浅米色。实机图为 `artifacts/game/mosaic-hud/soft-in-game.png`。同镜头与上一版比较，HUD 区域外像素差异为零。
