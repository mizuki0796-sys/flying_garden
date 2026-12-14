# 五种墙块接入资料包 · 2026-11-10

先读 [当前接入说明](docs/guides/complex_ui/WALL_ART_INTEGRATION.md)，打开 [素材浏览](index.html)。
机器清单：[integration_catalog.json](asset-library/01_islands_sky/flying_garden_wall_tiles_v1/integration_catalog.json)。

当前36张单块、5张基础母版、五种整墙效果、连接脚本、局部patch/mask、提示词和验证记录均已归档。
内到外为原木→碎石→混凝土→整体水泥→合金，素材编号4→1→2→5→3。

连接补绘仅适配已有固定布局；整体水泥为整幅生成效果，尚无可复用接缝层。未接入游戏，不是通用自动拼接资源包。
game/project.godot只用于复现预览；reference-code是当前游戏代码参考，禁止整包覆盖游戏。
旧文档、旧效果、raw和制作脚本为溯源，当前选择以清单和当前接入说明为准。部分历史脚本需本机依赖；当前四类连接复现见接入说明。
MANIFEST.json记录包内文件哈希；不要改动交接包原件，在副本里运行会重写预览结果的脚本。
