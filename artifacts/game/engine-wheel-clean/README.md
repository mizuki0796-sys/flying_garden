# 飞轮动画：完整连接杆保护与干净像素旋转

- `power-room-clean.gif / .mp4`：整栋建筑与原烟雾，4 秒片段。
- `flywheel-detail.gif / .mp4`：飞轮局部放大，4 秒片段。
- `comparison.png`：原图及三个运动时刻。
- `native-size.png`：1 倍游戏尺寸。
- `in-game.png`：实际主场景中的动力室。
- `frames / baseline / detail / detail-baseline`：真实游戏绘制的逐帧 PNG 与同时间原图参考，各 80 张。
- `verification.json`：完整连接杆、开口外区域与烟雾的差异像素均为 0。
- `manifest.json`：源素材、实现哈希及参数。

从项目根目录复现：

```powershell
& './game/art_templates/complex_ui/preview_clean_wheel.ps1'
```

脚本支持 `-Python` 与 `-FFmpeg` 指定本机可执行文件；`-ExportOnly` 只校验并重新导出已有帧。游戏持续按 2.8 rad/s 运行，四秒 GIF 是片段重复播放，不声明整栋效果无缝循环。本次复用了已有素材，没有新增美术元素。
