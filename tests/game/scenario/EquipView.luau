-- 装備の見た目（タスク11）。キャラに付く・メニューの装備欄と絵・替えたらどう変わるか
return function(H)
	local p = H.player
	H.reset()
	p.Character:PivotTo(CFrame.new(0, 4, 0))
	task.wait(0.3)
	H.hook("setItem", { id = "CopperSword", n = 1 })
	H.hook("setItem", { id = "IronSword", n = 1 })
	H.hook("setItem", { id = "WoodShield", n = 1 })

	local function look(slot)
		task.wait(0.4)
		return p.Character:FindFirstChild("Equip_" .. slot)
	end
	local function mountOf(m)
		local w = m and m.PrimaryPart and m.PrimaryPart:FindFirstChild("Mount")
		return w and w.Part0 and w.Part0.Name
	end

	-- E1 キャラに付く: 剣は右手、盾は左腕。当たり判定なし。替えると替わり、外すと消える
	H.hook("equip", { slot = "Weapon", id = "IronSword" })
	H.hook("equip", { slot = "Armor", id = "WoodShield" })
	local w, a = look("Weapon"), look("Armor")
	H.check(
		"E1 sword on right hand",
		w ~= nil
			and w:GetAttribute("ItemId") == "IronSword"
			and (mountOf(w) == "RightHand" or mountOf(w) == "Right Arm"),
		tostring(mountOf(w))
	)
	H.check(
		"E1 shield on left arm",
		a ~= nil and (mountOf(a) == "LeftLowerArm" or mountOf(a) == "Left Arm"),
		tostring(mountOf(a))
	)
	local touchable = false
	for _, d in ipairs(w:GetDescendants()) do
		if d:IsA("BasePart") and (d.CanTouch or d.CanCollide) then
			touchable = true
		end
	end
	H.check("E1 no collision or touch", not touchable)
	local hand = w.PrimaryPart.Mount.Part0
	H.check("E1 sword near the hand", (w.PrimaryPart.Position - hand.Position).Magnitude < 2)
	H.hook("equip", { slot = "Weapon", id = "CopperSword" })
	w = look("Weapon")
	H.check("E1 changes with equipment", w ~= nil and w:GetAttribute("ItemId") == "CopperSword")
	H.hook("equip", { slot = "Weapon", id = "" })
	H.check("E1 removed when unequipped", look("Weapon") == nil)

	-- E1 キャラクターが作り直されても付く
	H.hook("equip", { slot = "Weapon", id = "IronSword" })
	p:LoadCharacter()
	local t = os.clock()
	while not (p.Character and p.Character:FindFirstChild("Equip_Weapon")) and os.clock() - t < 8 do
		task.wait(0.2)
	end
	H.check(
		"E1 reattached after respawn",
		p.Character:FindFirstChild("Equip_Weapon") ~= nil and p.Character:FindFirstChild("Equip_Armor") ~= nil
	)
	p.Character:PivotTo(CFrame.new(0, 4, 0))
	task.wait(0.5)

	-- E4 装備欄: 武器・防具の欄（絵つき）。押すと候補
	local st = H.client("menuOpen", "equip")
	H.check(
		"E4 slots with icons",
		#st.entries == 2
			and st.entries[1].id == "Weapon"
			and st.entries[2].id == "Armor"
			and st.entries[1].icon
			and st.entries[2].icon
	)
	H.check("E4 slot shows the equipped name", st.entries[1].text:find("鉄の剣") ~= nil)
	st = H.client("menuPress", "Weapon")
	H.check("E4 slot opens candidates", st.page == "equip:Weapon")

	-- E2・E3 候補: 絵と、替えたらどう変わるか。装備中は押せない
	local atk = p:GetAttribute("Atk") + p:GetAttribute("EquipAtk")
	local copper, iron, remove
	for _, e in ipairs(st.entries) do
		if e.id == "CopperSword" then
			copper = e
		elseif e.id == "IronSword" then
			iron = e
		elseif e.id == "RemoveWeapon" then
			remove = e
		end
	end
	H.check("E2 candidate icons", copper ~= nil and copper.icon and iron ~= nil and iron.icon)
	H.check("E3 current is not pressable", iron ~= nil and not iron.active and iron.text:find("装備中") ~= nil)
	local want = ("攻撃 %d → "):format(atk)
	H.check(
		"E3 diff for the copper sword",
		copper ~= nil
			and copper.text:find(want, 1, true) ~= nil
			and copper.text:find(("%d（-5）"):format(atk - 5), 1, true) ~= nil,
		copper and copper.text
	)
	H.check(
		"E3 diff for removing",
		remove ~= nil and remove.text:find(("%d（-9）"):format(atk - 9), 1, true) ~= nil,
		remove and remove.text
	)
	st = H.client("menuPress", "CopperSword")
	H.check("E4 choose from candidates", p:GetAttribute("Weapon") == "CopperSword" and st.page == "equip:Weapon")
	H.client("menuClose")
end
