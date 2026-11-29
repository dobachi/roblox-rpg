-- 状態（段階 S4）。検証用のデータ（毒・眠り・弱り・毒の牙・毒消し）を一時的に足して調べる
return function(H)
	local p = H.player
	H.reset()
	-- うろつく敵に捕まると話しかけられない（イベントが始まらない）。検証の戦闘は検証用の操作で直接始めるので、敵とは戦わない
	p:SetAttribute("DebugNoEncounter", true)
	H.hook("testStates", { on = true, enemy = "Slime" })
	local ok, err = pcall(function()
		-- 能力値は状態がかかるたびに計算しなおされるので、直接書きかえずにレベルを上げておく
		H.hook("addExp", 200)
		p:SetAttribute("HP", p:GetAttribute("MaxHP"))
		H.hook("battle", "Slime")
		task.wait(1.5)
		H.hook("setEnemyHP", 500)
		local function turn()
			local st = H.hook("state")
			return st and st.turn or -1
		end
		local function send(cmd)
			local before = turn()
			H.client("fire", cmd)
			local t = os.clock()
			while turn() == before and os.clock() - t < 2.5 do
				task.wait(0.1)
			end
			task.wait(0.3)
			return turn() ~= before
		end

		-- 敵の技で毒になる。次のターンからは、ターンの終わりに最大 HP の 1 割のダメージ
		send("defend")
		H.check("S4 enemy skill poisons", H.hook("hasState", "TestPoison") == true)
		H.hook("testStates", { on = false, enemy = "Slime" }) -- 敵の攻撃を止めて、毒のダメージだけを測る
		H.hook("testStates", { on = true })
		local enemyAtk = H.hook("setEnemyStat", { enemy = "Slime", key = "Atk", value = 0 }) -- 通常の攻撃は最低の 1 ダメージ
		local hp0 = p:GetAttribute("HP")
		send("defend")
		H.hook("setEnemyStat", { enemy = "Slime", key = "Atk", value = enemyAtk })
		local want = math.floor(p:GetAttribute("MaxHP") * 0.1) + 1
		H.check(
			"S4 poison damage at turn end",
			hp0 - p:GetAttribute("HP") == want,
			("%d (want %d)"):format(hp0 - p:GetAttribute("HP"), want)
		)
		H.check("S4 state name replicated", (p:GetAttribute("States") or ""):find("テスト毒") ~= nil)

		-- 道具で治す
		H.hook("setItem", { id = "TestAntidote", n = 1 })
		send("item:TestAntidote")
		H.check("S4 item cures", H.hook("hasState", "TestPoison") == false and H.hook("count", "TestAntidote") == 0)

		-- 眠り: 行動できない（敵の HP は減らない）が、ターンは進む。1 ターンで覚める
		H.hook("addState", "TestSleep")
		local ehp = H.hook("state").hp
		H.check("S4 asleep uses the turn", send("attack"))
		H.check("S4 asleep cannot attack", H.hook("state").hp == ehp)
		H.check("S4 sleep wears off", H.hook("hasState", "TestSleep") == false)

		-- 特徴: 弱りで攻撃が 5 下がる
		local atk = p:GetAttribute("Atk") + p:GetAttribute("EquipAtk")
		H.hook("addState", "TestWeak")
		H.check("S4 state traits", p:GetAttribute("Atk") + p:GetAttribute("EquipAtk") == atk - 5)

		-- 戦闘が終わると「戦闘の終わりに治る」ものだけ治る
		H.hook("addState", "TestNap")
		H.hook("endBattle")
		H.client("waitBattleClosed", 20)
		H.check(
			"S4 battle end removes only marked states",
			H.hook("hasState", "TestNap") == false and H.hook("hasState", "TestWeak") == true
		)

		-- 全回復（イベントの Heal）で状態も治る
		H.hook("registerEvent", { id = "TestHealAll", def = { Pages = { { Commands = { { Heal = true } } } } } })
		H.hook("talk", "TestHealAll")
		H.hook("unregisterEvent", "TestHealAll")
		H.check(
			"S4 full heal cures states",
			H.hook("hasState", "TestWeak") == false and p:GetAttribute("Atk") + p:GetAttribute("EquipAtk") == atk
		)
	end)
	H.hook("testStates", { on = false, enemy = "Slime" })
	if not ok then
		error(err)
	end
end
