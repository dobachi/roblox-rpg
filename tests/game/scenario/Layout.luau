-- 画面配置（タスク5）。いまの画面サイズで、フィールド・お店・戦闘の3場面を調べる。
-- 機種ごとに調べるときは、Edit で Device Simulator の機種を切り替えてからテストプレイを始める
return function(H)
	local p = H.player
	local R = game:GetService("ReplicatedStorage").RPG.Remotes
	local LONG =
		"ゴブリンたちを束ねるゴブリンキングが、\n道の先の古い祭壇におる。\nやつは力をためて恐ろしい一撃を放つ。\nためたら身を守るのじゃ。"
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
	R.Notice:FireClient(p, LONG .. "\n\nクエスト「ゴブリンキングを倒せ」を受けた！")
	task.wait(1.5)
	run("field+notice")
	-- フィールドの表に仲間 3 人（4 行）
	for _, id in ipairs({ "Mage", "Warrior", "Priest" }) do
		H.hook("addMember", id)
	end
	task.wait(0.5)
	run("field+party")
	-- フィールドのメニュー（装備の一覧がいちばん長い）
	H.hook("setItem", { id = "CopperSword", n = 1 })
	H.hook("setItem", { id = "IronSword", n = 1 })
	H.hook("setItem", { id = "WoodShield", n = 1 })
	H.hook("equip", { slot = "Weapon", id = "IronSword" })
	H.client("menuOpen", "equip")
	run("menu-equip")
	H.client("menuOpen", "equip:Weapon")
	run("menu-weapons")
	H.client("menuClose")
	-- デバッグメニュー（道具の一覧がいちばん長い・仲間の一覧）
	H.client("debugOpen", "items")
	run("debug-items")
	H.hook("addMember", "Mage")
	H.client("debugOpen", "chars", "Mage")
	run("debug-member")
	H.client("debugOpen", nil)
	-- 会話窓（長い文章と選択肢）
	H.hook("registerEvent", {
		id = "TestLayoutTalk",
		def = {
			Speaker = "村長",
			Pages = { { Commands = { { Text = LONG }, { Choice = { "引き受ける", "やめておく" } } } } },
		},
	})
	H.client("dialogAuto", false)
	H.hook("startEvent", "TestLayoutTalk")
	task.wait(0.5)
	run("talk")
	H.client("dialogReply", nil)
	task.wait(0.5)
	run("talk+choice")
	H.client("dialogAuto", true)
	task.wait(1)
	H.hook("unregisterEvent", "TestLayoutTalk")
	-- 選択肢が 4 つの会話窓（冒険者ギルド）
	H.client("dialogAuto", false)
	H.hook("startEvent", "Guildkeeper")
	task.wait(0.5)
	H.client("dialogReply", nil)
	task.wait(0.4)
	H.client("dialogReply", 1)
	task.wait(0.4)
	H.client("dialogReply", nil)
	task.wait(0.5)
	run("talk+4choices")
	H.client("dialogAuto", true)
	task.wait(1.5)
	-- お店（お知らせも重ねる）
	p.Character:PivotTo(CFrame.new(-16, 4, 28))
	task.wait(0.5)
	H.client("closeShop")
	H.hook("talk", "Shopkeeper") -- 本物のお店を開く
	task.wait(0.3)
	R.Notice:FireClient(p, "お金が足りない！")
	task.wait(1.5)
	run("shop+notice")
	-- 戦闘
	H.hook("setItem", { id = "Herb", n = 9 })
	H.hook("battle", "Goblin")
	task.wait(2.5)
	run("battle")
	-- 戦闘の道具の一覧（コマンド欄の代わりに出る）
	H.client("subMenu", "item")
	run("battle+items")
	H.client("subMenu", nil)
	H.hook("endBattle")
	H.client("waitBattleClosed", 20)
	-- 敵の群れ（敵の窓が 3 行・どの敵？の一覧）
	task.wait(3.5)
	local g = workspace.Enemies:FindFirstChild("Goblin")
	p.Character:PivotTo(CFrame.new(g:GetPivot().Position + Vector3.new(8, 2.4, 6)))
	task.wait(0.3)
	H.hook("battleTroop", { enemy = g.Name, troop = { "Slime", "Slime" } })
	H.client("waitBattleReady", 10)
	run("battle+troop")
	H.client("battlePress", "attack")
	run("battle+targets")
	H.client("subMenu", nil)
	H.hook("endBattle")
	H.client("waitBattleClosed", 20)
end
