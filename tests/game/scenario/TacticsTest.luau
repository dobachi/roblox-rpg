-- さくせん（P4）: メニューで選ぶ・セーブ・コマンドの順番に出ない・さくせんどおりに動く
return function(H)
	local p = H.player
	H.client("driver", false)
	H.hook("addMember", "Priest")
	H.hook("addMember", "Mage")
	local function partyOf(id)
		for _, m in ipairs(H.hook("party")) do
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

	-- T-1 メニューで選ぶ（僧侶はいのちだいじに・魔法使いはガンガン）
	local st = H.client("menuOpen", "main")
	local hasTactics = false
	for _, e in ipairs(st.entries) do
		hasTactics = hasTactics or e.id == "tactics"
	end
	H.check("T-1 tactics in the menu", hasTactics)
	H.client("menuOpen", "tactics")
	H.client("menuPress", "char:Priest")
	H.client("menuPress", "heal")
	H.client("menuOpen", "tactics@Mage")
	st = H.client("menuPress", "attack")
	H.client("menuClose")
	H.check("T-1 tactics chosen", partyOf("Priest").Tactic == "heal" and partyOf("Mage").Tactic == "attack", st.status)
	H.hook("save")
	H.hook("reload")
	H.check("T-1 tactics saved", partyOf("Priest").Tactic == "heal" and partyOf("Mage").Tactic == "attack")

	-- T-2 さくせんの仲間はコマンドを選ぶ順番に出ない（主人公だけ選ぶ）
	H.battleNear("Slime")
	H.hook("setEnemyHP", 500)
	H.hook("forceTarget", "Mage")
	local t = H.client("turnState")
	H.check("T-2 leader chooses", t.actor == "Hero")
	p:SetAttribute("HP", math.floor(p:GetAttribute("MaxHP") * 0.3))
	local hp0 = p:GetAttribute("HP")
	local ehp0 = H.hook("state").hp
	local mageMP = H.hook("member", "Mage").MP
	H.client("battleChoose", "defend")
	H.check("T-2 nobody else to choose", H.client("waitBattleReady", 0) == false)
	waitTurn()

	-- T-3 いのちだいじに: 減った主人公を回復。ガンガン: 呪文で攻撃
	H.check(
		"T-3 priest heals the leader on its own",
		p:GetAttribute("HP") > hp0,
		("%d→%d"):format(hp0, p:GetAttribute("HP"))
	)
	H.check(
		"T-3 mage attacks with a spell",
		H.hook("member", "Mage").MP < mageMP and H.hook("state").hp < ehp0,
		("mp %d→%d"):format(mageMP, H.hook("member", "Mage").MP)
	)
	H.hook("forceTarget", nil)
	H.endBattle()
end
