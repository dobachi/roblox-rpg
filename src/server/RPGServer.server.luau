-- ターン制バトルのサーバー側処理。ダメージ計算や経験値はすべてサーバーで決める。
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RPG = ReplicatedStorage:WaitForChild("RPG")
local Config = require(RPG:WaitForChild("Config"))
local Remotes = RPG:WaitForChild("Remotes")
local BattleStart = Remotes:WaitForChild("BattleStart")
local BattleCommand = Remotes:WaitForChild("BattleCommand")
local BattleUpdate = Remotes:WaitForChild("BattleUpdate")
local BattleEnd = Remotes:WaitForChild("BattleEnd")
local ShopOpen = Remotes:WaitForChild("ShopOpen")
local ShopBuy = Remotes:WaitForChild("ShopBuy")
local Notice = Remotes:WaitForChild("Notice")

local EnemiesFolder = workspace:WaitForChild("Enemies")

local battles = {}   -- [player] = { enemy = Model, def = table, hp = number, busy = bool }
local cooldown = {}  -- [player] = os.clock() まではエンカウントしない

---------------------------------------------------------------- プレイヤーのステータス
local function syncLeaderstats(player)
	local ls = player:FindFirstChild("leaderstats")
	if ls then
		ls.Lv.Value = player:GetAttribute("Level")
	end
end

local function setupPlayer(player)
	local b = Config.Base
	player:SetAttribute("Level", 1)
	player:SetAttribute("Exp", 0)
	player:SetAttribute("NextExp", Config.ExpToNext(1))
	player:SetAttribute("MaxHP", b.MaxHP)
	player:SetAttribute("HP", b.MaxHP)
	player:SetAttribute("MaxMP", b.MaxMP)
	player:SetAttribute("MP", b.MaxMP)
	player:SetAttribute("Atk", b.Atk)
	player:SetAttribute("Def", b.Def)
	player:SetAttribute("InBattle", false)
	player:SetAttribute("Gold", 0)
	player:SetAttribute("Herbs", 0)
	player:SetAttribute("Weapon", "")      -- 装備中のアイテムId
	player:SetAttribute("Shield", "")
	player:SetAttribute("EquipAtk", 0)
	player:SetAttribute("EquipDef", 0)

	local ls = Instance.new("Folder")
	ls.Name = "leaderstats"
	local lv = Instance.new("IntValue")
	lv.Name = "Lv"
	lv.Value = 1
	lv.Parent = ls
	local gold = Instance.new("IntValue")
	gold.Name = "G"
	gold.Parent = ls
	ls.Parent = player
end

local function setGold(player, amount)
	player:SetAttribute("Gold", amount)
	local ls = player:FindFirstChild("leaderstats")
	if ls then ls.G.Value = amount end
end

local function totalAtk(player)
	return player:GetAttribute("Atk") + player:GetAttribute("EquipAtk")
end

local function totalDef(player)
	return player:GetAttribute("Def") + player:GetAttribute("EquipDef")
end

local function addExp(player, amount, log)
	local exp = player:GetAttribute("Exp") + amount
	local level = player:GetAttribute("Level")
	while exp >= Config.ExpToNext(level) do
		exp -= Config.ExpToNext(level)
		level += 1
		local g = Config.Growth
		for stat, inc in pairs(g) do
			player:SetAttribute(stat, player:GetAttribute(stat) + inc)
		end
		player:SetAttribute("HP", player:GetAttribute("MaxHP"))
		player:SetAttribute("MP", player:GetAttribute("MaxMP"))
		table.insert(log, ("レベルが %d に あがった！"):format(level))
	end
	player:SetAttribute("Level", level)
	player:SetAttribute("Exp", exp)
	player:SetAttribute("NextExp", Config.ExpToNext(level))
	syncLeaderstats(player)
end

---------------------------------------------------------------- 敵の表示切り替え
local function setEnemyVisible(enemy, visible)
	for _, d in ipairs(enemy:GetDescendants()) do
		if d:IsA("BasePart") then
			if d:GetAttribute("OrigTransparency") == nil then
				d:SetAttribute("OrigTransparency", d.Transparency)
				d:SetAttribute("OrigCollide", d.CanCollide)
			end
			d.Transparency = visible and d:GetAttribute("OrigTransparency") or 1
			d.CanCollide = visible and d:GetAttribute("OrigCollide") or false
		elseif d:IsA("BillboardGui") then
			d.Enabled = visible
		end
	end
end

local function defeatEnemy(enemy)
	enemy:SetAttribute("Defeated", true)
	setEnemyVisible(enemy, false)
	task.delay(Config.RespawnTime, function()
		if enemy.Parent then
			setEnemyVisible(enemy, true)
			enemy:SetAttribute("Defeated", false)
			enemy:SetAttribute("Busy", false)
		end
	end)
end

---------------------------------------------------------------- バトル開始・終了
local function setFrozen(player, frozen)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if root then
		root.Anchored = frozen
	end
end

local function endBattle(player, result, log)
	local bt = battles[player]
	if not bt then return end
	battles[player] = nil
	cooldown[player] = os.clock() + Config.BattleCooldown
	player:SetAttribute("InBattle", false)
	setFrozen(player, false)

	if result == "win" then
		defeatEnemy(bt.enemy)
	else
		bt.enemy:SetAttribute("Busy", false)
	end

	if result == "lose" then
		-- 全滅：スポーン地点に戻って全回復。経験値はそのまま、お金は半分
		local gold = player:GetAttribute("Gold")
		if gold > 0 then
			setGold(player, math.floor(gold / 2))
			table.insert(log, "おかねが はんぶんに なってしまった……")
		end
		player:SetAttribute("HP", player:GetAttribute("MaxHP"))
		player:SetAttribute("MP", player:GetAttribute("MaxMP"))
		local spawn = workspace:FindFirstChildOfClass("SpawnLocation")
		local char = player.Character
		if spawn and char then
			char:PivotTo(spawn.CFrame + Vector3.new(0, 4, 0))
		end
	end

	if player.Parent then
		BattleEnd:FireClient(player, { result = result, log = log })
	end
end

local function startBattle(player, enemy)
	local def = Config.Enemies[enemy:GetAttribute("EnemyType")]
	if not def then return end
	enemy:SetAttribute("Busy", true)
	player:SetAttribute("InBattle", true)
	battles[player] = { enemy = enemy, def = def, hp = def.MaxHP, busy = false }
	setFrozen(player, true)
	BattleStart:FireClient(player, {
		name = def.DisplayName,
		hp = def.MaxHP,
		maxHP = def.MaxHP,
		fireCost = Config.FireCost,
		herbHeal = Config.HerbHeal,
	})
end

local function onEnemyTouched(enemy, hit)
	local char = hit:FindFirstAncestorOfClass("Model")
	local player = char and Players:GetPlayerFromCharacter(char)
	if not player then return end
	if battles[player] then return end
	if enemy:GetAttribute("Busy") or enemy:GetAttribute("Defeated") then return end
	if (cooldown[player] or 0) > os.clock() then return end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then return end
	startBattle(player, enemy)
end

local function hookEnemy(enemy)
	if not enemy:IsA("Model") then return end
	for _, d in ipairs(enemy:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Touched:Connect(function(hit)
				onEnemyTouched(enemy, hit)
			end)
		end
	end
end

for _, e in ipairs(EnemiesFolder:GetChildren()) do
	hookEnemy(e)
end
EnemiesFolder.ChildAdded:Connect(hookEnemy)

---------------------------------------------------------------- ターン処理
local function roll(base)
	-- ±15% のぶれ。最低1ダメージ
	return math.max(1, math.floor(base * (0.85 + math.random() * 0.3) + 0.5))
end

local function sendUpdate(player, bt, log)
	BattleUpdate:FireClient(player, { log = log, enemyHP = math.max(bt.hp, 0), enemyMaxHP = bt.def.MaxHP })
end

BattleCommand.OnServerEvent:Connect(function(player, cmd)
	local bt = battles[player]
	if not bt or bt.busy or typeof(cmd) ~= "string" then return end
	bt.busy = true

	local def = bt.def
	local name = player.DisplayName
	local log = {}
	local defending = false

	if cmd == "attack" then
		local dmg = roll(totalAtk(player) - def.Def / 2)
		bt.hp -= dmg
		table.insert(log, ("%sの こうげき！ %sに %dの ダメージ！"):format(name, def.DisplayName, dmg))
	elseif cmd == "fire" then
		local mp = player:GetAttribute("MP")
		if mp < Config.FireCost then
			-- MP不足はターンを消費しない
			sendUpdate(player, bt, { "MPが たりない！" })
			bt.busy = false
			return
		end
		player:SetAttribute("MP", mp - Config.FireCost)
		local dmg = roll(6 + player:GetAttribute("Level") * 3) -- 魔法は防御無視
		bt.hp -= dmg
		table.insert(log, ("%sは ファイアを となえた！ %sに %dの ダメージ！"):format(name, def.DisplayName, dmg))
	elseif cmd == "herb" then
		local herbs = player:GetAttribute("Herbs")
		if herbs <= 0 then
			sendUpdate(player, bt, { "やくそうを もっていない！" })
			bt.busy = false
			return
		end
		player:SetAttribute("Herbs", herbs - 1)
		local before = player:GetAttribute("HP")
		local after = math.min(player:GetAttribute("MaxHP"), before + Config.HerbHeal)
		player:SetAttribute("HP", after)
		table.insert(log, ("%sは やくそうを つかった！ HPが %d かいふくした！"):format(name, after - before))
	elseif cmd == "defend" then
		defending = true
		table.insert(log, ("%sは みを まもっている。"):format(name))
	elseif cmd == "run" then
		if math.random() < Config.RunChance then
			endBattle(player, "run", { ("%sは にげだした！"):format(name), "うまく にげきれた！" })
			return
		end
		table.insert(log, "しかし まわりこまれてしまった！")
	else
		bt.busy = false
		return
	end

	-- 敵を倒した？
	if bt.hp <= 0 then
		table.insert(log, ("%sを たおした！"):format(def.DisplayName))
		table.insert(log, ("けいけんちを %d かくとく！"):format(def.Exp))
		if def.Gold and def.Gold > 0 then
			setGold(player, player:GetAttribute("Gold") + def.Gold)
			table.insert(log, ("%d ゴールドを てにいれた！"):format(def.Gold))
		end
		addExp(player, def.Exp, log)
		sendUpdate(player, bt, {})
		endBattle(player, "win", log)
		return
	end

	-- 敵のターン
	local dmg = roll(def.Atk - totalDef(player) / 2)
	if defending then
		dmg = math.max(1, math.floor(dmg / 2))
	end
	local hp = math.max(0, player:GetAttribute("HP") - dmg)
	player:SetAttribute("HP", hp)
	table.insert(log, ("%sの こうげき！ %sは %dの ダメージを うけた！"):format(def.DisplayName, name, dmg))

	if hp <= 0 then
		table.insert(log, ("%sは ちからつきた……"):format(name))
		sendUpdate(player, bt, {})
		endBattle(player, "lose", log)
		return
	end

	sendUpdate(player, bt, log)
	bt.busy = false
end)

---------------------------------------------------------------- 村（道具屋・宿屋）
local Village = workspace:WaitForChild("Village")
local shopkeeper = Village:WaitForChild("Shopkeeper")
local innkeeper = Village:WaitForChild("Innkeeper")

local itemsById = {}
for _, item in ipairs(Config.ShopItems) do
	itemsById[item.Id] = item
end

local function isNear(player, npcModel)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	return root ~= nil and (root.Position - npcModel:GetPivot().Position).Magnitude <= Config.ShopRange
end

local function shopList()
	local list = {}
	for _, item in ipairs(Config.ShopItems) do
		table.insert(list, { Id = item.Id, Name = item.Name, Price = item.Price, Kind = item.Kind, Desc = item.Desc })
	end
	return list
end

shopkeeper.PrimaryPart:WaitForChild("Prompt").Triggered:Connect(function(player)
	if battles[player] then return end
	ShopOpen:FireClient(player, shopList())
end)

ShopBuy.OnServerEvent:Connect(function(player, itemId)
	if battles[player] or typeof(itemId) ~= "string" then return end
	local item = itemsById[itemId]
	if not item then return end
	if not isNear(player, shopkeeper) then
		Notice:FireClient(player, "みせから はなれすぎている。")
		return
	end
	local gold = player:GetAttribute("Gold")

	if item.Kind == "herb" and player:GetAttribute("Herbs") >= Config.MaxHerbs then
		Notice:FireClient(player, ("やくそうは %dこまでしか もてない。"):format(Config.MaxHerbs))
		return
	end
	if item.Kind == "weapon" and player:GetAttribute("Weapon") == item.Id
		or item.Kind == "shield" and player:GetAttribute("Shield") == item.Id then
		Notice:FireClient(player, ("%sは もう そうびしている。"):format(item.Name))
		return
	end
	if gold < item.Price then
		Notice:FireClient(player, "おかねが たりない！")
		return
	end

	setGold(player, gold - item.Price)
	if item.Kind == "herb" then
		player:SetAttribute("Herbs", player:GetAttribute("Herbs") + 1)
		Notice:FireClient(player, "やくそうを かった。")
	elseif item.Kind == "weapon" then
		player:SetAttribute("Weapon", item.Id)
		player:SetAttribute("EquipAtk", item.Atk)
		Notice:FireClient(player, ("%sを そうびした！"):format(item.Name))
	elseif item.Kind == "shield" then
		player:SetAttribute("Shield", item.Id)
		player:SetAttribute("EquipDef", item.Def)
		Notice:FireClient(player, ("%sを そうびした！"):format(item.Name))
	end
end)

innkeeper.PrimaryPart:WaitForChild("Prompt").Triggered:Connect(function(player)
	if battles[player] then return end
	if player:GetAttribute("HP") >= player:GetAttribute("MaxHP") and player:GetAttribute("MP") >= player:GetAttribute("MaxMP") then
		Notice:FireClient(player, "いまは つかれていないようだ。")
		return
	end
	local gold = player:GetAttribute("Gold")
	if gold < Config.InnPrice then
		Notice:FireClient(player, ("ひとばん %dゴールドです。\nおかねが たりないようですね。"):format(Config.InnPrice))
		return
	end
	setGold(player, gold - Config.InnPrice)
	player:SetAttribute("HP", player:GetAttribute("MaxHP"))
	player:SetAttribute("MP", player:GetAttribute("MaxMP"))
	Notice:FireClient(player, "おやすみなさい……\nHPとMPが ぜんかいふくした！")
end)

---------------------------------------------------------------- 接続・切断・自然回復
Players.PlayerAdded:Connect(function(player)
	setupPlayer(player)
	player.CharacterAdded:Connect(function()
		-- 戦闘中にリセットしたら戦闘は終了扱い
		if battles[player] then
			endBattle(player, "run", { "せんとうが 中断された。" })
		end
	end)
end)
for _, p in ipairs(Players:GetPlayers()) do
	if p:GetAttribute("Level") == nil then setupPlayer(p) end
end

Players.PlayerRemoving:Connect(function(player)
	local bt = battles[player]
	if bt then
		bt.enemy:SetAttribute("Busy", false)
	end
	battles[player] = nil
	cooldown[player] = nil
end)

task.spawn(function()
	while true do
		task.wait(Config.RegenInterval)
		for _, p in ipairs(Players:GetPlayers()) do
			if not battles[p] and p:GetAttribute("MaxHP") then
				for _, s in ipairs({ "HP", "MP" }) do
					local max = p:GetAttribute("Max" .. s)
					local cur = p:GetAttribute(s)
					if cur < max then
						p:SetAttribute(s, math.min(max, cur + math.max(1, math.floor(max * Config.RegenRate))))
					end
				end
			end
		end
	end
end)
