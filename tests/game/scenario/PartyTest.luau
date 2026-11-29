-- 仲間 段階1（P1）: イベントで加える・外す・人数の上限・条件 InParty・装備・セーブ・古いセーブ・メニューの強さ
return function(H)
	local p = H.player
	local function ids()
		local out = {}
		for _, m in ipairs(H.hook("party")) do
			table.insert(out, m.Id)
		end
		return table.concat(out, ",")
	end
	local function run(id, commands)
		H.hook("registerEvent", { id = id, def = { Pages = { { Commands = commands } } } })
		H.hook("talk", id)
		H.hook("unregisterEvent", id)
	end

	-- Q1-3 イベントで加える。加えられたら Result = 1
	run("TestJoin", {
		{ AddMember = "Mage" },
		{ If = { { Result = 1 } }, Then = { { SetFlag = "Joined" } } },
		{ AddMember = "Mage" },
		{ If = { { Result = 0 } }, Then = { { SetFlag = "Twice" } } },
		{ If = { { InParty = "Mage" } }, Then = { { SetFlag = "InParty" } } },
		{ If = { { NotInParty = "Priest" } }, Then = { { SetFlag = "NoPriest" } } },
	})
	H.check("Q1-3 AddMember joins", ids() == "Mage" and H.hook("flag", "Joined"), ids())
	H.check("Q1-2 the same member cannot join twice", H.hook("flag", "Twice") == true)
	H.check("Q1-3 InParty and NotInParty", H.hook("flag", "InParty") and H.hook("flag", "NoPriest"))

	-- Q1-2 画面に届く値（名前・加わったときのレベル・HP）
	local raw = p:GetAttribute("Party")
	local list = game:GetService("HttpService"):JSONDecode(raw)
	H.check(
		"Q1-2 party attribute has the stats",
		list[1].Name == "見習い魔法使い"
			and list[1].Level == 2
			and list[1].HP == list[1].MaxHP
			and list[1].MaxHP > 0,
		raw
	)

	-- Q1-2 加わったときの装備は持ち物に足して付ける。主人公は仲間が付けている分を使えない
	H.hook("addMember", "Warrior")
	local warrior = H.hook("party")[2]
	H.check(
		"Q1-2 join equipment",
		warrior.Weapon == "CopperSword" and H.hook("count", "CopperSword") == 1,
		warrior.Weapon
	)
	H.check(
		"Q1-2 leader cannot take an item a member uses",
		H.hook("equip", { slot = "Weapon", id = "CopperSword" }) == false and p:GetAttribute("Weapon") == ""
	)

	-- Q1-2 人数の上限（主人公を含めて Config.PartyMax）
	local old = H.hook("setPartyMax", 3)
	local r = H.hook("addMember", "Priest")
	H.check("Q1-2 party is full", r.ok == false and r.why == "full" and ids() == "Mage,Warrior", tostring(r.why))
	H.hook("setPartyMax", old)
	H.check(
		"Q1-2 joins when there is room",
		H.hook("addMember", "Priest").ok == true and ids() == "Mage,Warrior,Priest"
	)

	-- Q1-3 外す
	run("TestLeave", {
		{ RemoveMember = "Mage" },
		{ RemoveMember = "Mage" },
		{ If = { { Result = 0 } }, Then = { { SetFlag = "NotThere" } } },
	})
	H.check("Q1-3 RemoveMember", ids() == "Warrior,Priest" and H.hook("flag", "NotThere") == true, ids())

	-- Q1-5 メニューの「強さ」に仲間が出る
	local st = H.client("menuOpen", "status")
	H.check(
		"Q1-5 status page lists members",
		st.text:find("見習い戦士", 1, true) ~= nil and st.text:find("見習い僧侶", 1, true) ~= nil,
		st.text
	)
	H.client("menuClose")

	-- Q1-4 セーブして読みなおしても残る（装備も）
	H.hook("save")
	H.hook("reload")
	local after = H.hook("party")
	H.check(
		"Q1-4 party survives reload",
		ids() == "Warrior,Priest" and after[1].Weapon == "CopperSword" and after[1].Level == 2,
		ids()
	)

	-- Q1-4 古いセーブ（パーティが無い）は主人公 1 人。おかしな値は直す
	H.hook("saveRaw", { Level = 3 })
	H.hook("reload")
	H.check("Q1-4 old save has no members", ids() == "")
	H.hook("saveRaw", { Level = 3, Party = { { Id = "Ghost" }, { Id = "Hero" }, { Id = "Mage", Level = "x" } } })
	H.hook("reload")
	local fixed = H.hook("party")
	H.check("Q1-4 broken party data is fixed", ids() == "Mage" and fixed[1].Level == 2, ids())
end
