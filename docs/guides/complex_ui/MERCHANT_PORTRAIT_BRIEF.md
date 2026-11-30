# 流浪商人对话动作

## 交易界面使用的版本

爷爷到访时从右下角探头，按原计时停留 75 秒。200×200 的立绘停在以右下角为原点的 (−179, −168)。最后 5 秒挥手告别并退场，立绘、两个按钮、对话和商店随之收起。营业期间「商店」在上、「聊聊」在下，打开商店后仍可看到爷爷、选择话题。再次点「商店」可收起独立交易窗口。

聊天框直接复用天气卡 `game/assets/ui/mosaic_weather.png`（SHA-256 `7A90686B6146B4C004813AE2E7BC866C69A741F44958593A9B5C93BB1C727014`）和 `mosaic_palette.tres` 的灰绿、暖米配色。九宫格保留原图角饰，最近邻采样。1152×648 画布上，闲聊框宽 306 像素，简短问候宽 230 像素，高度随内容向上展开。名字、正文、话题左对齐，正文与话题之间留 12 像素，下排按钮距框底 23 像素。对话框右边缘距入口 22 像素。两个入口各为 92×34，上下间距 11 像素。

复现主场景演示使用 `godot --path game --script res://tests/merchant_test.gd -- --arrival-preview`，以 24 FPS 导出，跳过中段等待。

本次改动范围为商人对话框、话题与入口按钮布局，以及恢复原到访、离场表现。沿用主场景、独立交易窗口、货架、买卖规则和问候挥手。开店、成交和库存不足时，由右下角同一立绘和气泡回应。

复用立绘 `game/assets/pixel_v2/characters/merchant_dialogue_poses.png`（SHA-256 `BEBBB91A4CE9ED5D91CF2830BE74B3EA61F881C11FCAFB51D2157E4D1C56DEAB`）。实际分格和表情动作参数见 `game/scripts/merchant_dialogue_portrait.gd`。运行 `godot --path game --script res://tests/merchant_test.gd` 可复现主场景的开店、闲聊和收摊截图，输出至 `artifacts/game/merchant-*-preview.png`。

运行 `godot --path game --script res://tests/merchant_test.gd -- --dialogue-preview` 可由主场景的真实话题按钮复现，输出帧位于 `artifacts/game/merchant-dialogue/frames/`。

## 早期独立 SpriteFrames 预览

母版为 `game/assets/pixel_v2/characters/wandering_merchant_portrait_v2.png`，SHA-256 为 `DF6F6ADBB05DD4B0E9D6F9457B975ACE48F806AA9200AAA4421C6B3B6950992B`。以 66×60 最近邻采样，放在 76×66 透明帧的 (5, 3)。帽子和风车随头移动，单片镜始终在人物右眼，白胡子盖住嘴。新增绘制仅用于动作所需的手、袖口、红晕和眼形。

| 播放名 | 对话时机 | 动作 |
|---|---|---|
| puzzled | 听到出乎意料的消息 | 微耸肩，两手掌心向上，停顿后放下 |
| shy | 玩家称赞他的帽子 | 颊色逐渐转红，低头垂眼再抬头 |
| laugh | 听到笑话 | 眯眼，双肩与胡子上下起伏两拍 |
| refuse | 货物不足，无法交易 | 衣摆固定，头向两侧转动后回正 |
| greet | 到访时初次对话 | 单手抬起摆两下 |
| remind | 要说一条航行提醒 | 抬起一根食指，停一拍再收回 |
| agree | 交易完成 | 点一次头，在最低处短暂停顿 |

Godot 的 AnimatedSprite2D 可直接加载 `game/assets/pixel_v2/characters/wandering_merchant_actions.tres`。使用最近邻过滤，建议按整数倍显示。各动作每秒 10 帧、单次播放，首末帧均与 idle 像素一致。母版的局部行位移、手形、颜色和停顿序列在 `game/art_templates/complex_ui/merchant_portrait_frames.gd` 中。

在项目根目录依次执行以下命令可重建资源并用 Godot 的 AnimatedSprite2D 渲染预览。

```sh
godot --headless --path game --script res://art_templates/complex_ui/merchant_portrait_frames.gd
godot --headless --path game --import
godot --path game --script res://tests/merchant_portrait_preview.gd
```

预览验证七个动作都由原姿势起止、中段有动作，输出到 `artifacts/game/merchant-actions/frames/`。展示动画以 10 FPS 编码。
