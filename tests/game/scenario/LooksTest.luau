-- RPG らしい見た目（V1a）: ちびキャラの体型・職業ごとの装飾品（仲間・主人公・戦闘の場所）・ぶつからない
return function(H)
	local p = H.player
	local function waitFor(cond, timeout)
		local t0 = os.clock()
		while not cond() and os.clock() - t0 < (timeout or 8) do
			task.wait(0.1)
		end
		return cond()
	end
	local function follower(id)
		local f = workspace:FindFirstChild("Followers")
		f = f and f:FindFirstChild(p.Name)
		return f and f:FindFirstChild(id)
	end
	local function outfitParts(model)
		local o = model and model:FindFirstChild("RPGOutfit")
		return o and #o:GetChildren() or 0
	end
	H.hook("addMember", "Mage")
	H.hook("addMember", "Warrior")
	H.check(
		"V-1 followers appear",
		waitFor(function()
			return follower("Mage") ~= nil and follower("Warrior") ~= nil
		end)
	)
	local mage = follower("Mage")
	H.check("V-1 chibi head", mage.Head.Size.Y > 1.5, tostring(mage.Head.Size.Y))
	H.check(
		"V-1 mage outfit (hat, robe, hair)",
		mage.RPGOutfit:FindFirstChild("Brim") ~= nil and outfitParts(mage) >= 8
	)
	H.check("V-1 warrior outfit (helmet)", follower("Warrior").RPGOutfit:FindFirstChild("Crest") ~= nil)
	-- V-3 ぶつからない・触れても何も起きない
	local ok = true
	for _, d in ipairs(mage.RPGOutfit:GetChildren()) do
		ok = ok and d.CanCollide == false and d.CanTouch == false
	end
	H.check("V-3 outfit does not collide", ok)
	-- V-2 主人公
	local char = p.Character
	H.check("V-2 hero look applied", waitFor(function()
		return char:GetAttribute("HeroLook") == true
	end) and char.Head.Size.Y > 1.5 and char:FindFirstChild("RPGOutfit") ~= nil)
	H.check(
		"V-2 hero headband and cape",
		char.RPGOutfit:FindFirstChild("Band") ~= nil and char.RPGOutfit:FindFirstChild("Cape") ~= nil
	)
	-- V-2 武器の見た目も付く
	-- （銅の剣は戦士が持っているので、鉄の剣で）
	H.hook("setItem", { id = "IronSword", n = 1 })
	H.hook("equip", { slot = "Weapon", id = "IronSword" })
	H.check(
		"V-2 weapon look still attached",
		waitFor(function()
			return char:FindFirstChild("Equip_Weapon") ~= nil
		end, 3)
	)
	-- V-1 戦闘の場所の仲間にも装飾品
	H.battleNear("Slime")
	local v = H.client("battleView")
	H.check("V-1 battle copies keep the outfit", v.alliesWithOutfit == 3, tostring(v.alliesWithOutfit))
	H.endBattle()
end
