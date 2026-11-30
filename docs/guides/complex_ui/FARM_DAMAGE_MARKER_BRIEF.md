# 主岛田块受损标记

主岛农田的耐久低于当前上限时，在田格正中央显示红底八角警示牌。奶油白粗感叹号配金色内边和深色外沿，在深色泥土与成熟作物上都易于辨认。图标位于本岛作物、树冠、建筑之上，下方留出耐久条的位置。显示条件复用 `Development.Rules.tile_health`，玩家可照常右键田格修缮。

| 制作项 | 参数 |
| --- | --- |
| 视觉参考 | `game/assets/ui/pixel_hud_icons.svg`，SHA-256 `A938DB57DF3675BED4EFA63835897709086B8B78ACEAC069386A9657D21C2DFD` |
| 可编辑源图 | `game/assets/ui/farm_damage_marker.svg`，手绘整数像素路径，透明底 |
| 绘制范围 | 80 × 64 田格内，36 × 36 图标中心与格心重合，随世界镜头缩放 |
| 实现 | `game/scripts/main.gd` 的 `_draw_island()` 在主岛地物绘制完毕后叠加静态标记 |
| 实机验收 | 同一镜头比较健康、受损和修满三帧，核对图标不透明像素，逐像素验证损坏叠层以外的区域及修满后的整幅预览 |

从项目根目录使用图形模式运行 `godot --path game --script res://tests/farm_damage_marker_preview.gd`。脚本在 `artifacts/game/farm-damage-marker/` 输出透明 PNG、1 倍实机截图 `in-game.png` 和默认驾驶缩放截图 `driving.png`。
