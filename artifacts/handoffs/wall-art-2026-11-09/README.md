# flying_garden 墙体美术工作对接包

归档日期：2026-11-09。状态：候选素材与预览，未最终采用，未接入游戏。

请先阅读 [工作对接文件](docs/guides/complex_ui/WALL_ART_HANDOFF_2026-11-09.md)。

## 快速查看

- [当前十二张原木大墙混排](artifacts/wall-world-preview/wood-mix-12.png)
- [六张原版变体](asset-library/01_islands_sky/flying_garden_wall_tiles_v1/wood_variants_a/overview.png)
- [六张旧化变体](asset-library/01_islands_sky/flying_garden_wall_tiles_v1/wood_variants_aged_v1/overview.png)
- [五种基础墙块目录](asset-library/01_islands_sky/flying_garden_wall_tiles_v1/README.md)
- [100 格浮岛同尺度对比](artifacts/wall-world-preview/island-100-comparison.png)
- [围墙整体与局部](artifacts/wall-world-preview/preview.html)

最新配置：内到外 4→1→2→5→3，厚度 5/4/3/2/1，总厚 15 格；每块血量为初级普通地块的 3/5/7/9/11 倍；内径 20000 格。

下一项：原木墙块要像空岛一样连续衔接，消除直接堆叠感。此项尚未执行完成；用户拍板后才能采用。

目录保留项目相对路径，原版和旧化版同名 a1—a6 位于不同文件夹，勿混放覆盖。历史 continuity-candidate-a 文件仅供追溯，不是当前母版。

这是工作素材包，不是完整可运行工程。没有打包引擎、插件、依赖和整个游戏；代码快照用于对照，不应直接覆盖现有项目。没有加入无关功能修改。

MANIFEST.json 保存包内各文件大小和 SHA-256；ZIP 已逐项校验。
