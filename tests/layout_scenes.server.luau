-- タスク5の場面づくり（Server で実行）。_G.makeScene(name) を登録して field を作る
-- field: お知らせ（長文）を出す / shop: お店を開いてお知らせを出す / battle: 戦闘を始める
_G.makeScene = function(name)
	local p = game.Players:GetPlayers()[1]
	while not (p.Character and p.Character:FindFirstChild("HumanoidRootPart")) do
		task.wait(0.2)
	end
	local R = game.ReplicatedStorage.RPG.Remotes
	local C = require(game.ReplicatedStorage.RPG.Config)
	if name == "field" then
		p.Character:PivotTo(CFrame.new(0, 4, 0))
		task.wait(0.5)
		R.Notice:FireClient(
			p,
			C.Quests[2].Offer .. "\n\nクエスト「ゴブリンキングを たおせ」を うけた！"
		)
	elseif name == "shop" then
		p.Character:PivotTo(CFrame.new(-16, 4, 28))
		task.wait(0.5)
		local list = {}
		for _, item in ipairs(C.ShopItems) do
			table.insert(
				list,
				{ Id = item.Id, Name = item.Name, Price = item.Price, Kind = item.Kind, Desc = item.Desc }
			)
		end
		R.ShopOpen:FireClient(p, list)
		task.wait(0.3)
		R.Notice:FireClient(p, "おかねが たりない！")
	elseif name == "battle" then
		p:SetAttribute("Herbs", 9)
		game.ServerStorage.RPGTest:Invoke("battle", p, "Goblin")
	end
	task.wait(1.5)
	return name .. " ready"
end
return _G.makeScene("field")
