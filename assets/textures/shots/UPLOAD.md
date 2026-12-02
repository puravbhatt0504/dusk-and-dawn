# Shot effect icons: upload list (PLAN.md M48 Shots)

Not uploaded. After the owner approves `design/cosmetics/shot-images.html`, upload each PNG below
(Studio Asset Manager > Bulk Import, as for the gun skins) and put its **image** asset id in
`Shared.ShotImages` in `src/shared/Shared.luau` as `"rbxassetid://<id>"` (not `SkinImages`: both lists have a `Default`).
Check: `python -I assets/textures/skins/render_skins.py --shots --check --filled` prints `ok: 12 shot effects`.

| File | Shot id (`Shared.ShotImages` key) | Name | Rarity |
|---|---|---|---|
| `assets/textures/shots/Default.png` | `Default` | Default | free |
| `assets/textures/shots/ShotEmber.png` | `ShotEmber` | Ember | Rare |
| `assets/textures/shots/ShotFrost.png` | `ShotFrost` | Frost | Rare |
| `assets/textures/shots/ShotToxic.png` | `ShotToxic` | Toxic | Rare |
| `assets/textures/shots/ShotGilded.png` | `ShotGilded` | Gilded | Rare |
| `assets/textures/shots/ShotComet.png` | `ShotComet` | Comet | Epic |
| `assets/textures/shots/ShotSakura.png` | `ShotSakura` | Sakura | Epic |
| `assets/textures/shots/ShotNeon.png` | `ShotNeon` | Neon | Epic |
| `assets/textures/shots/ShotDragon.png` | `ShotDragon` | Dragonbreath | Legendary |
| `assets/textures/shots/ShotAurora.png` | `ShotAurora` | Aurora | Legendary |
| `assets/textures/shots/ShotSupernova.png` | `ShotSupernova` | Supernova | Mythic |
| `assets/textures/shots/ShotEclipse.png` | `ShotEclipse` | Eclipse | Mythic |
