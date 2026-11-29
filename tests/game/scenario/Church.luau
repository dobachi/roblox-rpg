-- 戦闘不能と教会（K1）: 回復では生き返らない・教会で生き返る（代金）・全滅は教会の前で全員が生き返る・セーブ・メニュー
return function(H)
	local p = H.player
	H.client("driver", false)
	H.hook("addMember", "Priest")
	H.hook("addMember", "Warrior")
	local function member(id)
		return H.hook("member", id)
	end
	local function talk(choices)
		H.client("dialogAuto", true, choices)
		H.client("dialogLogStart")
		H.hook("talk", "Pastor")
		local log = H.client("dialogLog")
		H.client("dialogAuto", true)
		return log[#log] and log[#log].text or ""
	end

	-- K1-2 戦闘不能の人は回復しない（宿屋・自然回復・呪文）
	H.hook("setMemberHP", { id = "Warrior", hp = 0 })
	p:SetAttribute("Gold", 100)
	p.Character:PivotTo(CFrame.new(16, 4, 28))
	task.wait(0.3)
	H.hook("talk", "Innkeeper")
	H.check("K1-2 inn does not revive", member("Warrior").HP == 0)
	task.wait(3.5)
	H.check("K1-2 no regen when down", member("Warrior").HP == 0)
	H.hook("setItem", { id = "Herb", n = 1 })
	local r = H.client("menuRaw", { action = "use", cmd = "item:Herb", target = "Warrior" })
	H.check("K1-2 herb cannot revive", r.ok == false and member("Warrior").HP == 0, r.text)
	local st = H.client("menuOpen", "item")
	st = H.client("menuPress", "Herb")
	local warriorEntry = nil
	for _, e in ipairs(st.entries) do
		if e.id == "target:Warrior" then
			warriorEntry = e
		end
	end
	H.check("K1-2 fallen member is not a target", warriorEntry ~= nil and warriorEntry.active == false)
	H.client("menuClose")

	-- K1-5 戦闘不能はセーブされる
	H.hook("save")
	H.hook("reload")
	H.check("K1-5 down state survives reload", member("Warrior").HP == 0)

	-- K1-3 教会で生き返る（代金 = レベル × 10）。足りなければ断る
	p.Character:PivotTo(CFrame.new(40, 4, 26))
	task.wait(0.3)
	local cost = member("Warrior") and 2 * 10
	p:SetAttribute("Gold", cost - 1)
	local said = talk({ 1 })
	H.check("K1-3 not enough gold", member("Warrior").HP == 0 and said:find("足りない", 1, true) ~= nil, said)
	p:SetAttribute("Gold", cost + 5)
	said = talk({ 1 })
	H.check(
		"K1-3 revived at the church",
		member("Warrior").HP == member("Warrior").MaxHP and p:GetAttribute("Gold") == 5,
		said .. " gold=" .. tostring(p:GetAttribute("Gold"))
	)
	said = talk({})
	H.check("K1-3 nobody to revive", said:find("ご加護", 1, true) ~= nil, said)
	H.check("K1-4 church sets the respawn point", p:GetAttribute("Respawn") == "Village.Church")

	-- K1-4 全滅: 教会の前で全員が生き返り、お金が半分
	p.Character:PivotTo(CFrame.new(-75, 4, -55))
	task.wait(0.3)
	p:SetAttribute("Gold", 80)
	H.battleNear("Slime")
	H.hook("setEnemyHP", 500)
	p:SetAttribute("HP", 0)
	H.hook("setMemberHP", { id = "Priest", hp = 0 })
	H.hook("setMemberHP", { id = "Warrior", hp = 1 })
	H.hook("forceTarget", "Warrior")
	H.client("fire", { Warrior = "defend" })
	local t0 = os.clock()
	while not p:GetAttribute("Downed") and os.clock() - t0 < 10 do
		task.wait(0.2)
	end
	t0 = os.clock()
	while p:GetAttribute("Downed") and os.clock() - t0 < 25 do
		task.wait(0.2)
	end
	H.client("waitBattleClosed", 20)
	H.hook("forceTarget", nil)
	local pos = p.Character:GetPivot().Position
	H.check(
		"K1-4 everyone revived at the church",
		p:GetAttribute("HP") == p:GetAttribute("MaxHP")
			and member("Priest").HP == member("Priest").MaxHP
			and member("Warrior").HP == member("Warrior").MaxHP
			and (Vector3.new(pos.X, 0, pos.Z) - Vector3.new(40, 0, 26)).Magnitude < 4,
		tostring(pos)
	)
	H.check("K1-4 penalty: half the gold", p:GetAttribute("Gold") == 40, tostring(p:GetAttribute("Gold")))

	-- K1-6 デバッグ: 戦闘不能にする／生き返らせる
	H.hook("debugAction", { id = "kill", arg = "Priest" })
	local killed = member("Priest").HP == 0
	H.hook("debugAction", { id = "revive", arg = "Priest" })
	H.check("K1-6 debug kill and revive", killed and member("Priest").HP == member("Priest").MaxHP)
end
