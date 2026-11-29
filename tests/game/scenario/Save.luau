-- セーブと読み込み（タスク2）。保存 → 読み込みで値が一致し、おかしな値は補正される
return function(H)
	local p = H.player
	local Actor = require(game:GetService("ReplicatedStorage").RPG.Data.Actors).Hero
	H.check("G2-4 loaded", p:GetAttribute("DataLoaded") == true, "mode=" .. tostring(H.hook("saveMode")))
	H.hook("wipe")
	local want = {
		Level = 4,
		Exp = 7,
		Gold = 123,
		QuestIndex = 2,
		QuestState = "active",
		QuestCount = 0,
		Kills = 12,
		Cleared = true,
	}
	for k, v in pairs(want) do
		p:SetAttribute(k, v)
	end
	H.hook("setItem", { id = "Herb", n = 3 })
	H.hook("setItem", { id = "IronSword", n = 1 })
	H.hook("setItem", { id = "CopperSword", n = 1 })
	H.hook("setItem", { id = "WoodShield", n = 1 })
	H.hook("equip", { slot = "Weapon", id = "IronSword" })
	H.hook("equip", { slot = "Armor", id = "WoodShield" })
	H.check("G2-1 save ok", H.hook("save") == true)
	H.hook("reload")
	local diffs = {}
	for k, v in pairs(want) do
		if p:GetAttribute(k) ~= v then
			table.insert(diffs, k)
		end
	end
	for _, id in ipairs({ "Herb", "IronSword", "CopperSword", "WoodShield" }) do
		if H.hook("count", id) ~= (id == "Herb" and 3 or 1) then
			table.insert(diffs, id)
		end
	end
	if p:GetAttribute("Weapon") ~= "IronSword" or p:GetAttribute("Armor") ~= "WoodShield" then
		table.insert(diffs, "equip")
	end
	H.check("G2-5 roundtrip", #diffs == 0, table.concat(diffs, ","))
	H.check(
		"G2-3 stats from level",
		p:GetAttribute("MaxHP") == Actor.Base.MaxHP + Actor.Growth.MaxHP * 3
			and p:GetAttribute("Atk") == Actor.Base.Atk + Actor.Growth.Atk * 3
	)
	H.check("G2-3 equip restored", p:GetAttribute("EquipAtk") == 9 and p:GetAttribute("EquipDef") == 3)
	-- おかしな値を直接セーブデータに書いて、読み込みで補正されるか
	H.hook("wipe")
	H.hook("saveRaw", {
		Level = -5,
		Exp = 99999,
		Gold = -10,
		Inventory = { Herb = 50, Bogus = 3 },
		Weapon = "Bogus",
		Armor = "Herb",
		QuestIndex = 99,
		QuestState = "hacked",
		Kills = -3,
		Cleared = "yes",
	})
	H.hook("reload")
	H.check(
		"G2-3 sanitize",
		p:GetAttribute("Level") == 1
			and p:GetAttribute("Gold") == 0
			and H.hook("count", "Herb") == 9
			and H.hook("count", "Bogus") == 0
			and p:GetAttribute("Weapon") == ""
			and p:GetAttribute("QuestIndex") == 3
			and p:GetAttribute("QuestState") == "none"
			and p:GetAttribute("Kills") == 0
			and p:GetAttribute("Cleared") == false
	)
	-- S1-3 古いセーブ（薬草の数・武器・盾）は、持ち物と装備に直して読む
	H.hook("wipe")
	H.hook("saveRaw", { Level = 2, Herbs = 4, Weapon = "CopperSword", Shield = "WoodShield" })
	H.hook("reload")
	H.check(
		"S1-3 old save migrated",
		H.hook("count", "Herb") == 4
			and H.hook("count", "CopperSword") == 1
			and p:GetAttribute("Weapon") == "CopperSword"
			and p:GetAttribute("Armor") == "WoodShield"
			and p:GetAttribute("EquipAtk") == 4
			and p:GetAttribute("EquipDef") == 3
	)
	H.reset()
	H.check(
		"G2-3 defaults",
		p:GetAttribute("Level") == 1 and p:GetAttribute("QuestIndex") == 1 and p:GetAttribute("Downed") == false
	)
end
