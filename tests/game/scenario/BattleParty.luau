-- 仲間 段階2（P2）: 味方 N 人と敵 1 体の戦闘。一人ずつコマンド・行動の順・敵が仲間も狙う・倒れても続く・全滅・経験値・戦闘の後
return function(H)
	local p = H.player
	H.client("driver", false)
	H.hook("addMember", "Priest")
	H.hook("addMember", "Warrior")
	local function member(id)
		return H.hook("member", id)
	end
	-- コマンドを送った後: 戦闘の画面がメッセージを出し始め、出し終わって、次のコマンドを押せるまで待つ
	local function waitTurn()
		local t0 = os.clock()
		while H.client("waitIdle", 0) and os.clock() - t0 < 3 do
			task.wait(0.05)
		end
		H.client("waitIdle", 20)
		return H.client("waitBattleReady", 10)
	end

	-- C2-1 戦闘の場所に味方 3 人が並ぶ
	H.battleNear("Slime")
	H.hook("setEnemyHP", 500)
	local v = H.client("battleView")
	H.check("C2-1 allies stand in the stage", v.allies == 3 and v.copies, tostring(v.allies))

	-- C2-2 一人ずつコマンドを選ぶ（主人公 → 僧侶 → 戦士）。全員選ぶと送る
	local t = H.client("turnState")
	H.check("C2-2 leader chooses first", t.actor == "Hero" and t.label:find("のコマンド", 1, true) ~= nil, t.label)
	t = H.client("battleChoose", "attack")
	H.check("C2-2 then the next member", t.actor == "Priest", t.actor)
	t = H.client("battleChoose", "attack")
	t = H.client("battleChoose", "attack")
	waitTurn()
	local st = H.hook("state")
	H.check("C2-3 all three attacked", st.turn == 1 and st.hp < 500 - 3, tostring(st.hp))

	-- C2-2 回復の呪文は相手を選ぶ（僧侶のヒールを主人公に）
	p:SetAttribute("HP", 3)
	H.hook("forceTarget", "Warrior")
	H.client("fire", { Hero = "defend", Priest = "skill:Heal>Hero", Warrior = "defend" })
	waitTurn()
	H.check("C2-2 priest heals the leader", p:GetAttribute("HP") > 3, tostring(p:GetAttribute("HP")))

	-- C2-4 敵は仲間も狙う。仲間が倒れても続く。倒れた人は選ばない
	H.hook("setMemberHP", { id = "Warrior", hp = 1 })
	H.client("fire", { Hero = "defend", Priest = "defend", Warrior = "defend" })
	waitTurn()
	H.check(
		"C2-4 a member falls and the battle goes on",
		member("Warrior").HP == 0 and p:GetAttribute("InBattle") == true
	)
	H.client("battleChoose", "defend")
	t = H.client("battleChoose", "defend")
	H.check("C2-4 fallen member is skipped", t.actor ~= "Warrior" and H.client("waitBattleReady", 0) == false)
	waitTurn()

	-- C2-8 知らない人・主人公以外の「逃げる」は断る（ターンは進まない）
	local turn = H.hook("state").turn
	H.client("fire", { Ghost = "attack" })
	H.client("fire", { Priest = "run" })
	task.wait(1)
	H.check("C2-8 bad commands are ignored", H.hook("state").turn == turn)

	-- C2-5 勝つと、生きている人それぞれに経験値
	H.hook("forceTarget", nil)
	local priestExp = H.hook("party")[1].Exp
	local priestLv = H.hook("party")[1].Level
	H.hook("setEnemyHP", 1)
	H.client("fire", { Hero = "attack", Priest = "defend" })
	H.client("waitBattleClosed", 30)
	local pr = H.hook("party")[1]
	H.check(
		"C2-5 members gain exp",
		pr.Exp > priestExp or pr.Level > priestLv,
		("exp %d→%d lv %d→%d"):format(priestExp, pr.Exp, priestLv, pr.Level)
	)
	-- （K1: 倒れた人は戦闘の後も戦闘不能のまま。生き返るのは教会）
	task.wait(3.5) -- 自然回復の間隔より待っても HP 0 のまま
	H.check("K1-1 fallen member stays down after battle", member("Warrior").HP == 0, tostring(member("Warrior").HP))

	-- C2-4 全員倒れたら全滅（主人公が倒れても仲間がいれば続く）
	task.wait(3.5)
	H.battleNear("Slime")
	H.hook("setEnemyHP", 500)
	p:SetAttribute("HP", 1)
	H.hook("forceTarget", "Hero")
	H.client("fire", { Hero = "defend", Priest = "defend", Warrior = "defend" })
	waitTurn()
	H.check("C2-4 leader falls, members fight on", p:GetAttribute("HP") == 0 and p:GetAttribute("InBattle") == true)
	t = H.client("turnState")
	H.check("C2-4 fallen leader is skipped", t.actor == "Priest", ("%s hp=%s"):format(t.actor, tostring(t.leaderHP)))
	H.hook("setMemberHP", { id = "Priest", hp = 0 })
	H.hook("setMemberHP", { id = "Warrior", hp = 1 })
	H.hook("forceTarget", "Warrior")
	H.client("fire", { Warrior = "defend" })
	local t0 = os.clock()
	while not p:GetAttribute("Downed") and os.clock() - t0 < 10 do
		task.wait(0.2)
	end
	H.check("C2-4 all fall: wipe", p:GetAttribute("Downed") == true)
	t0 = os.clock()
	while p:GetAttribute("Downed") and os.clock() - t0 < 20 do
		task.wait(0.2)
	end
	H.client("waitBattleClosed", 20)
	local w = member("Warrior")
	H.check("C2-6 after a wipe everyone is healed", p:GetAttribute("HP") == p:GetAttribute("MaxHP") and w.HP == w.MaxHP)
	H.hook("forceTarget", nil)
end
