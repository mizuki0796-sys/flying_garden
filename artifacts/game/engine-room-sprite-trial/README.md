# 动力室动画试作结果

这是现有动力室素材和游戏动画的本地试作导出，未调用图生视频模型或付费生成。`sprite-gen` 3.4.0 已安装并通过仓库示例试跑；本次用其 `compose-gif` 导出实际游戏渲染得到的透明帧。

## 文件

- `power-room.gif`：带背景的观看预览，保留烟雾在背景上的渐隐表现。
- `power-room.mp4`：480×600，20 FPS，80 帧，4 秒；实际解码通过。
- `power-room-transparent.webp`：无损动画，保留渐变透明度，80 帧 / 4 秒。
- `power-room-transparent.gif`：sprite-gen 输出，GIF 只能表达二值透明度，烟雾淡出以 PNG/WebP 为准。
- `frames/`：80 张透明 RGBA PNG 母版，统一 480×600 画布，没有逐帧裁边。
- `baseline/`：相同时间的原图与原烟雾，用于对照。
- `preview/`：游戏绘制逻辑生成的有背景帧。
- `comparison-before-after.png`：左侧原图与原烟雾，右侧现有飞轮动画的同时间帧。
- `capture.json`：尺寸、倍率、轴心对应的底部位置、速度、风力、时间等采样信息。
- `BRIEF.md`：范围、素材与遮挡参数。
- `sprite-gen-export.json`：sprite-gen 的源帧顺序和 GIF 导出信息。
- `verification.json`、`package-verification.json`：像素范围检查、源文件及帧 SHA-256、编码验证。

## 验证

80 帧均有飞轮变化；飞轮外变化像素、烟雾变化像素、固定连接件变化像素、墙面取样区变化像素全部为 0。范围测试沿用已确认的飞轮椭圆边缘 2 屏幕像素容差。母版 SHA-256 不变。视觉抽查了起始帧与中间帧，并检查了原图对照。

所有包装步骤执行后，PNG 母版哈希保持一致。PNG/WebP 保留半透明烟雾；GIF/MP4 仅用于预览。飞轮 2.8 rad/s 与烟雾 4 秒周期不同，此文件是可重复播放的片段，不声称共同无缝循环。实际游戏继续使用时间驱动的原动画，未用预览视频替换。

## 复现

运行 `reproduce.ps1`。它以隐藏窗口启动项目自带 Godot 4.7.2，调用 `game/tests/engine_room_sprite_preview.gd`；后者复用 `_draw_building`、`engine_room_animation.gd` 和 `_draw_chimney_smoke`。然后执行 `game/art_templates/complex_ui/export_sprite_trial.py` 做范围检查和导出。

Godot 在本次沙箱中无法写入用户目录的着色器缓存，日志给出提示后正常完成所有渲染；不影响捕获与验证。日志写在本目录 `godot.log`。
