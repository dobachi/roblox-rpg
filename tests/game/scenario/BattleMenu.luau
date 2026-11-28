-- 戦闘の呪文・道具のメニュー（段階 S2）。覚えている呪文だけ出る・MP と持ち物を確かめる・偽のコマンドは無視・強さは今と同じ
return function(H)
	local p = H.player
	H.reset()
	H.hook("setItem", { id = "Herb", n = 2 })
	p:SetAttribute("MaxHP", 999)
	p:SetAttribute("HP", 500)
	H.hook("battle", "Slime")
	H.client("waitBattleReady", 10) -- 切り替わりの演出と最初のメッセージが終わるまで
	H.hook("setEnemyHP", 500) -- 倒してしまわないように
	local function turn()
		local st = H.hook("state")
		return st and st.turn or -1
	end
	-- コマンドを送り、ターンが進んだか（進むまで最大 2.5 秒待つ）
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

	-- S2 一覧: Lv1 で覚えているのはファイアだけ。道具は薬草 ×2
	local st = H.client("subMenu", "skill")
	H.check(
		"S2 skill menu lists learned skills",
		st.visible and not st.commandsVisible and #st.entries == 1 and st.entries[1].id == "Fire",
		st.entries[1] and st.entries[1].text
	)
	st = H.client("subMenu", "item")
	H.check("S2 item menu shows count", #st.entries == 1 and st.entries[1].text:find("×2") ~= nil)
	st = H.client("subMenu", nil)
	H.check("S2 back returns to commands", not st.visible and st.commandsVisible)

	-- ファイア: MP 3 を使い、ダメージは今と同じ（Lv1 で 9 の ±15%）
	local mp0 = p:GetAttribute("MP")
	local hp0 = H.hook("state").hp
	H.check("S2 fire uses a turn", send("skill:Fire"))
	local dmg = hp0 - H.hook("state").hp
	H.check("S2 fire cost and damage", p:GetAttribute("MP") == mp0 - 3 and dmg >= 8 and dmg <= 10, tostring(dmg))

	-- 覚えていない呪文・知らない Id・道具でないもの・おかしな形は、ターンを使わず無視
	mp0 = p:GetAttribute("MP")
	for _, cmd in ipairs({ "skill:Heal", "skill:Bogus", "item:IronSword", "item:Bogus", "skill:", "x:Fire" }) do
		H.check("S2 rejected " .. cmd, not send(cmd) and p:GetAttribute("MP") == mp0)
	end

	-- MP が足りなければターンを使わない
	p:SetAttribute("MP", 1)
	H.check("S2 not enough MP keeps the turn", not send("skill:Fire") and p:GetAttribute("MP") == 1)

	-- 薬草: 1個減って 20 回復（最大を超えない）
	p:SetAttribute("HP", 100)
	H.check("S2 herb uses a turn", send("item:Herb"))
	H.check("S2 herb count", H.hook("count", "Herb") == 1)
	H.hook("setItem", { id = "Herb", n = 0 })
	H.check("S2 no herb keeps the turn", not send("item:Herb"))
	H.hook("endBattle")
	H.client("waitBattleClosed", 20)

	-- Lv3 でヒールを覚え、レベルアップのメッセージに出る。戦闘で使うと 30 回復
	H.reset()
	local lines = H.hook("addExp", 200)
	local learned = false
	for _, l in ipairs(lines or {}) do
		if tostring(l):find("ヒールを覚えた") then
			learned = true
		end
	end
	H.check("S1 learn heal at level 3", p:GetAttribute("Level") >= 3 and learned, tostring(p:GetAttribute("Level")))
	p:SetAttribute("MaxHP", 999)
	p:SetAttribute("HP", 100)
	H.hook("battle", "Slime")
	H.client("waitBattleReady", 10) -- 切り替わりの演出と最初のメッセージが終わるまで
	H.hook("setEnemyHP", 500)
	st = H.client("subMenu", "skill")
	H.check("S2 heal appears after learning", #st.entries == 2)
	H.client("subMenu", nil)
	local before = p:GetAttribute("HP")
	H.check("S2 heal in battle", send("skill:Heal"))
	-- （同じターンに敵の攻撃も受けるので、回復 30 − 敵の攻撃の分）
	H.check("S2 heal amount", p:GetAttribute("HP") > before, ("%d → %d"):format(before, p:GetAttribute("HP")))
	H.hook("endBattle")
	H.client("waitBattleClosed", 20)
end
