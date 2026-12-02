-- M55Check (PLAN.md M55, owner 2 Dec 2026: "let players buy skins in lobby and from showcase in
-- lobby"): press Play (1 player, in the lobby), then paste the whole file into the Command Bar (it
-- runs on the client). Checks the prompts HUDClient puts on the Mythic Armory: "Rent or craft" (F,
-- gamepad X) on each of the six guns, named after the gun, and "Browse skins" (G) on the sign.
-- ponytail: a Command Bar script cannot fire a ProximityPrompt (InputHoldBegin does nothing there,
-- the Daily Spin prompt too), so what a press opens is a hand test: walk up, press F or G, see the
-- Wardrobe with that gun's Rent buttons. Buys nothing, saves nothing.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = require(ReplicatedStorage.Shared)
local failed = 0
local function report(name, ok, detail)
	if not ok then
		failed += 1
	end
	print(string.format("[M55Check] %s  %s  %s", if ok then "PASS" else "FAIL", name, detail))
end

local armory = workspace:WaitForChild("LobbyDecor"):WaitForChild("MythicArmory")
task.wait(1) -- HUDClient adds the prompts once LobbyDecor is there
local guns, good = 0, 0
for _, gun in armory:GetChildren() do
	local id = string.match(gun.Name, "^ArmoryGun_(.+)$")
	if id then
		guns += 1
		local prompt = gun:FindFirstChild("ShopPrompt", true) :: ProximityPrompt?
		local item = Shared.crateItem(id)
		local ok = prompt ~= nil and prompt.ActionText == "Rent or craft" and item ~= nil and prompt.ObjectText == item.name
			and prompt.KeyboardKeyCode == Enum.KeyCode.F and prompt.GamepadKeyCode == Enum.KeyCode.ButtonX and Shared.rentPrice(id) ~= nil
		good += if ok then 1 else 0
		report("armory " .. id, ok, if prompt then prompt.ObjectText .. " / " .. prompt.ActionText else "no prompt")
	end
end
report("six armory guns", guns == 6 and good == 6, string.format("%d guns, %d with a prompt", guns, good))
local sign = armory:FindFirstChild("ArmorySign")
local prompt = sign and sign:FindFirstChild("ShopPrompt") :: ProximityPrompt?
local signText = if prompt then prompt.ActionText .. " " .. prompt.KeyboardKeyCode.Name else "no prompt"
report("sign browses skins", prompt ~= nil and prompt.ActionText == "Browse skins" and prompt.KeyboardKeyCode == Enum.KeyCode.G, signText)
print(string.format("[M55Check] done: %d failed", failed))
