# 空中旅人

《空中旅人》是一个使用 Godot 4.7 制作的空岛游戏。来自往昔不同国家与文明的幸存者被困在同一堵墙内。旅途中，有些人会登上玩家的岛，成为朋友，留下纪念品。他们的经历和选择推动主线剧情。

每次开工遵循[《项目圣经》](项目圣经.md)。作者可以直接修改正文，或在对话中指定要调整的规则和适用范围。

## 打开项目

- 使用 Godot 4.7 打开 [`game/project.godot`](game/project.godot)。
- 运行和测试说明见 [`game/README.md`](game/README.md)。
- 工程进度见 [项目待办](docs/guides/项目待办.html)、[搭建流程树](docs/guides/项目搭建流程树.html) 和 [12 月 13 日项目概述](docs/项目整体概述-2026-12-13.html)。
- 制作规范、机制说明、设计审阅表统一见 [指导文档目录](docs/guides/README.md)。
- 第三方素材授权见 [`game/THIRD_PARTY_NOTICES.md`](game/THIRD_PARTY_NOTICES.md)。

## 项目材料

| 要找什么 | 从这里打开 |
| --- | --- |
| 找一张图 | [游戏资源](game/assets/) · [在用与备用图片归档](https://github.com/mizuki0796-sys/flying_garden/tree/codex/iteration-archive) · [美术素材总索引](https://github.com/mizuki0796-sys/flying_garden/blob/codex/iteration-archive/artifacts/reports/美术素材总索引.html) |
| 继续制作美术 | [画风与草地母版](docs/guides/STYLE_GUIDE.md) · [对象任务单和提示词](docs/guides/complex_ui/README.md) · [拆件、生成与导出脚本](game/art_templates/complex_ui/) · [原素材和外部包](https://github.com/mizuki0796-sys/flying_garden/tree/codex/iteration-archive/asset-library) · [下载来源与许可](asset-library/LICENSE_INDEX.md) |
| 查故事和玩法 | [风车帽爷爷到访剧本](docs/guides/design/风车帽爷爷到访剧本.md) · [爷爷闲聊故事表](docs/guides/design/爷爷闲聊故事表.html) · [机制审阅表（2026-11-11）](docs/guides/design/当前游戏机制审阅表-2026-11-11.html) · [已废止的登岛战斗原型](docs/guides/combat/LANDING_PROTOTYPE.md) |
| 找音乐和音效 | [《带着家去远方》制作留档](https://github.com/mizuki0796-sys/flying_garden/tree/codex/iteration-archive/artifacts/music) · [游戏内配乐、环境声和操作音](game/assets/audio/) · [声音试听与审阅](docs/guides/design/游戏声音审阅表.html) · 项目外曲库位置见 [AGENTS.md](AGENTS.md) |
| 继续迭代 | [机制修改工具和历次审阅表](tools/mechanics-planner/) · [专项测试和预览脚本](game/tests/) · [近期验收](artifacts/game/) · [历次报告](artifacts/reports/) |
| 重制音效 | [交互音效脚本](tools/make_interaction_foley.py) · [天气自然音脚本](tools/make_nature_audio.py) |
| 复核游戏表现 | [实机截图、动画和测试输出](https://github.com/mizuki0796-sys/flying_garden/tree/codex/iteration-archive/artifacts/game) · [运行日志](https://github.com/mizuki0796-sys/flying_garden/tree/codex/iteration-archive/artifacts/logs) |
| 找交付件或旧版本 | [墙体美术与接入交付](https://github.com/mizuki0796-sys/flying_garden/tree/codex/iteration-archive/artifacts/handoffs) · [Windows 构建脚本](packaging/windows_offline.py) · [历史工程](https://github.com/mizuki0796-sys/flying_garden/tree/codex/iteration-archive/artifacts/backups) |

## 仓库范围

2026-12-14 · `main` 将可运行工程放在 `game/`，文档、工具、打包和验收记录分别在 `docs/`、`tools/`、`packaging/` 和 `artifacts/`。Godot 需要通过 `res://` 加载的测试及美术模板保留原路径。

大体积素材、过程记录和历史工程单独保存在 [codex/iteration-archive](https://github.com/mizuki0796-sys/flying_garden/tree/codex/iteration-archive)，附 [逐文件校验清单](https://github.com/mizuki0796-sys/flying_garden/blob/codex/iteration-archive/FILES.tsv)。建议将资料下载到单独的空目录。历史文档内的相对路径以当时工作目录为准。运行时、缓存、个人存档和整包构建产物保留在本机。

只下载日常开发所需的分支可运行 `git clone --single-branch --branch main https://github.com/mizuki0796-sys/flying_garden.git`。

音效制作脚本依赖 NumPy 和 SciPy。天气自然音脚本还会从 `.codex_tmp/video-tools/imageio_ffmpeg/binaries/` 读取 FFmpeg。运行前请备份 `game/assets/audio/`，脚本会覆盖同名文件。

