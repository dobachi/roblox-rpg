-- 道具屋と宿屋（タスク1の村）。お金が減って品物が増える・装備できる・二重に買えない・遠いと買えない・宿屋で全回復
return function(H)
	local p = H.player
	H.reset()
	p.Character:PivotTo(CFrame.new(-16, 4, 28)) -- 道具屋の前
	task.wait(0.5)
	p:SetAttribute("Gold", 100)
	H.client("buy", "Herb")
	H.check("V0 cannot buy before opening the shop", H.hook("count", "Herb") == 0 and p:GetAttribute("Gold") == 100)
	H.hook("talk", "Shopkeeper") -- 話しかけてお店を開く（会話は検証係が送る）
	H.client("buy", "Herb")
	H.check("V1 buy herb", H.hook("count", "Herb") == 1 and p:GetAttribute("Gold") == 92)
	H.client("buy", "CopperSword")
	H.check(
		"V2 buy and equip weapon",
		p:GetAttribute("Weapon") == "CopperSword" and p:GetAttribute("EquipAtk") == 4 and p:GetAttribute("Gold") == 62
	)
	H.client("buy", "CopperSword")
	H.check("V3 cannot buy the same equipment twice", p:GetAttribute("Gold") == 62)
	H.client("buy", "IronSword")
	H.check(
		"V4 cannot buy without enough gold",
		p:GetAttribute("Weapon") == "CopperSword" and p:GetAttribute("Gold") == 62
	)
	H.client("buy", "Bogus")
	H.check("V5 unknown item is ignored", p:GetAttribute("Gold") == 62)
	H.hook("setItem", { id = "Herb", n = 9 })
	H.client("buy", "Herb")
	H.check("V6 herb limit", H.hook("count", "Herb") == 9 and p:GetAttribute("Gold") == 62)
	p.Character:PivotTo(CFrame.new(0, 4, 0)) -- 店から離れる
	task.wait(0.5)
	H.hook("setItem", { id = "Herb", n = 0 })
	H.client("buy", "Herb")
	H.check("V7 too far from the shop", H.hook("count", "Herb") == 0 and p:GetAttribute("Gold") == 62)
	-- 宿屋
	p:SetAttribute("HP", 1)
	p:SetAttribute("MP", 0)
	H.hook("talk", "Innkeeper")
	H.check(
		"V8 inn heals fully for 10G",
		p:GetAttribute("HP") == p:GetAttribute("MaxHP")
			and p:GetAttribute("MP") == p:GetAttribute("MaxMP")
			and p:GetAttribute("Gold") == 52
	)
	H.hook("talk", "Innkeeper")
	H.check("V9 inn is free of charge when not tired", p:GetAttribute("Gold") == 52)
	p:SetAttribute("HP", 1)
	p:SetAttribute("Gold", 5)
	H.hook("talk", "Innkeeper")
	H.check(
		"V10 inn refuses without enough gold",
		p:GetAttribute("HP") < p:GetAttribute("MaxHP") and p:GetAttribute("Gold") == 5
	)
	-- 「やめる」を選ぶと泊まらない
	p:SetAttribute("Gold", 50)
	H.client("dialogAuto", true, { 2 })
	H.hook("talk", "Innkeeper")
	-- （自然回復で HP は少し増えることがあるので、「全回復していない」で判定する）
	H.check("V11 inn declined", p:GetAttribute("HP") < p:GetAttribute("MaxHP") and p:GetAttribute("Gold") == 50)
	H.client("dialogAuto", true)
	-- 道具屋に話しかけると、あいさつの後にお店が開く
	H.client("closeShop")
	p.Character:PivotTo(CFrame.new(-16, 4, 28)) -- 道具屋の前（離れているとお店はすぐ閉じる）
	task.wait(0.5)
	H.hook("talk", "Shopkeeper")
	H.check("V12 shop opens after greeting", H.client("shopVisible") == true)
	H.client("closeShop")
end
