-- タスク2（保存と読み込み）の検証
local T = game.ServerStorage:WaitForChild("RPGTest", 10)
local p = game.Players:GetPlayers()[1]
local t0 = os.clock()
while not p:GetAttribute("DataLoaded") and os.clock() - t0 < 15 do
	task.wait(0.2)
end
local res = {}
local function check(id, cond, info)
	table.insert(res, (cond and "PASS " or "FAIL ") .. id .. (info and (" " .. info) or ""))
end
check("G2-4 loaded", p:GetAttribute("DataLoaded") == true, "mode=" .. tostring(T:Invoke("saveMode", p)))
T:Invoke("wipe", p)
local want = {
	Level = 4,
	Exp = 7,
	Gold = 123,
	Herbs = 3,
	Weapon = "IronSword",
	Shield = "WoodShield",
	QuestIndex = 2,
	QuestState = "active",
	QuestCount = 0,
	Kills = 12,
	Cleared = true,
}
for k, v in pairs(want) do
	p:SetAttribute(k, v)
end
check("G2-1 save ok", T:Invoke("save", p) == true)
T:Invoke("reload", p)
local diffs = {}
for k, v in pairs(want) do
	if p:GetAttribute(k) ~= v then
		table.insert(diffs, k)
	end
end
check("G2-5 roundtrip", #diffs == 0, table.concat(diffs, ","))
local C = require(game.ReplicatedStorage.RPG.Config)
check(
	"G2-3 stats from level",
	p:GetAttribute("MaxHP") == C.Base.MaxHP + C.Growth.MaxHP * 3
		and p:GetAttribute("Atk") == C.Base.Atk + C.Growth.Atk * 3
)
check("G2-3 equip restored", p:GetAttribute("EquipAtk") == 9 and p:GetAttribute("EquipDef") == 3)
T:Invoke("wipe", p)
for k, v in pairs({
	Level = -5,
	Exp = 99999,
	Gold = -10,
	Herbs = 50,
	Weapon = "Bogus",
	Shield = "Herb",
	QuestIndex = 99,
	QuestState = "hacked",
	Kills = -3,
	Cleared = "yes",
}) do
	p:SetAttribute(k, v)
end
T:Invoke("save", p)
T:Invoke("reload", p)
check(
	"G2-3 sanitize",
	p:GetAttribute("Level") == 1
		and p:GetAttribute("Gold") == 0
		and p:GetAttribute("Herbs") == 9
		and p:GetAttribute("Weapon") == ""
		and p:GetAttribute("QuestIndex") == 3
		and p:GetAttribute("QuestState") == "none"
		and p:GetAttribute("Kills") == 0
		and p:GetAttribute("Cleared") == false
)
T:Invoke("wipe", p)
T:Invoke("reload", p)
check("G2-3 defaults", p:GetAttribute("Level") == 1 and p:GetAttribute("QuestIndex") == 1)
return table.concat(res, "\n")
