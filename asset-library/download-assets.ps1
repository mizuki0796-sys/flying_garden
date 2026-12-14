param(
    [switch]$Force
)

$ErrorActionPreference = 'Stop'
$libraryRoot = Split-Path -Parent $MyInvocation.MyCommand.Path

$assets = @(
    # 01 - Floating islands and sky terrain
    @{ Category = '01_islands_sky'; Pack = 'oga_field_of_floating_islands_cc0'; File = 'tiles_16.png'; Url = 'https://opengameart.org/sites/default/files/tiles_16.png' },
    @{ Category = '01_islands_sky'; Pack = 'oga_field_of_floating_islands_cc0'; File = 'tiles_packed.png'; Url = 'https://opengameart.org/sites/default/files/tiles_packed_1.png' },
    @{ Category = '01_islands_sky'; Pack = 'oga_field_of_floating_islands_cc0'; File = 'snow-expansion.png'; Url = 'https://opengameart.org/sites/default/files/snow-expansion.png' },
    @{ Category = '01_islands_sky'; Pack = 'oga_floating_islands_cc0'; File = 'Buch_Tiles.png'; Url = 'https://opengameart.org/sites/default/files/Buch_Tiles.png' },
    @{ Category = '01_islands_sky'; Pack = 'oga_surt_cc0_scraps'; File = 'all-surt-concept-color.zip'; Url = 'https://opengameart.org/sites/default/files/all-surt-concept-color.zip' },
    @{ Category = '01_islands_sky'; Pack = 'kenney_pixel_platformer_farm_cc0'; File = 'kenney_pixel-platformer-farm-expansion.zip'; Url = 'https://kenney.nl/media/pages/assets/pixel-platformer-farm-expansion/0d64009c0e-1668789813/kenney_pixel-platformer-farm-expansion.zip' },

    # 02 - Farming, crops and ground tiles
    @{ Category = '02_farming_crops'; Pack = 'oga_farming_crops_16x16_cc0'; File = 'FarmingCrops16x16.zip'; Url = 'https://opengameart.org/sites/default/files/FarmingCrops16x16.zip' },
    @{ Category = '02_farming_crops'; Pack = 'oga_farming_set_cc0'; File = 'Farming Stuff.zip'; Url = 'https://opengameart.org/sites/default/files/Farming%20Stuff.zip' },
    @{ Category = '02_farming_crops'; Pack = 'oga_free_farm_assets_2d_cc0'; File = 'farm.zip'; Url = 'https://opengameart.org/sites/default/files/farm_0.zip' },
    @{ Category = '02_farming_crops'; Pack = 'oga_2d_vegetables_cc0'; File = 'Vegetables.png'; Url = 'https://opengameart.org/sites/default/files/Vegetables_0.png' },
    @{ Category = '02_farming_crops'; Pack = 'oga_2d_vegetables_cc0'; File = 'Vegetables_Slices.png'; Url = 'https://opengameart.org/sites/default/files/Vegetables_Slices_0.png' },
    @{ Category = '02_farming_crops'; Pack = 'oga_2d_vegetables_cc0'; File = 'Palette_Vegetables.png'; Url = 'https://opengameart.org/sites/default/files/Palette_Vegetables.png' },
    @{ Category = '02_farming_crops'; Pack = 'oga_2d_vegetables_cc0'; File = 'Palette_Slices.png'; Url = 'https://opengameart.org/sites/default/files/Palette_Slices.png' },
    @{ Category = '02_farming_crops'; Pack = 'oga_farm_sprites_cc0'; File = 'Slot.png'; Url = 'https://opengameart.org/sites/default/files/Slot_0.png' },
    @{ Category = '02_farming_crops'; Pack = 'oga_farm_sprites_cc0'; File = 'SelectedSlot.png'; Url = 'https://opengameart.org/sites/default/files/SelectedSlot_0.png' },
    @{ Category = '02_farming_crops'; Pack = 'oga_farm_sprites_cc0'; File = 'EmptySlot.png'; Url = 'https://opengameart.org/sites/default/files/EmptySlot_2.png' },
    @{ Category = '02_farming_crops'; Pack = 'oga_farm_sprites_cc0'; File = 'FarmLand.png'; Url = 'https://opengameart.org/sites/default/files/FarmLand_2.png' },
    @{ Category = '02_farming_crops'; Pack = 'oga_farm_sprites_cc0'; File = 'Seeds.png'; Url = 'https://opengameart.org/sites/default/files/Seeds_0.png' },
    @{ Category = '02_farming_crops'; Pack = 'oga_farm_sprites_cc0'; File = 'Seeds2.png'; Url = 'https://opengameart.org/sites/default/files/Seeds2_0.png' },
    @{ Category = '02_farming_crops'; Pack = 'oga_simple_farm_tiles_cc0'; File = 'farm_tiles.png'; Url = 'https://opengameart.org/sites/default/files/farm_tiles.png' },
    @{ Category = '02_farming_crops'; Pack = 'oga_season_environment_cc0'; File = 'tileset_cold.png'; Url = 'https://opengameart.org/sites/default/files/tileset_cold.png' },
    @{ Category = '02_farming_crops'; Pack = 'oga_season_environment_cc0'; File = 'tileset_desert.png'; Url = 'https://opengameart.org/sites/default/files/tileset_desert_0.png' },
    @{ Category = '02_farming_crops'; Pack = 'oga_season_environment_cc0'; File = 'tileset_farm.png'; Url = 'https://opengameart.org/sites/default/files/tileset_farm.png' },

    # 03 - Characters and animals
    @{ Category = '03_characters_animals'; Pack = 'oga_base_character_16x16_cc0'; File = 'Hero.png'; Url = 'https://opengameart.org/sites/default/files/Hero.png' },
    @{ Category = '03_characters_animals'; Pack = 'oga_animal_sprites_cc0'; File = 'animals_for_OHRRPGCE.zip'; Url = 'https://opengameart.org/sites/default/files/animals_for_OHRRPGCE_1.zip' },
    @{ Category = '03_characters_animals'; Pack = 'oga_chick_cc0'; File = 'chick-1.0.zip'; Url = 'https://opengameart.org/sites/default/files/chick-1.0.zip' },
    @{ Category = '03_characters_animals'; Pack = 'oga_chicken_and_pen_cc0'; File = 'chicken.png'; Url = 'https://opengameart.org/sites/default/files/chicken_9.png' },
    @{ Category = '03_characters_animals'; Pack = 'kenney_animal_pack_cc0'; File = 'kenney_animal-pack.zip'; Url = 'https://kenney.nl/media/pages/assets/animal-pack/480cf9f223-1677669996/kenney_animal-pack.zip' },

    # 04 - Buildings and props
    @{ Category = '04_buildings_props'; Pack = 'oga_isaiah658_pixel_pack_cc0'; File = 'isaiah658-pixel-pack-1.zip'; Url = 'https://opengameart.org/sites/default/files/isaiah658%27s-Pixel-Pack-%231_0.zip' },

    # 05 - UI, controls, inventory and food icons
    @{ Category = '05_ui_icons'; Pack = 'oga_farming_tool_icons_cc_by_3'; File = 'farm_tool_icons.png'; Url = 'https://opengameart.org/sites/default/files/farm%20tool%20icons%20calciumtrice.png' },
    @{ Category = '05_ui_icons'; Pack = 'oga_cc0_food_icons'; File = 'food-ocal.zip'; Url = 'https://opengameart.org/sites/default/files/food-ocal_0.zip' },
    @{ Category = '05_ui_icons'; Pack = 'oga_cc0_food_icons'; File = 'food-ocal-scalable.zip'; Url = 'https://opengameart.org/sites/default/files/food-ocal-scalable.zip' },
    @{ Category = '05_ui_icons'; Pack = 'oga_cc0_food_icons'; File = 'food-7soul1.zip'; Url = 'https://opengameart.org/sites/default/files/food-7soul1_20201212.zip' },
    @{ Category = '05_ui_icons'; Pack = 'oga_cc0_food_icons'; File = 'food-arlantr.zip'; Url = 'https://opengameart.org/sites/default/files/food-arlantr_20201229.zip' },
    @{ Category = '05_ui_icons'; Pack = 'oga_cc0_food_icons'; File = 'food-bluecarrot16.zip'; Url = 'https://opengameart.org/sites/default/files/food-bluecarrot16_20201221_0.zip' },
    @{ Category = '05_ui_icons'; Pack = 'oga_cc0_food_icons'; File = 'food-dcss.zip'; Url = 'https://opengameart.org/sites/default/files/food-dcss_20201222.zip' },
    @{ Category = '05_ui_icons'; Pack = 'oga_cc0_food_icons'; File = 'food-fleurman.zip'; Url = 'https://opengameart.org/sites/default/files/food-fleurman_0.zip' },
    @{ Category = '05_ui_icons'; Pack = 'oga_cc0_food_icons'; File = 'food-glitch.zip'; Url = 'https://opengameart.org/sites/default/files/food-glitch_0.zip' },
    @{ Category = '05_ui_icons'; Pack = 'oga_cc0_food_icons'; File = 'food-glitch-scalable.zip'; Url = 'https://opengameart.org/sites/default/files/food-glitch-scalable.zip' },
    @{ Category = '05_ui_icons'; Pack = 'oga_cc0_food_icons'; File = 'food-homohikka.zip'; Url = 'https://opengameart.org/sites/default/files/food-homohikka.zip' },
    @{ Category = '05_ui_icons'; Pack = 'oga_cc0_food_icons'; File = 'food-jetrel.zip'; Url = 'https://opengameart.org/sites/default/files/food-jetrel_20201222.zip' },
    @{ Category = '05_ui_icons'; Pack = 'oga_cc0_food_icons'; File = 'food-melle.zip'; Url = 'https://opengameart.org/sites/default/files/food-melle_0.zip' },
    @{ Category = '05_ui_icons'; Pack = 'oga_cc0_food_icons'; File = 'food-thekingphoenix.zip'; Url = 'https://opengameart.org/sites/default/files/food-thekingphoenix_0.zip' },
    @{ Category = '05_ui_icons'; Pack = 'oga_cc0_food_icons'; File = 'food-wikimedia.zip'; Url = 'https://opengameart.org/sites/default/files/food-wikimedia_20230225.zip' },
    @{ Category = '05_ui_icons'; Pack = 'oga_cc0_food_icons'; File = 'food-other.zip'; Url = 'https://opengameart.org/sites/default/files/food-other_20230225.zip' },
    @{ Category = '05_ui_icons'; Pack = 'kenney_pixel_ui_cc0'; File = 'kenney_pixel-ui-pack.zip'; Url = 'https://kenney.nl/media/pages/assets/pixel-ui-pack/821e760f21-1677661508/kenney_pixel-ui-pack.zip' },
    @{ Category = '05_ui_icons'; Pack = 'kenney_ui_pack_cc0'; File = 'kenney_ui-pack.zip'; Url = 'https://kenney.nl/media/pages/assets/ui-pack/f651646eab-1718203990/kenney_ui-pack.zip' },
    @{ Category = '05_ui_icons'; Pack = 'kenney_input_prompts_pixel_cc0'; File = 'kenney_input-prompts-pixel.zip'; Url = 'https://kenney.nl/media/pages/assets/input-prompts-pixel/84a40a31f6-1774771309/kenney_input-prompts-pixel.zip' },
    @{ Category = '05_ui_icons'; Pack = 'kenney_input_prompts_hd_cc0'; File = 'kenney_input-prompts-1.5.zip'; Url = 'https://kenney.nl/media/pages/assets/input-prompts/8de120163f-1783763952/kenney_input-prompts_1.5.zip' },

    # 06 - Weather and VFX
    @{ Category = '06_weather_vfx'; Pack = 'oga_pixel_art_clouds_cc0'; File = 'pixel_art_clouds.zip'; Url = 'https://opengameart.org/sites/default/files/pixel_art_clouds.zip' },
    @{ Category = '06_weather_vfx'; Pack = 'oga_2d_pixel_clouds_cc0'; File = 'Background2.png'; Url = 'https://opengameart.org/sites/default/files/Background2_0.png' }
)

$client = [System.Net.Http.HttpClient]::new()
$client.DefaultRequestHeaders.UserAgent.ParseAdd('flying_garden-asset-organizer/1.0')

try {
    foreach ($asset in $assets) {
        $packRoot = Join-Path $libraryRoot (Join-Path $asset.Category $asset.Pack)
        $originalRoot = Join-Path $packRoot 'original'
        $filesRoot = Join-Path $packRoot 'files'
        New-Item -ItemType Directory -Path $originalRoot -Force | Out-Null
        New-Item -ItemType Directory -Path $filesRoot -Force | Out-Null

        $target = Join-Path $originalRoot $asset.File
        if ($Force -or -not (Test-Path -LiteralPath $target)) {
            Write-Host "Downloading $($asset.File)"
            $bytes = $client.GetByteArrayAsync($asset.Url).GetAwaiter().GetResult()
            [System.IO.File]::WriteAllBytes($target, $bytes)
        }

        if ([System.IO.Path]::GetExtension($target) -ieq '.zip') {
            Write-Host "Extracting $($asset.File)"
            Expand-Archive -LiteralPath $target -DestinationPath $filesRoot -Force
        } else {
            Copy-Item -LiteralPath $target -Destination (Join-Path $filesRoot $asset.File) -Force
        }
    }
}
finally {
    $client.Dispose()
}

Write-Host "Asset library ready: $libraryRoot"
