-- 途中から遊べるデバッグ機能（タスク8）。すべてのフェーズに飛び、強さの操作も確かめる
return function(H)
	local p = H.player
	local Data = game:GetService("ReplicatedStorage").RPG.Data
	local Quests, Actor = require(Data.Quests), require(Data.Actors).Hero
	local Weapons, Armors = require(Data.Weapons), require(Data.Armors)
	local function bonus(def, param)
		for _, tr in ipairs(def and def.Traits or {}) do
			if tr.Param == param then
				return tr.Value
			end
		end
		return 0
	end
	local DebugData = require(Data.Debug)
	H.check("D2 debug enabled in Studio", game:GetService("ReplicatedStorage").RPG:GetAttribute("DebugEnabled") == true)
	local qIndex = {}
	for i, q in ipairs(Quests) do
		qIndex[q.Id] = i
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
		local herbs = H.hook("count", "Herb")
		if herbs ~= ((ph.Items or {}).Herb or 0) then
			table.insert(bad, ("Herb=%d"):format(herbs))
		end
		eq("Weapon", ph.Weapon or "")
		eq("Armor", ph.Armor or "")
		eq("EquipAtk", bonus(Weapons[ph.Weapon], "Atk"))
		eq("EquipDef", bonus(Armors[ph.Armor], "Def"))
		eq("QuestIndex", ph.Quest and qIndex[ph.Quest] or #Quests + 1)
		eq("QuestState", ph.Quest and (ph.QuestState or "none") or "none")
		eq("QuestCount", ph.QuestCount or 0)
		eq("Cleared", ph.Cleared == true)
		eq("HP", Actor.Base.MaxHP + Actor.Growth.MaxHP * (ph.Level - 1))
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
	-- D8: 最強モードはフェーズを切り替えても続き、もう一度押すと元に戻る
	H.check("D8-1 boost mode on", p:GetAttribute("DebugBoost") == true)
	H.check("D8-3 boost is 999", DebugData.Boost.Atk == 999 and DebugData.Boost.Def == 999)
	H.check("D8-2 button shows stop label", H.client("debugButtonText", "boost") == "  最強をやめる")
	H.hook("phase", "kingHunt")
	task.wait(0.3)
	H.check(
		"D8-1 boost kept after phase jump",
		p:GetAttribute("Atk") == DebugData.Boost.Atk and p:GetAttribute("MaxHP") == DebugData.Boost.MaxHP,
		("Atk=%s MaxHP=%s"):format(tostring(p:GetAttribute("Atk")), tostring(p:GetAttribute("MaxHP")))
	)
	H.hook("debugAction", "boost")
	local lvStats = Actor.Base.MaxHP + Actor.Growth.MaxHP * (p:GetAttribute("Level") - 1)
	H.check(
		"D8-2 boost off restores level stats",
		p:GetAttribute("DebugBoost") == false
			and p:GetAttribute("MaxHP") == lvStats
			and p:GetAttribute("HP") <= p:GetAttribute("MaxHP")
			and p:GetAttribute("Atk") == Actor.Base.Atk + Actor.Growth.Atk * (p:GetAttribute("Level") - 1)
	)
	H.check("D8-2 button label back", H.client("debugButtonText", "boost") == "  最強にする")
	H.hook("phase", "start")
	task.wait(0.3)
	H.check("D8-1 boost stays off after jump", p:GetAttribute("Atk") == Actor.Base.Atk)
	local lv = p:GetAttribute("Level")
	H.hook("debugAction", "levelUp")
	H.check("D7 levelUp", p:GetAttribute("Level") == lv + 1)
	local g = p:GetAttribute("Gold")
	H.hook("debugAction", "rich")
	H.check(
		"D7 rich",
		p:GetAttribute("Gold") == g + DebugData.Rich.Gold and H.hook("count", "Herb") == DebugData.Rich.Items.Herb
	)
	-- 仲間を加える／外す（押すたびに切り替え）
	H.hook("debugAction", "party")
	local n = #H.hook("party")
	H.hook("debugAction", "party")
	H.check("D7 party toggles", n == #DebugData.Party and #H.hook("party") == 0, tostring(n))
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
	H.hook("talk", "Elder")
	H.check("D6 ending starts from kingReport", p:GetAttribute("InEnding") == true)
	H.hook("phase", "start")
	task.wait(0.3)
	H.check(
		"D1 jump during ending",
		p:GetAttribute("InEnding") == false and p.Character.HumanoidRootPart.Anchored == false
	)
	H.check("D1 ending screen closed after jump", H.client("endingClosed"))
end
