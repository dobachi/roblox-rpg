-- フィールドのメニュー（段階 S3）。道具・呪文を使う・装備を替える・強さ・使えない場面・偽の頼み
return function(H)
	local p = H.player
	H.reset()
	p.Character:PivotTo(CFrame.new(0, 4, 0))
	task.wait(0.3)
	H.hook("setItem", { id = "Herb", n = 2 })

	-- 開く・閉じる・ボタンの出し入れ
	local st = H.client("menuState")
	H.check("S3 menu button visible in field", st.buttonVisible and not st.visible)
	st = H.client("menuOpen", nil)
	H.check("S3 main menu", st.visible and #st.entries == 4 and st.entries[1].id == "item")
	st = H.client("menuState")
	H.check("S3 menu button hidden while open", not st.buttonVisible)

	-- 道具: 満タンのときは使わない（減らない）。減っていれば 20 回復して1個減る
	st = H.client("menuOpen", "item")
	H.check("S3 item list", #st.entries == 1 and st.entries[1].id == "Herb" and st.entries[1].active)
	st = H.client("menuPress", "Herb")
	H.check("S3 herb not used at full HP", H.hook("count", "Herb") == 2 and st.status ~= "", st.status)
	p:SetAttribute("HP", 5)
	st = H.client("menuPress", "Herb")
	-- （自然回復で少し増えることがあるので、25 以上で判定。文章は 20 回復）
	H.check(
		"S3 herb heals 20",
		p:GetAttribute("HP") >= 25 and H.hook("count", "Herb") == 1 and st.status:find("20 回復") ~= nil,
		st.status
	)

	-- 呪文: Lv1 ではファイアだけ（フィールドでは使えない）。Lv3 でヒールを使える
	st = H.client("menuOpen", "skill")
	H.check("S3 fire not usable in field", #st.entries == 1 and not st.entries[1].active)
	H.hook("addExp", 200)
	p:SetAttribute("HP", 10)
	local mp = p:GetAttribute("MP")
	st = H.client("menuOpen", "skill")
	st = H.client("menuPress", "Heal")
	H.check(
		"S3 heal in field",
		p:GetAttribute("HP") >= 40 and p:GetAttribute("MP") <= mp - 4 + 1 and st.status:find("30 回復") ~= nil,
		st.status
	)

	-- 装備: 持っている武器に替える・外す。持っていないものは装備できない
	H.hook("setItem", { id = "CopperSword", n = 1 })
	H.hook("setItem", { id = "IronSword", n = 1 })
	H.hook("equip", { slot = "Weapon", id = "IronSword" })
	st = H.client("menuOpen", "equip:Weapon")
	st = H.client("menuPress", "CopperSword")
	H.check(
		"S3 change weapon",
		p:GetAttribute("Weapon") == "CopperSword" and p:GetAttribute("EquipAtk") == 4,
		st.status
	)
	st = H.client("menuPress", "RemoveWeapon")
	H.check("S3 remove weapon", p:GetAttribute("Weapon") == "" and p:GetAttribute("EquipAtk") == 0)
	local r = H.client("menuRaw", { action = "equip", slot = "Armor", id = "WoodShield" })
	H.check("S3 cannot equip unowned", r.ok == false and p:GetAttribute("Armor") == "")

	-- 強さ: 能力値と装備が出る
	st = H.client("menuOpen", "status")
	H.check("S3 status page", st.text:find("Lv " .. p:GetAttribute("Level")) ~= nil and st.text:find("攻撃") ~= nil)
	H.client("menuClose")

	-- 偽の頼みは何もしない（HP・MP を満タンにして、自然回復で変わらないようにする）
	p:SetAttribute("HP", p:GetAttribute("MaxHP"))
	p:SetAttribute("MP", p:GetAttribute("MaxMP"))
	local hp = p:GetAttribute("HP")
	for i, req in ipairs({
		{ action = "use", cmd = "item:Bogus" },
		{ action = "use", cmd = "skill:Fire" },
		{ action = "use", cmd = string.rep("x", 200) },
		{ action = "equip", slot = "Hat", id = "IronSword" },
		{ action = "hack" },
		"string",
	}) do
		r = H.client("menuRaw", req)
		H.check("S3 forged request ignored " .. i, r.ok == false and p:GetAttribute("HP") == hp)
	end

	-- 戦闘中・会話中は使えない（メニューも閉じる）
	H.client("menuOpen", nil)
	H.hook("battle", "Slime")
	task.wait(1)
	st = H.client("menuState")
	r = H.client("menuRaw", { action = "use", cmd = "item:Herb" })
	H.check("S3 menu closed and refused in battle", not st.visible and not st.buttonVisible and r.ok == false)
	H.hook("endBattle")
	H.client("waitBattleClosed", 20)
end
