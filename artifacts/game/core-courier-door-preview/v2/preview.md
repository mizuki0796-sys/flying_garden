# 胡桃木箍仓出入门 · 岛上二维像素预览

依据为第五版无标记原图（上一层 walnut-master.png，SHA-256 13DA390A66FE922CE963E446EC15D40871E0BB2727835893D1AC489C58A04D21）。从 (40,199) 截取 762×655，以外缘连通区去底，并用最近邻采样为 88×76。左上为局部原点。门扇和门内暗部的区域为 (38,53,14,16)。左列固定。打开时门面依次占 14、13、11、9、7、5、3、2 像素，右端相对左端下降最多 3 像素，关门按相反顺序。门洞在门扇后面，门框和踏步继承选稿。

这是独立预览脚本，复用 main.gd 的场景绘制和 island_courier.gd 的实际精灵绘制。机器人位置与出入时间为演示编排。原大小全景为 island.mp4；door.mp4 为同帧裁切 (450,277,320,180) 后最近邻放大三倍。两段各 234 帧，30 FPS，7.8 秒。
~~~powershell
godot --path game --script ../artifacts/game/core-courier-door-preview/v2/preview.gd --rendering-method gl_compatibility --audio-driver Dummy
~~~
脚本在 .codex_tmp/core-door-pixel-frames/ 生成逐帧 PNG。已比对起始、中段闭门及归仓后的门口像素。
