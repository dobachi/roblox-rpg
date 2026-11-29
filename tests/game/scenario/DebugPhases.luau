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
	H.hook("debugAction", "rich") -- 「道具」の「お金と道具をまとめてもらう」
	H.check(
		"D7 rich",
		p:GetAttribute("Gold") == g + DebugData.Rich.Gold and H.hook("count", "Herb") == DebugData.Rich.Items.Herb
	)
	-- D2 デバッグメニュー（階層化）
	local function ids()
		local out = {}
		for _, m in ipairs(H.hook("party")) do
			table.insert(out, m.Id)
		end
		return table.concat(out, ",")
	end
	local function button(st, name)
		for _, b in ipairs(st.buttons) do
			if b.name == name then
				return b.text
			end
		end
		return nil
	end
	-- D2-1 キャラクターの分類: 主人公と、仲間になれる人が並ぶ
	local st = H.client("debugOpen", "chars")
	H.check(
		"D2-1 characters list",
		st.category == "chars" and button(st, "char:Hero") ~= nil and button(st, "char:Mage") ~= nil,
		st.category
	)
	-- D2-2 選んだ人の操作。仲間は一人ずつ加える・外す
	st = H.client("debugOpen", "chars", "Mage")
	H.check("D2-2 member page", button(st, "member:Mage") == "  仲間に加える" and button(st, "back") ~= nil)
	H.hook("debugAction", { id = "member", arg = "Mage" })
	st = H.client("debugOpen", "chars", "Mage")
	H.check(
		"D2-2 add one member",
		ids() == "Mage"
			and button(st, "member:Mage") == "  仲間から外す"
			and button(st, "memberBoost:Mage") ~= nil,
		ids()
	)
	H.hook("debugAction", { id = "memberLevelUp", arg = "Mage" })
	H.check("D2-2 member level up", H.hook("party")[1].Level == 3)
	-- D2-2 仲間ごとの最強モード（ほかの人は変わらない）
	H.hook("debugAction", { id = "member", arg = "Warrior" })
	H.hook("debugAction", { id = "memberBoost", arg = "Mage" })
	local HttpService = game:GetService("HttpService")
	local list = HttpService:JSONDecode(p:GetAttribute("Party"))
	H.check(
		"D2-2 member boost",
		list[1].Boost == true and list[1].Atk == DebugData.Boost.Atk and list[2].Boost == false and list[2].Atk < 100,
		("%s/%s"):format(tostring(list[1].Atk), tostring(list[2].Atk))
	)
	H.hook("debugAction", { id = "memberBoost", arg = "Mage" })
	list = HttpService:JSONDecode(p:GetAttribute("Party"))
	H.check("D2-2 member boost off", list[1].Boost == false and list[1].Atk < 100)
	H.hook("debugAction", { id = "member", arg = "Mage" })
	H.check("D2-2 remove one member", ids() == "Warrior", ids())
	H.hook("debugAction", "partyClear")
	H.check("D2-2 clear the party", ids() == "")
	-- D2-3 道具を一つずつもらう
	H.hook("setItem", { id = "Herb", n = 1 }) -- 上限（9）まで持っていると増えないので減らしておく
	local herbs = H.hook("count", "Herb")
	H.hook("debugAction", { id = "give", arg = "Herb" })
	H.hook("debugAction", { id = "give", arg = "IronSword" })
	st = H.client("debugOpen", "items")
	H.check(
		"D2-3 give items",
		H.hook("count", "Herb") == herbs + 1
			and H.hook("count", "IronSword") >= 1
			and button(st, "give:WoodShield") ~= nil
	)
	H.check("D2-3 unknown item is refused", H.hook("debugAction", { id = "give", arg = "Bogus" }) == false)
	-- D2-4 敵: 戦わないの切り替え・倒された敵の復活
	H.hook("debugAction", "noEncounter")
	local slime = workspace.Enemies:FindFirstChild("Slime")
	p.Character:PivotTo(CFrame.new(slime:GetPivot().Position + Vector3.new(2, 2.4, 0)))
	task.wait(1.5)
	H.check("D2-4 no encounter", not p:GetAttribute("InBattle") and slime:GetAttribute("Chasing") ~= true)
	H.hook("debugAction", "noEncounter")
	H.check("D2-4 no encounter off", p:GetAttribute("DebugNoEncounter") == false)
	p.Character:PivotTo(CFrame.new(0, 4, 0))
	slime:SetAttribute("Defeated", true)
	H.hook("debugAction", "reviveEnemies")
	H.check("D2-4 revive enemies", slime:GetAttribute("Defeated") == false)
	-- D2-5 移動（地域と名前を付けた場所）
	st = H.client("debugOpen", "warp")
	H.check("D2-5 warp list", button(st, "warp:Village.Inn") ~= nil)
	H.hook("debugAction", { id = "warp", arg = "Village.Inn" })
	task.wait(1.5)
	local pos = p.Character:GetPivot().Position
	H.check(
		"D2-5 warp to a point",
		(Vector3.new(pos.X, 0, pos.Z) - Vector3.new(16, 0, 28)).Magnitude < 3,
		tostring(pos)
	)
	H.client("debugOpen", nil)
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
