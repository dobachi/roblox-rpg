-- ターン制バトルのサーバー側処理。ダメージ計算や経験値はすべてサーバーで決める。
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RPG = ReplicatedStorage:WaitForChild("RPG")
local Config = require(RPG:WaitForChild("Config"))
local SaveService = require(script.Parent:WaitForChild("SaveService"))
local Remotes = RPG:WaitForChild("Remotes")
local BattleStart = Remotes:WaitForChild("BattleStart")
local BattleCommand = Remotes:WaitForChild("BattleCommand")
local BattleUpdate = Remotes:WaitForChild("BattleUpdate")
local BattleEnd = Remotes:WaitForChild("BattleEnd")
local ShopOpen = Remotes:WaitForChild("ShopOpen")
local ShopBuy = Remotes:WaitForChild("ShopBuy")
local Notice = Remotes:WaitForChild("Notice")
local Ending = Remotes:WaitForChild("Ending")
local EndingDone = Remotes:WaitForChild("EndingDone")
local DebugJump = Remotes:WaitForChild("DebugJump")
local DebugAction = Remotes:WaitForChild("DebugAction")
local TweenService = game:GetService("TweenService")

local EnemiesFolder = workspace:WaitForChild("Enemies")

local battles = {} -- [player] = { enemy = Model, type = string, def = table, hp = number, busy = bool, turn = number, charged = bool }
local cooldown = {} -- [player] = os.clock() まではエンカウントしない
local noticeCooldown = {} -- [player] = os.clock() まではボスの「ちかづけない」を出さない

local questIndexById = {}
for i, q in ipairs(Config.Quests) do
	questIndexById[q.Id] = i
end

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
	player:SetAttribute("Weapon", "") -- 装備中のアイテムId
	player:SetAttribute("Shield", "")
	player:SetAttribute("EquipAtk", 0)
	player:SetAttribute("EquipDef", 0)
	player:SetAttribute("QuestIndex", 1) -- いま取り組んでいるクエスト（#Quests+1 なら全部完了）
	player:SetAttribute("QuestState", "none") -- none: 未受注 / active: 進行中 / ready: 報告待ち
	player:SetAttribute("QuestCount", 0)
	player:SetAttribute("Kills", 0) -- 倒した敵の数（エンディングで表示）
	player:SetAttribute("Cleared", false) -- エンディングを見たか
	player:SetAttribute("InEnding", false)
	player:SetAttribute("Downed", false) -- 全滅して復活を待っている間 true
	player:SetAttribute("DebugSession", false) -- デバッグ用のフェーズに飛んだら true（保存しない）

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
	if ls then
		ls.G.Value = amount
	end
end

local itemsById = {}
for _, item in ipairs(Config.ShopItems) do
	itemsById[item.Id] = item
end

---------------------------------------------------------------- セーブ・ロード
local questStates = { none = true, active = true, ready = true }

-- 保存データをプレイヤーに反映する。おかしな値は無視するか範囲内に収める
local function applySaveData(player, data)
	if typeof(data) ~= "table" then
		return
	end
	local function num(v, lo, hi)
		if typeof(v) ~= "number" or v ~= v then
			return nil
		end
		return math.clamp(math.floor(v), lo, hi)
	end
	local level = num(data.Level, 1, 999) or 1
	player:SetAttribute("Level", level)
	player:SetAttribute("Exp", num(data.Exp, 0, Config.ExpToNext(level) - 1) or 0)
	player:SetAttribute("NextExp", Config.ExpToNext(level))
	-- ステータスはレベルから計算しなおす（保存しない）
	for stat, base in pairs(Config.Base) do
		player:SetAttribute(stat, base + (Config.Growth[stat] or 0) * (level - 1))
	end
	player:SetAttribute("HP", player:GetAttribute("MaxHP"))
	player:SetAttribute("MP", player:GetAttribute("MaxMP"))
	setGold(player, num(data.Gold, 0, 1e9) or 0)
	player:SetAttribute("Herbs", num(data.Herbs, 0, Config.MaxHerbs) or 0)
	-- 装備はIdから攻撃力・防御力を復元する
	local weapon = itemsById[data.Weapon]
	if weapon and weapon.Kind == "weapon" then
		player:SetAttribute("Weapon", weapon.Id)
		player:SetAttribute("EquipAtk", weapon.Atk)
	end
	local shield = itemsById[data.Shield]
	if shield and shield.Kind == "shield" then
		player:SetAttribute("Shield", shield.Id)
		player:SetAttribute("EquipDef", shield.Def)
	end
	local qi = num(data.QuestIndex, 1, #Config.Quests + 1) or 1
	player:SetAttribute("QuestIndex", qi)
	local qs = questStates[data.QuestState] and data.QuestState or "none"
	if qi > #Config.Quests then
		qs = "none"
	end
	player:SetAttribute("QuestState", qs)
	local q = Config.Quests[qi]
	player:SetAttribute("QuestCount", q and (num(data.QuestCount, 0, q.Count) or 0) or 0)
	player:SetAttribute("Kills", num(data.Kills, 0, 1e9) or 0)
	player:SetAttribute("Cleared", data.Cleared == true)
	syncLeaderstats(player)
end

local function loadPlayer(player)
	local ok, data = SaveService.Load(player.UserId)
	if not player.Parent then
		return
	end
	if not ok then
		-- 読めなかったときは保存もしない（空のデータで上書きしないため）
		warn(("[RPG] %s のデータを読めませんでした: %s"):format(player.Name, tostring(data)))
		Notice:FireClient(
			player,
			"セーブデータを読み込めませんでした。\nこのまま遊ぶと記録は残りません。"
		)
		return
	end
	if data then
		applySaveData(player, data)
	end
	player:SetAttribute("DataLoaded", true)
end

local function savePlayer(player)
	if not player:GetAttribute("DataLoaded") then
		return false
	end
	if player:GetAttribute("DebugSession") then
		return false
	end -- デバッグ中の状態でセーブデータを上書きしない
	local ok, err = SaveService.Save(player.UserId, SaveService.Snapshot(player))
	if ok then
		player:SetAttribute("LastSaved", os.time())
	else
		warn(("[RPG] %s のデータを保存できませんでした: %s"):format(player.Name, tostring(err)))
	end
	return ok
end

local function totalAtk(player)
	return player:GetAttribute("Atk") + player:GetAttribute("EquipAtk")
end

local function totalDef(player)
	return player:GetAttribute("Def") + player:GetAttribute("EquipDef")
end

-- 戦闘メッセージの1行。文字列か、演出（fx）とその時点の数値（st）付きの表
type LogLine = string | { text: string, fx: any?, st: any? }

local function addExp(player, amount, log: { LogLine })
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
		table.insert(log, ("レベルが %d に上がった！"):format(level))
	end
	player:SetAttribute("Level", level)
	player:SetAttribute("Exp", exp)
	player:SetAttribute("NextExp", Config.ExpToNext(level))
	syncLeaderstats(player)
end

---------------------------------------------------------------- 敵の表示切り替え
-- 消す前の見た目を覚えておく（復活するときに戻すため）。一度だけ記録する
local function recordOriginals(enemy)
	for _, d in ipairs(enemy:GetDescendants()) do
		if d:IsA("BasePart") and d:GetAttribute("OrigTransparency") == nil then
			d:SetAttribute("OrigTransparency", d.Transparency)
			d:SetAttribute("OrigCollide", d.CanCollide)
		end
	end
end

local function setEnemyVisible(enemy, visible)
	recordOriginals(enemy)
	for _, d in ipairs(enemy:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Transparency = visible and d:GetAttribute("OrigTransparency") or 1
			d.CanCollide = visible and d:GetAttribute("OrigCollide") or false
		elseif d:IsA("BillboardGui") then
			d.Enabled = visible
		end
	end
end

-- ボスの最期：粒子を噴き出しながら傾いて沈み、透けて消える
local function collapseBoss(enemy, duration)
	recordOriginals(enemy)
	local origin = enemy:GetPivot()
	local body = enemy.PrimaryPart
	for _, d in ipairs(enemy:GetDescendants()) do
		if d:IsA("BillboardGui") then
			d.Enabled = false
		end
	end
	local att = Instance.new("Attachment")
	att.Parent = body
	local burst = Instance.new("ParticleEmitter")
	burst.Color = ColorSequence.new(Color3.fromRGB(255, 220, 120), Color3.fromRGB(140, 60, 220))
	burst.LightEmission = 1
	burst.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.5), NumberSequenceKeypoint.new(1, 0) })
	burst.Lifetime = NumberRange.new(1, 2)
	burst.Speed = NumberRange.new(10, 25)
	burst.SpreadAngle = Vector2.new(180, 180)
	burst.Rate = 0
	burst.Parent = att
	burst:Emit(80)

	local alpha = Instance.new("NumberValue")
	alpha.Changed:Connect(function(a)
		enemy:PivotTo(origin * CFrame.new(0, -a * 4, 0) * CFrame.Angles(0, 0, math.rad(a * 20)))
		for _, d in ipairs(enemy:GetDescendants()) do
			if d:IsA("BasePart") then
				local o = d:GetAttribute("OrigTransparency")
				d.Transparency = o + (1 - o) * a
			end
		end
	end)
	local tween = TweenService:Create(
		alpha,
		TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
		{ Value = 1 }
	)
	tween:Play()
	tween.Completed:Wait()
	setEnemyVisible(enemy, false)
	enemy:PivotTo(origin) -- 見えないうちに元の位置へ戻しておく（復活時はそのまま表示すればよい）
	alpha:Destroy()
	task.delay(3, function()
		att:Destroy()
	end)
end

-- logCount: 戦闘の最後に流れるメッセージの行数。ボスはその表示が終わってから消え始める
local function defeatEnemy(enemy, def, logCount)
	enemy:SetAttribute("Defeated", true)
	local extra = 0
	if def.Boss then
		local waitTime = (logCount or 0) * Config.MessageDelay + 1
		extra = waitTime + 2.5
		task.delay(waitTime, collapseBoss, enemy, 2.5)
	else
		setEnemyVisible(enemy, false)
	end
	task.delay((def.RespawnTime or Config.RespawnTime) + extra, function()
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

-- 戦闘メッセージの各行に「その行を表示する時点の数値」を付ける。
-- クライアントは1行ずつ時間をかけて表示するので、HUD は属性ではなくこの数値に合わせて更新する
-- （そうしないと、メッセージより先に HP やお金の表示が変わってしまう）
local function snapshot(player)
	local st = {}
	for _, k in ipairs({ "HP", "MaxHP", "MP", "MaxMP", "Exp", "NextExp", "Level", "Gold", "Herbs" }) do
		st[k] = player:GetAttribute(k)
	end
	return st
end

-- まだ数値が付いていない行に、いまの数値を付ける。ステータスを変えたら、その行を足した直後に呼ぶ
local function stamp(log, player)
	local st = snapshot(player)
	for i, line in ipairs(log) do
		if typeof(line) == "string" then
			log[i] = { text = line, st = st }
		elseif not line.st then
			line.st = st
		end
	end
end

local function endBattle(player, result, log)
	local bt = battles[player]
	if not bt then
		return
	end
	battles[player] = nil
	cooldown[player] = os.clock() + Config.BattleCooldown
	player:SetAttribute("InBattle", false)
	if result ~= "lose" then
		setFrozen(player, false)
	end

	if result == "win" then
		defeatEnemy(bt.enemy, bt.def, #log)
	else
		bt.enemy:SetAttribute("Busy", false)
	end

	if result == "lose" then
		-- 全滅：お金は半分、経験値はそのまま。
		-- 復活（全回復してスポーン地点へ戻す）は、メッセージが流れ終わって画面が暗くなってから行う
		local gold = player:GetAttribute("Gold")
		if gold > 0 then
			setGold(player, math.floor(gold / 2))
			table.insert(log, "お金が半分になってしまった……")
		end
		table.insert(log, "目の前が真っ暗になった……")
		player:SetAttribute("Downed", true)
		local wait = #log * Config.MessageDelay + Config.ReviveDelay
		cooldown[player] = os.clock() + wait + Config.BattleCooldown
		task.delay(wait, function()
			-- 待っている間にデバッグでフェーズを切り替えたら（Downed が false に戻されていたら）何もしない
			if not player.Parent or not player:GetAttribute("Downed") then
				return
			end
			player:SetAttribute("HP", player:GetAttribute("MaxHP"))
			player:SetAttribute("MP", player:GetAttribute("MaxMP"))
			local spawn = workspace:FindFirstChildOfClass("SpawnLocation")
			local char = player.Character
			if spawn and char then
				char:PivotTo(spawn.CFrame + Vector3.new(0, 4, 0))
			end
			setFrozen(player, false)
			player:SetAttribute("Downed", false)
		end)
	end

	stamp(log, player)
	if player.Parent then
		BattleEnd:FireClient(player, { result = result, log = log })
	end
end

-- そのクエストを受注済み（または完了済み）か
local function questUnlocked(player, questId)
	local idx = questIndexById[questId]
	if not idx then
		return true
	end
	local cur = player:GetAttribute("QuestIndex")
	return cur > idx or (cur == idx and player:GetAttribute("QuestState") ~= "none")
end

local function startBattle(player, enemy)
	local enemyType = enemy:GetAttribute("EnemyType")
	local def = Config.Enemies[enemyType]
	if not def then
		return
	end
	if def.RequiresQuest and not questUnlocked(player, def.RequiresQuest) then
		if (noticeCooldown[player] or 0) < os.clock() then
			noticeCooldown[player] = os.clock() + 4
			Notice:FireClient(
				player,
				"ただならぬ気配を感じる……\n今は近づかないほうがよさそうだ。"
			)
		end
		return
	end
	enemy:SetAttribute("Busy", true)
	player:SetAttribute("InBattle", true)
	battles[player] =
		{ enemy = enemy, type = enemyType, def = def, hp = def.MaxHP, busy = false, turn = 0, charged = false }
	setFrozen(player, true)
	BattleStart:FireClient(player, {
		name = def.DisplayName,
		hp = def.MaxHP,
		maxHP = def.MaxHP,
		boss = def.Boss == true,
		noRun = def.NoRun == true,
		st = snapshot(player),
	})
end

local function onEnemyTouched(enemy, hit)
	local char = hit:FindFirstAncestorOfClass("Model")
	local player = char and Players:GetPlayerFromCharacter(char)
	if not player then
		return
	end
	if battles[player] or player:GetAttribute("InEnding") or player:GetAttribute("Downed") then
		return
	end
	if enemy:GetAttribute("Busy") or enemy:GetAttribute("Defeated") then
		return
	end
	if (cooldown[player] or 0) > os.clock() then
		return
	end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then
		return
	end
	startBattle(player, enemy)
end

local function hookEnemy(enemy)
	if not enemy:IsA("Model") then
		return
	end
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
	stamp(log, player)
	BattleUpdate:FireClient(player, { log = log, enemyHP = math.max(bt.hp, 0), enemyMaxHP = bt.def.MaxHP })
end

BattleCommand.OnServerEvent:Connect(function(player, cmd)
	local bt = battles[player]
	if not bt or bt.busy or typeof(cmd) ~= "string" then
		return
	end
	bt.busy = true

	local def = bt.def
	local name = player.DisplayName
	local log: { LogLine } = {}
	local defending = false

	if cmd == "attack" then
		local dmg = roll(totalAtk(player) - def.Def / 2)
		bt.hp -= dmg
		-- ログの行は文字列か { text, fx }。fx はその行を表示するときにクライアントが出す演出
		table.insert(log, {
			text = ("%sの攻撃！ %sに %d のダメージ！"):format(name, def.DisplayName, dmg),
			fx = { kind = "hitEnemy", amount = dmg, hp = math.max(bt.hp, 0) },
		})
	elseif cmd == "fire" then
		local mp = player:GetAttribute("MP")
		if mp < Config.FireCost then
			-- MP不足はターンを消費しない
			sendUpdate(player, bt, { "MPが足りない！" })
			bt.busy = false
			return
		end
		player:SetAttribute("MP", mp - Config.FireCost)
		local dmg = roll(6 + player:GetAttribute("Level") * 3) -- 魔法は防御無視
		bt.hp -= dmg
		table.insert(log, {
			text = ("%sはファイアを唱えた！ %sに %d のダメージ！"):format(name, def.DisplayName, dmg),
			fx = { kind = "fire", amount = dmg, hp = math.max(bt.hp, 0) },
		})
	elseif cmd == "herb" then
		local herbs = player:GetAttribute("Herbs")
		if herbs <= 0 then
			sendUpdate(player, bt, { "薬草を持っていない！" })
			bt.busy = false
			return
		end
		player:SetAttribute("Herbs", herbs - 1)
		local before = player:GetAttribute("HP")
		local after = math.min(player:GetAttribute("MaxHP"), before + Config.HerbHeal)
		player:SetAttribute("HP", after)
		table.insert(log, {
			text = ("%sは薬草を使った！ HPが %d 回復した！"):format(name, after - before),
			fx = { kind = "heal", amount = after - before },
		})
	elseif cmd == "defend" then
		defending = true
		table.insert(log, ("%sは身を守っている。"):format(name))
	elseif cmd == "run" then
		if def.NoRun then
			-- ボスからは逃げられない（ターンは消費しない）
			sendUpdate(player, bt, { "ボスからは逃げられない！" })
			bt.busy = false
			return
		end
		if math.random() < Config.RunChance then
			endBattle(player, "run", { ("%sは逃げ出した！"):format(name), "うまく逃げきれた！" })
			return
		end
		table.insert(log, "しかし回り込まれてしまった！")
	else
		bt.busy = false
		return
	end

	stamp(log, player) -- ここまでの行は、プレイヤーの行動の結果の数値

	-- 敵を倒した？
	if bt.hp <= 0 then
		if def.Boss then
			table.insert(log, {
				text = ("%sは崩れ落ちた……！"):format(def.DisplayName),
				fx = { kind = "defeat", boss = true },
			})
		else
			table.insert(log, { text = ("%sを倒した！"):format(def.DisplayName), fx = { kind = "defeat" } })
		end
		stamp(log, player) -- 経験値やお金が増える前の数値
		-- 「けいけんち」の行では経験値のバーだけ進める（レベルが上がる場合は満タンで止める）。
		-- HP の全回復やレベルの表示は「レベルが あがった」の行で変わる
		local st = snapshot(player)
		st.Exp = math.min(st.Exp + def.Exp, st.NextExp)
		table.insert(log, { text = ("経験値を %d 獲得！"):format(def.Exp), st = st })
		if def.Gold and def.Gold > 0 then
			setGold(player, player:GetAttribute("Gold") + def.Gold)
			local st2 = table.clone(st)
			st2.Gold = player:GetAttribute("Gold")
			table.insert(log, { text = ("%d ゴールドを手に入れた！"):format(def.Gold), st = st2 })
		end
		addExp(player, def.Exp, log) -- レベルアップの行は、あとで上がった後の数値が付く
		player:SetAttribute("Kills", player:GetAttribute("Kills") + 1)
		-- クエストの進行
		local q = Config.Quests[player:GetAttribute("QuestIndex")]
		if q and player:GetAttribute("QuestState") == "active" and q.Target == bt.type then
			local count = math.min(q.Count, player:GetAttribute("QuestCount") + 1)
			player:SetAttribute("QuestCount", count)
			if count >= q.Count then
				player:SetAttribute("QuestState", "ready")
				table.insert(log, ("クエスト「%s」達成！ 村長に報告しよう。"):format(q.Title))
			end
		end
		sendUpdate(player, bt, {})
		endBattle(player, "win", log)
		return
	end

	-- 敵のターン
	bt.turn += 1
	local hp = player:GetAttribute("HP")
	if def.ChargeEvery and not bt.charged and bt.turn % def.ChargeEvery == 0 then
		-- ちからを ためる（このターンは攻撃しない）。次のターンに強攻撃
		bt.charged = true
		table.insert(
			log,
			{ text = ("%sは力をためている……！"):format(def.DisplayName), fx = { kind = "charge" } }
		)
		stamp(log, player)
	else
		local power = 1
		if bt.charged then
			bt.charged = false
			power = def.ChargePower or 2
			table.insert(log, ("%sの痛恨の一撃！"):format(def.DisplayName))
			stamp(log, player) -- ダメージを受ける前の数値
		end
		local dmg = roll(def.Atk * power - totalDef(player) / 2)
		if defending then
			dmg = math.max(1, math.floor(dmg / 2))
		end
		hp = math.max(0, hp - dmg)
		player:SetAttribute("HP", hp)
		table.insert(log, {
			text = ("%sの攻撃！ %sは %d のダメージを受けた！"):format(def.DisplayName, name, dmg),
			fx = { kind = "hitPlayer", amount = dmg, heavy = power > 1 },
		})
	end

	if hp <= 0 then
		table.insert(log, ("%sは力尽きた……"):format(name))
		stamp(log, player) -- お金が減る前の数値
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
	if battles[player] then
		return
	end
	ShopOpen:FireClient(player, shopList())
end)

ShopBuy.OnServerEvent:Connect(function(player, itemId)
	if battles[player] or typeof(itemId) ~= "string" then
		return
	end
	local item = itemsById[itemId]
	if not item then
		return
	end
	if not isNear(player, shopkeeper) then
		Notice:FireClient(player, "店から離れすぎている。")
		return
	end
	local gold = player:GetAttribute("Gold")

	if item.Kind == "herb" and player:GetAttribute("Herbs") >= Config.MaxHerbs then
		Notice:FireClient(player, ("薬草は %d 個までしか持てない。"):format(Config.MaxHerbs))
		return
	end
	if
		item.Kind == "weapon" and player:GetAttribute("Weapon") == item.Id
		or item.Kind == "shield" and player:GetAttribute("Shield") == item.Id
	then
		Notice:FireClient(player, ("%sはもう装備している。"):format(item.Name))
		return
	end
	if gold < item.Price then
		Notice:FireClient(player, "お金が足りない！")
		return
	end

	setGold(player, gold - item.Price)
	if item.Kind == "herb" then
		player:SetAttribute("Herbs", player:GetAttribute("Herbs") + 1)
		Notice:FireClient(player, "薬草を買った。")
	elseif item.Kind == "weapon" then
		player:SetAttribute("Weapon", item.Id)
		player:SetAttribute("EquipAtk", item.Atk)
		Notice:FireClient(player, ("%sを装備した！"):format(item.Name))
	elseif item.Kind == "shield" then
		player:SetAttribute("Shield", item.Id)
		player:SetAttribute("EquipDef", item.Def)
		Notice:FireClient(player, ("%sを装備した！"):format(item.Name))
	end
end)

innkeeper.PrimaryPart:WaitForChild("Prompt").Triggered:Connect(function(player)
	if battles[player] then
		return
	end
	if
		player:GetAttribute("HP") >= player:GetAttribute("MaxHP")
		and player:GetAttribute("MP") >= player:GetAttribute("MaxMP")
	then
		Notice:FireClient(player, "今は疲れていないようだ。")
		return
	end
	local gold = player:GetAttribute("Gold")
	if gold < Config.InnPrice then
		Notice:FireClient(
			player,
			("一晩 %d ゴールドです。\nお金が足りないようですね。"):format(Config.InnPrice)
		)
		return
	end
	setGold(player, gold - Config.InnPrice)
	player:SetAttribute("HP", player:GetAttribute("MaxHP"))
	player:SetAttribute("MP", player:GetAttribute("MaxMP"))
	Notice:FireClient(player, "おやすみなさい……\nHPとMPが全回復した！")
end)

---------------------------------------------------------------- むらおさ（クエスト）
local elder = Village:WaitForChild("Elder")

-- エンディングを始める。プレイヤーは「つづける」が押されるまで動けない
local function startEnding(player)
	player:SetAttribute("Cleared", true)
	player:SetAttribute("InEnding", true)
	setFrozen(player, true)
	Ending:FireClient(player, {
		level = player:GetAttribute("Level"),
		kills = player:GetAttribute("Kills"),
		gold = player:GetAttribute("Gold"),
	})
	-- 押されないまま放置されても、いずれ動けるようにする
	task.delay(Config.Ending.StartDelay + Config.Ending.Timeout, function()
		if player.Parent and player:GetAttribute("InEnding") then
			player:SetAttribute("InEnding", false)
			setFrozen(player, false)
		end
	end)
end

EndingDone.OnServerEvent:Connect(function(player)
	if player:GetAttribute("InEnding") then
		player:SetAttribute("InEnding", false)
		setFrozen(player, false)
	end
end)

local function talkToElder(player)
	if battles[player] or player:GetAttribute("InEnding") then
		return
	end
	local idx = player:GetAttribute("QuestIndex")
	local q = Config.Quests[idx]
	if not q then
		Notice:FireClient(player, Config.QuestAllDone)
		return
	end
	local state = player:GetAttribute("QuestState")
	if state == "none" then
		player:SetAttribute("QuestCount", 0)
		player:SetAttribute("QuestState", "active")
		Notice:FireClient(player, q.Offer .. ("\n\nクエスト「%s」を受けた！"):format(q.Title))
	elseif state == "active" then
		Notice:FireClient(
			player,
			q.Progress .. ("\n（%s　%d/%d）"):format(q.Title, player:GetAttribute("QuestCount"), q.Count)
		)
	elseif state == "ready" then
		local msg = { q.Done }
		if q.RewardGold > 0 then
			setGold(player, player:GetAttribute("Gold") + q.RewardGold)
			table.insert(msg, ("%d ゴールドをもらった！"):format(q.RewardGold))
		end
		if q.RewardExp > 0 then
			table.insert(msg, ("経験値を %d もらった！"):format(q.RewardExp))
			addExp(player, q.RewardExp, msg)
		end
		player:SetAttribute("QuestIndex", idx + 1)
		player:SetAttribute("QuestState", "none")
		player:SetAttribute("QuestCount", 0)
		if Config.Quests[idx + 1] then
			table.insert(msg, "（もう一度話しかけてみよう）")
		end
		Notice:FireClient(player, table.concat(msg, "\n"))
		-- 最後のクエストを初めて報告したらエンディング
		if not Config.Quests[idx + 1] and not player:GetAttribute("Cleared") then
			startEnding(player)
		end
	end
end
elder.PrimaryPart:WaitForChild("Prompt").Triggered:Connect(talkToElder)

---------------------------------------------------------------- デバッグ：シナリオのフェーズ（Studio のみ）
-- Config.Debug.Phases のどれかの状態にして、その位置へ移す。公開したゲームでは使えない
local debugEnabled = game:GetService("RunService"):IsStudio() and Config.Debug ~= nil and Config.Debug.Enabled == true
RPG:SetAttribute("DebugEnabled", debugEnabled) -- クライアントはこれを見てボタンを出す
local phasesById = {}
for _, ph in ipairs(Config.Debug and Config.Debug.Phases or {}) do
	phasesById[ph.Id] = ph
end

local function applyPhase(player, phaseId)
	local ph = phasesById[phaseId]
	if not ph then
		return false
	end
	-- 戦闘中・エンディング中・全滅の復活待ちを片づける
	if battles[player] then
		endBattle(player, "run", { "（デバッグ）フェーズを切り替えた。" })
	end
	player:SetAttribute("InEnding", false)
	player:SetAttribute("Downed", false)
	-- 装備はいったん外す（applySaveData は正しい Id のときだけ装備するため）
	player:SetAttribute("Weapon", "")
	player:SetAttribute("EquipAtk", 0)
	player:SetAttribute("Shield", "")
	player:SetAttribute("EquipDef", 0)
	applySaveData(player, {
		Level = ph.Level,
		Exp = 0,
		Gold = ph.Gold,
		Herbs = ph.Herbs,
		Weapon = ph.Weapon,
		Shield = ph.Shield,
		QuestIndex = ph.Quest and questIndexById[ph.Quest] or (#Config.Quests + 1),
		QuestState = ph.QuestState or "none",
		QuestCount = ph.QuestCount or 0,
		Kills = ph.Kills or 0,
		Cleared = ph.Cleared == true,
	})
	player:SetAttribute("DebugSession", true)
	player:SetAttribute("DebugPhase", ph.Id)
	if ph.ResetBoss then
		local king = EnemiesFolder:FindFirstChild("GoblinKing")
		if king then
			setEnemyVisible(king, true)
			king:SetAttribute("Defeated", false)
			king:SetAttribute("Busy", false)
		end
	end
	cooldown[player] = os.clock() + Config.BattleCooldown -- 飛んだ先ですぐ戦闘にならないように
	local char = player.Character or player.CharacterAdded:Wait()
	local root = char:WaitForChild("HumanoidRootPart", 5)
	if root then
		root.Anchored = false
		char:PivotTo(CFrame.new(ph.Position))
	end
	Notice:FireClient(
		player,
		("（デバッグ）\n「%s」から始めます。\nこの間はセーブされません。"):format(ph.Name)
	)
	return true
end

-- テスト用のステータス操作。戦闘中は使えない（戦闘画面の表示とずれるため）
local function applyDebugAction(player, actionId)
	if battles[player] then
		return false
	end
	local msg
	if actionId == "boost" then
		for k, v in pairs(Config.Debug.Boost) do
			player:SetAttribute(k, v)
		end
		player:SetAttribute("HP", player:GetAttribute("MaxHP"))
		player:SetAttribute("MP", player:GetAttribute("MaxMP"))
		local b = Config.Debug.Boost
		msg = ("最強になった！\nHP %d・MP %d・攻撃 %d・防御 %d"):format(b.MaxHP, b.MaxMP, b.Atk, b.Def)
	elseif actionId == "heal" then
		player:SetAttribute("HP", player:GetAttribute("MaxHP"))
		player:SetAttribute("MP", player:GetAttribute("MaxMP"))
		msg = "HPとMPが全回復した！"
	elseif actionId == "levelUp" then
		local lines = {}
		addExp(player, Config.ExpToNext(player:GetAttribute("Level")) - player:GetAttribute("Exp"), lines)
		msg = table.concat(lines, "\n")
	elseif actionId == "rich" then
		setGold(player, player:GetAttribute("Gold") + 1000)
		player:SetAttribute("Herbs", Config.MaxHerbs)
		msg = ("お金を1000G、薬草を %d 個もらった！"):format(Config.MaxHerbs)
	else
		return false
	end
	player:SetAttribute("DebugSession", true)
	Notice:FireClient(player, "（デバッグ）\n" .. msg .. "\nこの間はセーブされません。")
	return true
end

DebugAction.OnServerEvent:Connect(function(player, actionId)
	if not RPG:GetAttribute("DebugEnabled") or typeof(actionId) ~= "string" then
		return
	end
	applyDebugAction(player, actionId)
end)

DebugJump.OnServerEvent:Connect(function(player, phaseId)
	-- 公開したゲームでは無視する（属性はサーバーしか変えられない）
	if not RPG:GetAttribute("DebugEnabled") or typeof(phaseId) ~= "string" then
		return
	end
	applyPhase(player, phaseId)
end)

---------------------------------------------------------------- 接続・切断・自然回復
local function onPlayerAdded(player)
	setupPlayer(player)
	task.spawn(function()
		loadPlayer(player)
		-- Config.Debug.StartPhase が書いてあれば、そのフェーズから始める
		if debugEnabled and Config.Debug.StartPhase and player.Parent then
			applyPhase(player, Config.Debug.StartPhase)
		end
	end)
	player.CharacterAdded:Connect(function()
		-- 戦闘中にリセットしたら戦闘は終了扱い
		if battles[player] then
			endBattle(player, "run", { "戦闘が中断された。" })
		end
	end)
end
Players.PlayerAdded:Connect(onPlayerAdded)
for _, p in ipairs(Players:GetPlayers()) do
	if p:GetAttribute("Level") == nil then
		onPlayerAdded(p)
	end
end

Players.PlayerRemoving:Connect(function(player)
	local bt = battles[player]
	if bt then
		bt.enemy:SetAttribute("Busy", false)
	end
	battles[player] = nil
	cooldown[player] = nil
	noticeCooldown[player] = nil
	savePlayer(player)
end)

-- 定期保存
task.spawn(function()
	while true do
		task.wait(Config.AutoSaveInterval)
		for _, p in ipairs(Players:GetPlayers()) do
			task.spawn(savePlayer, p)
		end
	end
end)

-- サーバー終了時に全員分を保存する（終わるまで待つ）
game:BindToClose(function()
	local pending = 0
	for _, p in ipairs(Players:GetPlayers()) do
		pending += 1
		task.spawn(function()
			savePlayer(p)
			pending -= 1
		end)
	end
	local t = os.clock()
	while pending > 0 and os.clock() - t < 25 do
		task.wait(0.1)
	end
end)

---------------------------------------------------------------- テスト用フック（Studio のみ）
-- 検証スクリプトから ServerStorage.RPGTest:Invoke(action, player, ...) で呼ぶ
if game:GetService("RunService"):IsStudio() then
	local hook = Instance.new("BindableFunction")
	hook.Name = "RPGTest"
	hook.OnInvoke = function(action, player, arg)
		if action == "talk" then
			talkToElder(player)
		elseif action == "battle" then
			local enemy = EnemiesFolder:FindFirstChild(arg)
			if enemy and not battles[player] then
				cooldown[player] = 0
				enemy:SetAttribute("Busy", false)
				enemy:SetAttribute("Defeated", false)
				startBattle(player, enemy)
			end
		elseif action == "state" then
			local bt = battles[player]
			return bt and { hp = bt.hp, turn = bt.turn, charged = bt.charged, type = bt.type } or nil
		elseif action == "setEnemyHP" then
			if battles[player] then
				battles[player].hp = arg
			end
		elseif action == "save" then
			return savePlayer(player)
		elseif action == "reload" then
			-- 初期状態に戻してから読み込みなおす
			local ls = player:FindFirstChild("leaderstats")
			if ls then
				ls:Destroy()
			end
			setupPlayer(player)
			setFrozen(player, false) -- エンディング中に呼ばれても動けるように戻す
			loadPlayer(player)
		elseif action == "wipe" then
			return SaveService.Wipe(player.UserId)
		elseif action == "saveMode" then
			return SaveService.Mode
		elseif action == "phase" then
			return applyPhase(player, arg)
		elseif action == "debugAction" then
			return applyDebugAction(player, arg)
		elseif action == "resetBoss" then
			-- 倒されたボスをすぐ復活させる（検証の順番に左右されないように）
			local king = EnemiesFolder:FindFirstChild("GoblinKing")
			if king then
				setEnemyVisible(king, true)
				king:SetAttribute("Defeated", false)
				king:SetAttribute("Busy", false)
			end
		elseif action == "endBattle" then
			if battles[player] then
				endBattle(player, "run", { "（テスト）戦闘を終えた。" })
			end
		end
		return true
	end
	hook.Parent = game:GetService("ServerStorage")
end

task.spawn(function()
	while true do
		task.wait(Config.RegenInterval)
		for _, p in ipairs(Players:GetPlayers()) do
			if not battles[p] and not p:GetAttribute("Downed") and p:GetAttribute("MaxHP") then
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
