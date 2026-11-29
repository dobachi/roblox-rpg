-- 仲間の状態（P2b）: 敵の技で仲間も毒・ターンの終わりの毒・眠りで動けない・道具で治す（戦闘とフィールド）・
-- 状態の特徴・宿屋と外したときに治る・画面に名前
return function(H)
	local p = H.player
	local HttpService = game:GetService("HttpService")
	H.client("driver", false)
	H.hook("addMember", "Priest")
	H.hook("addMember", "Warrior")
	H.hook("testStates", { on = true, enemy = "Slime" })
	local function member(id)
		return H.hook("member", id)
	end
	local function partyEntry(id)
		for _, m in ipairs(HttpService:JSONDecode(p:GetAttribute("Party"))) do
			if m.Id == id then
				return m
			end
		end
		return nil
	end
	local function waitTurn()
		local t0 = os.clock()
		while H.client("waitIdle", 0) and os.clock() - t0 < 3 do
			task.wait(0.05)
		end
		H.client("waitIdle", 20)
		return H.client("waitBattleReady", 10)
	end
	local ok, err = pcall(function()
		H.battleNear("Slime")
		H.hook("setEnemyHP", 500)
		-- D-1 敵の技（毒の牙）で仲間が毒になる
		H.hook("forceTarget", "Warrior")
		H.client("fire", { Hero = "defend", Priest = "defend", Warrior = "defend" })
		waitTurn()
		H.check("D-1 enemy skill poisons a member", H.hook("hasState", { id = "TestPoison", who = "Warrior" }) == true)
		H.check("D-6 battle HUD shows the state", (partyEntry("Warrior").States or {}).TestPoison == "テスト毒")

		-- D-2 ターンの終わりに毒のダメージ（敵の攻撃は主人公に向ける）
		H.hook("testStates", { on = false, enemy = "Slime" })
		H.hook("testStates", { on = true })
		H.hook("forceTarget", "Hero")
		local hp0 = member("Warrior").HP
		H.client("fire", { Hero = "defend", Priest = "defend", Warrior = "defend" })
		waitTurn()
		local want = math.max(1, math.floor(member("Warrior").MaxHP * 0.1))
		H.check(
			"D-2 poison damages a member at turn end",
			hp0 - member("Warrior").HP == want,
			("%d (want %d)"):format(hp0 - member("Warrior").HP, want)
		)

		-- D-3 戦闘で、道具で仲間の毒を治す（相手を選ぶ）
		H.hook("setItem", { id = "TestAntidote", n = 1 })
		H.client("fire", { Hero = "item:TestAntidote>Warrior", Priest = "defend", Warrior = "defend" })
		waitTurn()
		H.check(
			"D-3 cure a member in battle",
			H.hook("hasState", { id = "TestPoison", who = "Warrior" }) == false and H.hook("count", "TestAntidote") == 0
		)

		-- D-2 眠りの仲間は行動しない（1 ターンで覚める）
		H.hook("addState", { id = "TestSleep", who = "Warrior" })
		local ehp = H.hook("state").hp
		H.client("fire", { Hero = "defend", Priest = "defend", Warrior = "attack" })
		waitTurn()
		H.check("D-2 sleeping member cannot attack", H.hook("state").hp == ehp)
		H.check("D-2 sleep wears off", H.hook("hasState", { id = "TestSleep", who = "Warrior" }) == false)

		-- D-5 戦闘が終わると治るもの（仮眠）は、仲間も治る
		H.hook("addState", { id = "TestNap", who = "Priest" })
		H.hook("forceTarget", nil)
		H.endBattle()
		H.check("D-5 battle end clears a member's nap", H.hook("hasState", { id = "TestNap", who = "Priest" }) == false)

		-- D-4 状態の特徴が仲間の能力に入る（弱りで攻撃 -5）
		local atk = partyEntry("Warrior").Atk
		H.hook("addState", { id = "TestWeak", who = "Warrior" })
		H.check(
			"D-4 state traits for a member",
			partyEntry("Warrior").Atk == atk - 5,
			tostring(partyEntry("Warrior").Atk)
		)

		-- D-3 フィールドで、道具で仲間の毒を治す
		H.hook("addState", { id = "TestPoison", who = "Priest" })
		H.hook("setItem", { id = "TestAntidote", n = 1 })
		-- （検証用の道具はサーバーのデータにだけ足すので、メニューの画面を通さずに頼む）
		local r = H.client("menuRaw", { action = "use", cmd = "item:TestAntidote", target = "Priest" })
		H.check(
			"D-3 cure a member in the field",
			H.hook("hasState", { id = "TestPoison", who = "Priest" }) == false,
			r and r.text
		)
		local st
		-- D-6 メニューの「強さ」に状態の名前
		st = H.client("menuOpen", "status")
		H.check("D-6 status page shows the state", st.text:find("テスト弱り", 1, true) ~= nil)
		H.client("menuClose")

		-- D-5 外したら治る。宿屋で全員治る
		H.hook("removeMember", "Warrior")
		H.check("D-5 leaving clears states", H.hook("hasState", { id = "TestWeak", who = "Warrior" }) == false)
		H.hook("addMember", "Warrior")
		H.hook("addState", { id = "TestPoison", who = "Warrior" })
		p:SetAttribute("Gold", 100)
		p.Character:PivotTo(CFrame.new(16, 4, 28))
		task.wait(0.3)
		H.hook("talk", "Innkeeper")
		H.check("D-5 inn cures members", H.hook("hasState", { id = "TestPoison", who = "Warrior" }) == false)
	end)
	if not ok then
		H.check("(error)", false, tostring(err))
	end
	H.hook("forceTarget", nil)
	H.hook("testStates", { on = false, enemy = "Slime" })
end
