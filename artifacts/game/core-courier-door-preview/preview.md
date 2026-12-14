# 胡桃木箍仓门口 · 机器人进出预览

本次仅制作供选定动作的独立视频。母版为本目录 walnut-master.png，来自第五版原始生成文件，SHA-256 为 13DA390A66FE922CE963E446EC15D40871E0BB2727835893D1AC489C58A04D21。用户提供的红框用于定位正面木门。视频截取原图 (0,145) 起的 808×832 区域。

门扇取母版矩形 (369,654,116,138)，轴线在 x=369。门把手随右边缘外摆，最大示意开度 81°，纵向投影 28 像素。背衬是只显示在门扇后方的暗色矩形。图层由下至上为母版、洞口背衬、机器人、门扇。机器人沿用 island_courier.gd 的 draw 方法，包括原图集和每秒 8 帧的精灵动画。飞行路线、开门等待和停顿按演示编排。游戏数据和脚本不参与写入。

在仓库根目录创建 .codex_tmp/core-courier-frames/，运行 Godot：
~~~powershell
godot --path game --script ../artifacts/game/core-courier-door-preview/preview.gd --rendering-method gl_compatibility --audio-driver Dummy
ffmpeg -framerate 24 -i .codex_tmp/core-courier-frames/%04d.png -c:v libx264 -crf 16 -pix_fmt yuv420p -movflags +faststart artifacts/game/core-courier-door-preview/walnut-courier.mp4
~~~

固定时间采样 204 帧，24 FPS，8.5 秒。闭门停靠、首次开门、出门、关门短暂停留、再次开门、返回门内和闭门构成一次完整往返。
