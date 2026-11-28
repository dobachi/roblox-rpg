-- セーブと読み込み（タスク2）。保存 → 読み込みで値が一致し、おかしな値は補正される
return function(H)
	local p = H.player
	local C = require(game:GetService("ReplicatedStorage").RPG.Config)
	H.check("G2-4 loaded", p:GetAttribute("DataLoaded") == true, "mode=" .. tostring(H.hook("saveMode")))
	H.hook("wipe")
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
	H.check("G2-1 save ok", H.hook("save") == true)
	H.hook("reload")
	local diffs = {}
	for k, v in pairs(want) do
		if p:GetAttribute(k) ~= v then
			table.insert(diffs, k)
		end
	end
	H.check("G2-5 roundtrip", #diffs == 0, table.concat(diffs, ","))
	H.check(
		"G2-3 stats from level",
		p:GetAttribute("MaxHP") == C.Base.MaxHP + C.Growth.MaxHP * 3
			and p:GetAttribute("Atk") == C.Base.Atk + C.Growth.Atk * 3
	)
	H.check("G2-3 equip restored", p:GetAttribute("EquipAtk") == 9 and p:GetAttribute("EquipDef") == 3)
	H.hook("wipe")
	local broken = {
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
	}
	for k, v in pairs(broken) do
		p:SetAttribute(k, v)
	end
	H.hook("save")
	H.hook("reload")
	H.check(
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
	H.reset()
	H.check(
		"G2-3 defaults",
		p:GetAttribute("Level") == 1 and p:GetAttribute("QuestIndex") == 1 and p:GetAttribute("Downed") == false
	)
end
