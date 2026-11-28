-- クエストとボス戦（タスク1）。受注 → ゴブリン3体 → 報告 → ボスの受注 → ボス戦（ためる・逃げられない）→ 報告
return function(H)
	local p = H.player
	H.client("driver", true)
	H.reset()
	H.hook("battle", "GoblinKing")
	H.check("G1-3 boss locked before quest", not p:GetAttribute("InBattle"))
	H.check("G1-1 initial none", p:GetAttribute("QuestState") == "none" and p:GetAttribute("QuestIndex") == 1)
	H.hook("talk", "Elder")
	H.check("G1-1 accepted", p:GetAttribute("QuestState") == "active")
	-- 雑魚戦は早く終わらせる（レベルが上がると能力値は計算しなおされるので、最強モードを使う）
	H.hook("debugAction", "boost")
	p:SetAttribute("TestCmd", "attack")
	H.hook("battle", "Slime")
	H.waitBattleEnd(10)
	H.check("G1-2 slime not counted", p:GetAttribute("QuestCount") == 0)
	for i = 1, 3 do
		H.hook("battle", "Goblin")
		H.check("G1-2 goblin battle " .. i .. " ended", H.waitBattleEnd(10))
		task.wait(0.3)
	end
	H.check("G1-2 count=3 & ready", p:GetAttribute("QuestCount") == 3 and p:GetAttribute("QuestState") == "ready")
	local g0 = p:GetAttribute("Gold")
	H.hook("talk", "Elder")
	H.check("G1-2 reward gold +50", p:GetAttribute("Gold") == g0 + 50)
	H.check("G1-3 next quest", p:GetAttribute("QuestIndex") == 2 and p:GetAttribute("QuestState") == "none")
	H.hook("battle", "GoblinKing")
	H.check("G1-3 boss still locked", not p:GetAttribute("InBattle"))
	H.hook("talk", "Elder")
	H.check("G1-3 boss quest accepted", p:GetAttribute("QuestState") == "active")
	-- ボス戦（最強モードを切ってから、ダメージを測りやすい値にする）
	H.hook("debugAction", "boost")
	p:SetAttribute("TestCmd", "")
	p:SetAttribute("Atk", 1)
	p:SetAttribute("Def", 0)
	p:SetAttribute("EquipDef", 0)
	p:SetAttribute("MaxHP", 9999)
	p:SetAttribute("HP", 9999)
	H.hook("battle", "GoblinKing")
	H.check("G1-4 boss battle started", p:GetAttribute("InBattle") == true)
	p:SetAttribute("TestCmd", "run")
	task.wait(2)
	p:SetAttribute("TestCmd", "")
	H.check("G1-4 cannot run", p:GetAttribute("InBattle") and H.hook("state").turn == 0)
	local function oneTurn(cmd)
		local before = H.hook("state").turn
		local hp0 = p:GetAttribute("HP")
		p:SetAttribute("TestCmd", cmd)
		local t = os.clock()
		while H.hook("state").turn == before and os.clock() - t < 3 do
			task.wait(0.05)
		end
		p:SetAttribute("TestCmd", "")
		task.wait(0.7)
		return hp0 - p:GetAttribute("HP"), H.hook("state").charged
	end
	local d, c = {}, {}
	for i = 1, 6 do
		d[i], c[i] = oneTurn(i == 4 and "defend" or "attack")
	end
	local info = ""
	for i = 1, 6 do
		info ..= ("t%d:%d%s "):format(i, d[i], c[i] and "(C)" or "")
	end
	H.check("G1-4 charge on turn 3", d[3] == 0 and c[3] == true, info)
	H.check("G1-4 defended heavy on turn 4", d[4] >= 13 and d[4] <= 20 and not c[4])
	H.check("G1-4 charge again on turn 6", d[6] == 0 and c[6] == true)
	H.check("G1-4 normal hit range", d[1] >= 12 and d[1] <= 18 and d[2] >= 12 and d[2] <= 18)
	local d7 = oneTurn("attack")
	H.check("G1-4 undefended heavy", d7 >= 27 and d7 <= 39, tostring(d7))
	H.hook("setEnemyHP", 1)
	p:SetAttribute("TestCmd", "attack")
	H.waitBattleEnd(10)
	p:SetAttribute("TestCmd", "")
	H.check(
		"G1-5 boss defeated",
		workspace.Enemies.GoblinKing:GetAttribute("Defeated") == true and p:GetAttribute("QuestState") == "ready"
	)
	H.client("waitBattleClosed", 30)
	g0 = p:GetAttribute("Gold")
	H.hook("talk", "Elder")
	H.check("G1-5 reward +300", p:GetAttribute("Gold") == g0 + 300)
	H.check("G1-5 all done", p:GetAttribute("QuestIndex") == 3)
	H.client("driver", false)
end
