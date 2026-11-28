-- 途中から遊べるデバッグ機能（タスク8）。すべてのフェーズに飛び、強さの操作も確かめる
return function(H)
	local p = H.player
	local C = require(game:GetService("ReplicatedStorage").RPG.Config)
	local Data = game:GetService("ReplicatedStorage").RPG.Data
	local Quests, Items = require(Data.Quests), require(Data.Items)
	local DebugData = require(Data.Debug)
	H.check("D2 debug enabled in Studio", game:GetService("ReplicatedStorage").RPG:GetAttribute("DebugEnabled") == true)
	local qIndex, items = {}, {}
	for i, q in ipairs(Quests) do
		qIndex[q.Id] = i
	end
	for _, it in ipairs(Items) do
		items[it.Id] = it
	end
	for _, ph in ipairs(DebugData.Phases) do
		H.hook("phase", ph.Id)
		task.wait(0.3)
		local bad = {}
		local function eq(k, want)
			if p:GetAttribute(k) ~= want then
				table.insert(bad, ("%s=%s(want %s)"):format(k, tostring(p:GetAttribute(k)), tostring(want)))
			end
		end
		eq("Level", ph.Level)
		eq("Gold", ph.Gold)
		eq("Herbs", ph.Herbs)
		eq("Weapon", ph.Weapon or "")
		eq("Shield", ph.Shield or "")
		eq("EquipAtk", ph.Weapon and items[ph.Weapon].Atk or 0)
		eq("EquipDef", ph.Shield and items[ph.Shield].Def or 0)
		eq("QuestIndex", ph.Quest and qIndex[ph.Quest] or #Quests + 1)
		eq("QuestState", ph.Quest and (ph.QuestState or "none") or "none")
		eq("QuestCount", ph.QuestCount or 0)
		eq("Cleared", ph.Cleared == true)
		eq("HP", C.Base.MaxHP + C.Growth.MaxHP * (ph.Level - 1))
		eq("DebugSession", true)
		eq("DebugPhase", ph.Id)
		local pos = p.Character.HumanoidRootPart.Position
		if (Vector3.new(pos.X, 0, pos.Z) - Vector3.new(ph.Position.X, 0, ph.Position.Z)).Magnitude > 1 then
			table.insert(bad, "position")
		end
		H.check("D1 phase " .. ph.Id, #bad == 0, table.concat(bad, ", "))
	end
	H.check("D3 save skipped in debug session", H.hook("save") == false)
	H.hook("debugAction", "boost")
	H.check(
		"D7 boost",
		p:GetAttribute("MaxHP") == DebugData.Boost.MaxHP and p:GetAttribute("Atk") == DebugData.Boost.Atk
	)
	p:SetAttribute("HP", 1)
	H.hook("debugAction", "heal")
	H.check("D7 heal", p:GetAttribute("HP") == p:GetAttribute("MaxHP"))
	local lv = p:GetAttribute("Level")
	H.hook("debugAction", "levelUp")
	H.check("D7 levelUp", p:GetAttribute("Level") == lv + 1)
	local g = p:GetAttribute("Gold")
	H.hook("debugAction", "rich")
	H.check("D7 rich", p:GetAttribute("Gold") == g + 1000 and p:GetAttribute("Herbs") == C.MaxHerbs)
	-- 戦闘中に飛ぶ
	H.hook("phase", "goblinHunt")
	task.wait(3.5)
	H.hook("battle", "Goblin")
	local wasInBattle = p:GetAttribute("InBattle")
	H.check("D7 actions refused in battle", H.hook("debugAction", "heal") == false)
	H.hook("phase", "beforeBoss")
	task.wait(0.3)
	H.check(
		"D1 jump during battle",
		wasInBattle == true and p:GetAttribute("InBattle") == false and p.Character.HumanoidRootPart.Anchored == false
	)
	-- 報告前からエンディング → エンディング中に飛ぶ
	H.hook("phase", "kingReport")
	task.wait(0.3)
	H.hook("talk")
	H.check("D6 ending starts from kingReport", p:GetAttribute("InEnding") == true)
	H.hook("phase", "start")
	task.wait(0.3)
	H.check(
		"D1 jump during ending",
		p:GetAttribute("InEnding") == false and p.Character.HumanoidRootPart.Anchored == false
	)
	H.check("D1 ending screen closed after jump", H.client("endingClosed"))
end
