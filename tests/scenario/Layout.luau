-- 画面配置（タスク5）。いまの画面サイズで、フィールド・お店・戦闘の3場面を調べる。
-- 機種ごとに調べるときは、Edit で Device Simulator の機種を切り替えてからテストプレイを始める
return function(H)
	local p = H.player
	local R = game:GetService("ReplicatedStorage").RPG.Remotes
	local Data = game:GetService("ReplicatedStorage").RPG.Data
	local Quests, Items = require(Data.Quests), require(Data.Items)
	local phone = nil
	local function run(scene)
		local results, size = H.client("layout", scene, phone)
		if phone == nil then
			-- 高さ 500 未満の画面はスマホとして扱い、ボタンの高さも調べる
			local h = tonumber(size:match("x(%d+)"))
			phone = h ~= nil and h < 500
			results, size = H.client("layout", scene, phone)
		end
		for _, r in ipairs(results) do
			H.check(r.text, r.ok, not r.ok and size or nil)
		end
	end
	H.reset()
	-- フィールド（長いお知らせを出す）
	p.Character:PivotTo(CFrame.new(0, 4, 0))
	task.wait(0.5)
	R.Notice:FireClient(p, Quests[2].Offer .. "\n\nクエスト「ゴブリンキングを倒せ」を受けた！")
	task.wait(1.5)
	run("field+notice")
	-- お店（お知らせも重ねる）
	p.Character:PivotTo(CFrame.new(-16, 4, 28))
	task.wait(0.5)
	local list = {}
	for _, item in ipairs(Items) do
		table.insert(list, { Id = item.Id, Name = item.Name, Price = item.Price, Kind = item.Kind, Desc = item.Desc })
	end
	R.ShopOpen:FireClient(p, list)
	task.wait(0.3)
	R.Notice:FireClient(p, "お金が足りない！")
	task.wait(1.5)
	run("shop+notice")
	-- 戦闘
	p:SetAttribute("Herbs", 9)
	H.hook("battle", "Goblin")
	task.wait(2.5)
	run("battle")
	H.hook("endBattle")
	H.client("waitBattleClosed", 20)
end
