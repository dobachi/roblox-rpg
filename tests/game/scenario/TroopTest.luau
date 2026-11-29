-- 敵の群れ（P5）: 群れで始まる・名前に A/B・敵の窓・戦闘の場所・相手を選ぶ・それぞれ行動・全部倒すと合計の経験値とクエストの数
return function(H)
	local p = H.player
	H.client("driver", false)
	local function waitTurn()
		local t0 = os.clock()
		while H.client("waitIdle", 0) and os.clock() - t0 < 3 do
			task.wait(0.05)
		end
		H.client("waitIdle", 20)
		return H.client("waitBattleReady", 10)
	end
	-- E-1 スライム 2 体の群れ
	local slime = workspace.Enemies:FindFirstChild("Slime")
	p.Character:PivotTo(CFrame.new(slime:GetPivot().Position + Vector3.new(8, 2.4, 6)))
	task.wait(0.3)
	H.hook("battleTroop", { enemy = slime.Name, troop = { "Slime" } })
	H.client("waitBattleReady", 10)
	local st = H.hook("state")
	H.check(
		"E-1 troop of two with A/B",
		#st.enemies == 2 and st.enemies[1].name == "スライムA" and st.enemies[2].name == "スライムB",
		#st.enemies == 2 and (st.enemies[1].name .. "/" .. st.enemies[2].name) or tostring(#st.enemies)
	)
	local rows = H.client("enemyRows")
	H.check("E-1 enemy window lists both", #rows == 2, tostring(#rows))
	local v = H.client("battleView")
	H.check("E-1 both stand in the stage", v.foes == 2 and v.onScreen and not v.hidden, tostring(v.foes))

	-- E-2 攻撃で相手を選ぶ一覧が出る。B を選ぶと B だけ減る
	local sub = H.client("battlePress", "attack")
	H.check("E-2 attack asks which enemy", sub.visible and #sub.entries == 2, tostring(#sub.entries))
	H.hook("setEnemyHP", { hp = 500, key = "E1" })
	H.hook("setEnemyHP", { hp = 500, key = "E2" })
	H.client("fire", "attack>E2")
	waitTurn()
	st = H.hook("state")
	H.check("E-2 only the chosen enemy is hit", st.enemies[1].hp == 500 and st.enemies[2].hp < 500)

	-- E-3 敵はそれぞれ行動する（2 体とも攻撃の文章）
	H.client("dialogLogStart")
	p:SetAttribute("HP", p:GetAttribute("MaxHP"))
	H.client("fire", "defend")
	waitTurn()
	H.check("E-3 each enemy acts", H.hook("state").turn == 2)

	-- E-2 倒した敵は窓で薄くなり、狙えない（倒れた敵を選んでも生きている敵へ）
	H.hook("setEnemyHP", { hp = 1, key = "E1" })
	H.client("fire", "attack>E1")
	waitTurn()
	rows = H.client("enemyRows")
	H.check("E-2 defeated enemy fades", rows[1].faded == true and rows[2].faded == false)
	sub = H.client("battlePress", "attack")
	H.check("E-2 defeated enemy is not a choice", not sub.visible or #sub.entries <= 1)
	H.client("subMenu", nil)
	local e2 = H.hook("state").enemies[2].hp
	H.client("fire", "attack>E1")
	waitTurn()
	H.check("E-2 attacking a defeated enemy hits the other", H.hook("state").enemies[2].hp < e2)

	-- E-4 全部倒すと勝ち。経験値は合計（スライム 5 × 2）
	local exp0 = p:GetAttribute("Exp")
	local lv0 = p:GetAttribute("Level")
	H.hook("setEnemyHP", { hp = 1, key = "E2" })
	H.client("fire", "attack")
	H.client("waitBattleClosed", 30)
	local gained = (p:GetAttribute("Level") > lv0) or (p:GetAttribute("Exp") - exp0 == 10)
	H.check("E-4 win and sum of exp", not p:GetAttribute("InBattle") and gained, tostring(p:GetAttribute("Exp") - exp0))

	-- E-4 クエスト（ゴブリン退治）は 1 体ずつ数える: ゴブリン 2 体の群れで 2 つ進む
	task.wait(3.5)
	p:SetAttribute("QuestIndex", 1)
	p:SetAttribute("QuestState", "active")
	p:SetAttribute("QuestCount", 0)
	p:SetAttribute("DebugBoost", true)
	H.hook("debugAction", "heal")
	local goblin = workspace.Enemies:FindFirstChild("Goblin")
	p.Character:PivotTo(CFrame.new(goblin:GetPivot().Position + Vector3.new(8, 2.4, 6)))
	task.wait(0.3)
	H.hook("battleTroop", { enemy = goblin.Name, troop = { "Goblin" } })
	H.client("waitBattleReady", 10)
	H.hook("setEnemyHP", { hp = 1, key = "E1" })
	H.hook("setEnemyHP", { hp = 1, key = "E2" })
	H.client("fire", "attack>E1")
	waitTurn()
	H.client("fire", "attack>E2")
	H.client("waitBattleClosed", 30)
	H.check("E-4 quest counts each enemy", p:GetAttribute("QuestCount") == 2, tostring(p:GetAttribute("QuestCount")))
	p:SetAttribute("DebugBoost", false)
end
