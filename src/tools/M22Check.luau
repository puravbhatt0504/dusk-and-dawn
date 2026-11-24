-- M22Check (PLAN.md M22): paste into the Command Bar during Play (or edit mode). Prints PASS,
-- FAIL or SKIP per texture set: a made variant has its 3 maps and is the base override of its
-- material. A set whose ids are still 0 in SetupPlace is not made, so it says SKIP.
local MaterialService = game:GetService("MaterialService")
local failed = 0
local function report(name, ok, detail)
	if not ok then
		failed += 1
	end
	print(string.format("[M22Check] %s  %s  %s", if ok then "PASS" else "FAIL", name, detail))
end

local made = 0
for _, material in { "Grass", "WoodPlanks", "Wood", "Brick", "Sandstone", "Cobblestone", "Fabric", "Slate", "Basalt", "Granite", "Glacier", "Ice", "Marble", "Metal", "Limestone", "LeafyGrass", "Pebble" } do
	local name = "DD_" .. material
	local variant = MaterialService:FindFirstChild(name)
	if not (variant and variant:IsA("MaterialVariant")) then
		print(string.format("[M22Check] SKIP  %s  not made yet (ids 0 in SetupPlace TEXTURES)", name))
	else
		made += 1
		local base = Enum.Material[material]
		local override = MaterialService:GetBaseMaterialOverride(base)
		local maps = variant.ColorMap ~= "" and variant.NormalMap ~= "" and variant.RoughnessMap ~= ""
		report(name, variant.BaseMaterial == base and override == name and maps, string.format("base %s, override %q, maps %s", variant.BaseMaterial.Name, override, if maps then "3 set" else "missing"))
	end
end

local Lighting = game:GetService("Lighting")
report("LightingStyle", Lighting.LightingStyle == Enum.LightingStyle.Realistic, tostring(Lighting.LightingStyle))
report("environment", Lighting.EnvironmentDiffuseScale == 1 and Lighting.EnvironmentSpecularScale == 1, string.format("diffuse %.2f, specular %.2f", Lighting.EnvironmentDiffuseScale, Lighting.EnvironmentSpecularScale))
print(string.format("[M22Check] done: %d made, %d failed", made, failed))
