# 空中旅人 · 迭代资料

2026-12-14 的独立归档。日常开发请打开 [main](https://github.com/mizuki0796-sys/flying_garden/tree/main)，游戏本体在 [game](https://github.com/mizuki0796-sys/flying_garden/tree/main/game)。

| 资料 | 位置 |
| --- | --- |
| 制作稿、实机截图、动画、性能数据、验收 | [artifacts/game](artifacts/game) · [日志](artifacts/logs) · [报告](artifacts/reports) |
| 交付件的展开内容、打包和验证记录 | [墙体交付](artifacts/handoffs) · [历史工程](artifacts/backups) |
| 作曲留档 | [乐谱和试听](artifacts/music) |
| 美术素材 | [在用](【当前游戏在用】美术图片) · [备用、过程和历史](【未用于当前游戏】美术图片) · [素材库](asset-library) |
| 试验脚本、性能采样、早期方案 | [历史试验](records/iteration-lab) · [本次工程验证](records/verification-2026-12-14) |
| 文件大小及 SHA-256 | [归档清单](FILES.tsv) · [仅在本机保留的整包校验值](records/local-packages.sha256) |

建议单独下载本分支或克隆到空目录，避免覆盖工作目录里的同名资料。普通克隆会同时获取资料历史，只取游戏工程可用 `git clone --single-branch --branch main https://github.com/mizuki0796-sys/flying_garden.git`。

历史工程保留当时的说明和路径。2026-11-05 备份已提取工程、工具、文档和有差异的素材及记录，相同的素材与记录共用本分支顶层目录。旧爷爷工程的基础提交见 [f60885c](https://github.com/mizuki0796-sys/flying_garden/commit/f60885cde97c173ca34d7728f8d6f870a23a3cd1)。测试表的模拟填写内容不代表作者决定。部分试验脚本原来在项目根目录的 `.codex_tmp` 下，复现时需核对相对路径及工具依赖。记录中的本机用户目录名以 `USER` 代替。未收录本机 Git 配置、浏览器数据、存档、运行时、离线模型或玩家安装包。

素材来源和许可见 [LICENSE_INDEX](asset-library/LICENSE_INDEX.md)。Farming Tool Icons by Calciumtrice, [CC BY 3.0](https://creativecommons.org/licenses/by/3.0/)，[原作](https://opengameart.org/content/farming-tool-icons)。sprite-gen 的工具验证样例包含背景替换、抽帧及循环测试输出，见[验证记录](artifacts/tools/sprite-gen-trial/README.md)、[许可](artifacts/tools/sprite-gen-trial/sprite-gen-LICENSE)和[声明](artifacts/tools/sprite-gen-trial/sprite-gen-NOTICE)。
