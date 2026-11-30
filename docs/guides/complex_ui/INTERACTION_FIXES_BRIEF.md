# 采集距离、树木天气摆动、港口修缮与连环碰撞（2026-11-09）

- 用户授权：小幅增加小飞船采集距离；消除灾难天气切换时树木突然快速晃动；港口菜单可修复港口自身；处理多岛连撞重叠。
- 视觉母版：复用 `game/assets/pixel_v2/terrain/tree_tile_concept_v2_large.png`，SHA-256 `752d9e0c72d113ad3a9fc82119387dbc15448e7810dcc3961a10083a61065762`。未生成、重绘或替换素材。
- 允许变化：树木摆动时间函数、港口右键菜单增加“修缮港口”。其余建筑、农作物动画、烟雾、船体与尾气不变；港口修缮费用沿用现有规则，不引入自动修理状态。
- 树木参数：沿用 `IslandTiles.draw_decor` / `draw_wind_sprite` 的裁切、根部锚点、分层、尺寸和透明度；只将主摆动角频率固定为 1.92 rad/s，副波仍为 5.3 rad/s，原权重 0.55/0.45/0.20 与树高系数 0.23 不变。风力只改变摆幅，仍复用主游戏每秒 0.7 的风力渐变。
- 飞船：边缘间距上限从 1.5 提高至 24 世界像素（约 0.3 格），手动与自动接近均可在范围内低速等待点击；相对速度仍须小于 20 px/s。采矿持续检查、超载恢复与自动接近减速同步采用该范围，不改变物理船体。
- 碰撞：保留原有冲量和伤害路径，另按质量反复修正位置；主岛与野岛一起检查，静止重叠也会分离。每轮最多 32 次，无接触则提前结束；极端密集或不规则堆叠可能需多帧收敛，未声称任意规模均单帧解决。

## 验证与复现

使用项目 `.codex_tmp/godot-4.7.2/Godot_v4.7.2-stable_win64_console.exe`，命令格式：`--headless --path game --script res://tests/<名称>.gd`。

- `interaction_fixes_test`：981 项通过，包括 3/6 岛静止重叠、连续运动无残留接触、主岛链式碰撞、运行 0/600/3600 秒后的天气转换、24 像素采集、超距/高速拒绝、实际港口菜单修复及资源不足拒绝。
- `ship_docking_test`：88 项通过；`ship_states_test`：83 项通过；`inertia_test`：26 项通过；`thick_wall_test`：53 项通过。
- `harbor_control_test`：无界面 22 项、实际渲染 27 项通过，包含港口范围外像素不变。截图：`artifacts/game/harbor-control/02-port-menu.png`。
- `tree_weather_preview`：实际调用游戏绘制函数，2 倍预览，20 FPS、5 秒、100 帧，起始累计时间 600 秒；前半段增强至飓风，后半段减弱，不作为无缝循环。逐帧校验根部下方地面像素不变。运行时去掉 `--headless`，加 `--rendering-method gl_compatibility --audio-driver Dummy`。输出 `artifacts/game/tree-weather/frames/` 和 `weather-transition.gif`。
- 已知原有测试问题：`ship_rescue_test` 29/30 项通过，电量耗尽检查残留约 `8.14e-8 E`，严格比较 `== 0` 失败；临时恢复修改前飞船逻辑也复现同样距离与残值。未修改救援逻辑或放宽测试断言。

未开展大量岛屿极端堆叠的长期压力测试。本次没有修改存档结构。
