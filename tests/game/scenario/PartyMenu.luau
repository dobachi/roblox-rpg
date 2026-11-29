-- 仲間 段階1の抜け（P1b）: メニューで人を選ぶ（呪文・道具・装備）、回復が仲間にも効く、持ち物が減ったときの仲間の装備
return function(H)
	local p = H.player
	p.Character:PivotTo(CFrame.new(0, 4, 0))
	H.hook("addMember", "Priest")
	H.hook("addMember", "Warrior")
	local function ids(st)
		local out = {}
		for _, e in ipairs(st.entries) do
			table.insert(out, e.id)
		end
		return table.concat(out, ",")
	end
	local function entryText(st, id)
		for _, e in ipairs(st.entries) do
			if e.id == id then
				return e.text
			end
		end
		return nil
	end

	-- B-2 呪文: 唱える人 → その人の呪文 → 相手
	local st = H.client("menuOpen", "skill")
	H.check("B-2 skill asks who casts", ids(st) == "char:Hero,char:Priest,char:Warrior", ids(st))
	st = H.client("menuPress", "char:Priest")
	H.check("B-2 caster's spells", st.page == "skill@Priest" and entryText(st, "Heal") ~= nil, st.page)
	local pr0 = H.hook("member", "Priest")
	H.hook("setMemberHP", { id = "Warrior", hp = 5 })
	st = H.client("menuPress", "Heal")
	H.check("B-2 heal asks the target", st.page == "target" and entryText(st, "target:Warrior") ~= nil, st.page)
	st = H.client("menuPress", "target:Warrior")
	local w1, pr1 = H.hook("member", "Warrior"), H.hook("member", "Priest")
	H.check(
		"B-2 priest heals the warrior",
		w1.HP > 5 and pr1.MP < pr0.MP and st.status:find("見習い僧侶はヒールを唱えた", 1, true) ~= nil,
		st.status
	)

	-- B-3 道具: 相手を選んで使う。満タンの人には使わない
	H.hook("setItem", { id = "Herb", n = 2 })
	H.hook("setMemberHP", { id = "Warrior", hp = 5 })
	H.client("menuOpen", "item")
	st = H.client("menuPress", "Herb")
	H.check("B-3 item asks the target", st.page == "target")
	st = H.client("menuPress", "target:Warrior")
	H.check("B-3 herb on a member", H.hook("count", "Herb") == 1 and H.hook("member", "Warrior").HP > 5, st.status)
	st = H.client("menuPress", "target:Priest")
	H.check("B-3 not needed when full", H.hook("count", "Herb") == 1, st.status)

	-- B-1 装備: だれの装備か → 欄 → 候補（ほかの人が付けている分は出さない）
	H.hook("setItem", { id = "IronSword", n = 1 })
	st = H.client("menuOpen", "equip")
	H.check("B-1 equip asks whose", ids(st) == "char:Hero,char:Priest,char:Warrior", ids(st))
	st = H.client("menuOpen", "equip:Weapon@Hero")
	H.check(
		"B-1 leader cannot pick the member's sword",
		entryText(st, "CopperSword") == nil and entryText(st, "IronSword") ~= nil,
		ids(st)
	)
	st = H.client("menuOpen", "equip:Weapon@Warrior")
	local atk = H.hook("party")[2] and game:GetService("HttpService"):JSONDecode(p:GetAttribute("Party"))[2].Atk
	H.check(
		"B-1 member's candidates and diff",
		(entryText(st, "CopperSword") or ""):find("装備中", 1, true) ~= nil
			and (entryText(st, "IronSword") or ""):find("攻撃 " .. tostring(atk), 1, true) ~= nil,
		tostring(entryText(st, "IronSword"))
	)
	st = H.client("menuPress", "IronSword")
	H.check("B-1 member changes weapon", H.hook("member", "Warrior").Weapon == "IronSword", st.status)
	st = H.client("menuOpen", "equip:Weapon@Hero")
	H.check("B-1 freed sword is a candidate again", entryText(st, "CopperSword") ~= nil)
	H.client("menuClose")

	-- B-5 持ち物が減ったら、足りなくなった仲間の装備が外れる
	H.hook("removeItem", { id = "IronSword", n = 1 })
	H.check("B-5 member's gear removed with the item", H.hook("member", "Warrior").Weapon == "")

	-- B-6 サーバーは、仲間にいない人・おかしな頼みを断る
	local r1 = H.client("menuRaw", { action = "use", cmd = "item:Herb", target = "Ghost" })
	local r2 = H.client("menuRaw", { action = "equip", slot = "Weapon", id = "CopperSword", who = "Ghost" })
	local r3 = H.client("menuRaw", { action = "use", cmd = "skill:Heal", user = 5 })
	H.check("B-6 refuses unknown people", r1.ok == false and r2.ok == false and r3.ok == false)

	-- B-4 宿屋: 主人公が満タンでも、仲間が減っていれば有料で泊まり、仲間も治る
	p:SetAttribute("Gold", 100)
	H.hook("setMemberHP", { id = "Warrior", hp = 3 })
	p.Character:PivotTo(CFrame.new(16, 4, 28))
	task.wait(0.3)
	H.hook("talk", "Innkeeper")
	local w = H.hook("member", "Warrior")
	H.check(
		"B-4 inn heals members and is not free",
		w.HP == w.MaxHP and p:GetAttribute("Gold") == 90,
		tostring(p:GetAttribute("Gold"))
	)
	-- H1 フィールドの表: 主人公と仲間が一人一行。押すと主人公だけに畳む
	local hud = H.client("hud")
	H.check(
		"H1 field table lists the party",
		hud.rows == 3 and hud.names[2]:find("見習い僧侶", 1, true) ~= nil,
		hud.rows
	)
	hud = H.client("hud", true)
	H.check("H1 folds to the leader", hud.rows == 1 and hud.collapsed == true)
	hud = H.client("hud", false)
	H.check("H1 unfolds", hud.rows == 3)
	-- B-4 自然回復
	H.hook("setMemberHP", { id = "Warrior", hp = 3 })
	task.wait(7)
	H.check("B-4 members regenerate", H.hook("member", "Warrior").HP > 3)
end
