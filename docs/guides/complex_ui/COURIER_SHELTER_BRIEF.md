# 寻路机器人出场与避灾

机器人沿用 `game/assets/pixel_v2/vehicles/courier_bot.png`，SHA-256 为 `BE64F700D1CD57CDC66820721D9F9294C7FB171616AB3BF7D5BF70CB2FAB9A99`。当前核心储能室使用第五版胡桃木箍仓。运行时建筑为 `game/assets/pixel_v2/facilities/core_walnut.png`（88×76），选稿母版为 `artifacts/game/core-courier-door-preview/walnut-master.png`。

天气安全时，开局、读档、交货和避灾结束后即开始巡游。每到一个格点便在相邻可通行地块中选择下一站。取货动作耗时 0.28 秒，随后载货飞回当前核心。交货的进门动作播完即可接上出门动作；途中收到新的取货指令仍可调度。雷暴、雪天、飓风覆盖岛屿时，机器人以每秒 220 游戏像素直飞核心，在室内避灾，灾害解除即恢复巡游。

核心室按底座排序。机器人飞行时按地面投影与周围物体排序，经过门槛时夹在门洞与门扇之间。木门沿左边固定轴切换八档像素门形。普通储能室沿用原建筑，核心搬迁时木箍仓外观、木框菜单和机器人的归仓位置一起转移。

运行 `--path game --script res://tests/island_courier_test.gd` 校验连续巡游、交货、灾中避难及天气恢复。图形模式运行 `--path game --script res://tests/core_courier_depth_test.gd -- --capture` 可复现普通与缓存渲染的遮挡检查，并生成核心室实机录制帧和树冠前后对照。

实机复现使用 `--path game --script res://tests/island_courier_test.gd -- --shelter-preview`。种子为 11，采样 12 FPS，共 60 帧。第 18 帧派发取货，第 36 帧在岛上生成雷暴。预览帧、四帧对照和 GIF 位于 `artifacts/game/courier-shelter/`。
