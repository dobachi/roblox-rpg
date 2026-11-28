-- シナリオ検証のクライアント側の係（Studio のテストプレイでだけ、Harness がプレイヤーに配る）。
-- サーバーから TestBridge（RemoteFunction）で頼まれたことをして、結果を返す。
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GuiService = game:GetService("GuiService")

local player = Players.LocalPlayer
local bridge = ReplicatedStorage:WaitForChild("TestBridge")
local Remotes = ReplicatedStorage:WaitForChild("RPG"):WaitForChild("Remotes")
local gui = player:WaitForChild("PlayerGui"):WaitForChild("RPG")

local actions = {}

---------------------------------------------------------------- 戦闘コマンドの自動送信
-- サーバーが属性 TestCmd に入れたコマンドを、戦闘中 0.6 秒ごとに送る
local driverOn = false
function actions.driver(on)
	driverOn = on
	if on then
		task.spawn(function()
			while driverOn do
				task.wait(0.6)
				local c = player:GetAttribute("TestCmd")
				if player:GetAttribute("InBattle") and c and c ~= "" then
					Remotes.BattleCommand:FireServer(c)
				end
			end
		end)
	end
	return true
end

function actions.fire(cmd)
	Remotes.BattleCommand:FireServer(cmd)
	return true
end

function actions.buy(itemId)
	Remotes.ShopBuy:FireServer(itemId)
	task.wait(0.3)
	return true
end

-- デバッグの一覧のボタンの文字（右の「強さ」の列）
function actions.debugButtonText(actionId)
	task.wait(0.2)
	local b = gui.DebugPanel.Actions:FindFirstChild(actionId)
	return b and b.Text
end

function actions.endingDone()
	Remotes.EndingDone:FireServer()
	return true
end

function actions.fx(kind)
	return gui:GetAttribute("Fx_" .. kind) or 0
end

-- 戦闘画面と暗転が閉じるまで待つ
function actions.waitBattleClosed(timeout)
	local t = os.clock()
	task.wait(0.5)
	while (gui.Battle.Visible or gui.Blackout.Visible) and os.clock() - t < (timeout or 40) do
		task.wait(0.1)
	end
	return not gui.Battle.Visible
end

---------------------------------------------------------------- 戦闘メッセージと HUD のタイミングの記録
local rec, recOn = {}, 0
local function hudText()
	local hp, gold, exp, lv
	for _, d in ipairs(gui.HUD:GetChildren()) do
		if d:IsA("TextLabel") then
			if d.Text:find("^HP ") then
				hp = d.Text
			end
			if d.Text:find("^EXP ") then
				exp = d.Text
			end
			if d.Text:find("G ") then
				gold = d.Text:match("^(%d+)G")
			end
			if d.Text:find("Lv ") then
				lv = d.Text:match("Lv (%d+)")
			end
		end
	end
	return hp, gold, exp, lv
end
function actions.recordStart()
	rec = {}
	recOn += 1
	local my = recOn
	task.spawn(function()
		local msg = gui.Battle.Message:FindFirstChildOfClass("TextLabel")
		local lastMsg, lastPos = msg.Text, nil
		while recOn == my do
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			local pos = root and root.Position
			local jumped = lastPos and pos and (pos - lastPos).Magnitude > 10
			if msg.Text ~= lastMsg or jumped then
				lastMsg = msg.Text
				local lines = string.split(msg.Text, "\n")
				local hp, gold, exp, lv = hudText()
				table.insert(rec, {
					line = lines[#lines],
					hp = hp,
					gold = gold,
					exp = exp,
					lv = lv,
					jumped = jumped == true,
					black = gui.Blackout.Visible and gui.Blackout.BackgroundTransparency or 1,
				})
			end
			lastPos = pos
			task.wait()
		end
	end)
	return true
end
function actions.recordStop()
	recOn += 1
	return rec
end

---------------------------------------------------------------- 画面配置の判定
-- 見えているウィンドウ同士の重なり・画面外へのはみ出し・ボタンの高さ・文字のはみ出し・タッチ操作・画面の向き
function actions.layout(scene, phone)
	local area = gui.AbsoluteSize
	local out = {}
	local function check(id, cond, info)
		table.insert(
			out,
			{ ok = cond and true or false, text = ("[%s] %s%s"):format(scene, id, info and (" " .. info) or "") }
		)
	end
	local wins = {}
	for _, n in ipairs({ "HUD", "HudBar", "Quest", "Notice", "Shop", "DebugButton", "DebugPanel" }) do
		local w = gui:FindFirstChild(n)
		if w and w.Visible then
			table.insert(wins, w)
		end
	end
	local battle = gui:FindFirstChild("Battle")
	if battle and battle.Visible then
		for _, n in ipairs({ "EnemyWin", "Message", "Commands" }) do
			table.insert(wins, battle[n])
		end
	end
	local function rect(o)
		return o.AbsolutePosition - gui.AbsolutePosition, o.AbsoluteSize
	end
	for _, w in ipairs(wins) do
		local p, s = rect(w)
		check("M1 inside " .. w.Name, p.X >= -1 and p.Y >= -1 and p.X + s.X <= area.X + 1 and p.Y + s.Y <= area.Y + 1)
	end
	-- お知らせはお店の上に重ねて出すことがあるので、その組は許す。フェーズの一覧（デバッグ用）も重なってよい
	for i = 1, #wins do
		for j = i + 1, #wins do
			local a, b = wins[i], wins[j]
			local allowed = (a.Name == "Notice" and b.Name == "Shop")
				or (a.Name == "Shop" and b.Name == "Notice")
				or a.Name == "DebugPanel"
				or b.Name == "DebugPanel"
			if not allowed then
				local pa, sa = rect(a)
				local pb, sb = rect(b)
				local overlap = pa.X < pb.X + sb.X - 1
					and pb.X < pa.X + sa.X - 1
					and pa.Y < pb.Y + sb.Y - 1
					and pb.Y < pa.Y + sa.Y - 1
				check(("M1 no overlap %s-%s"):format(a.Name, b.Name), not overlap)
			end
		end
	end
	if battle and battle.Visible and phone then
		local minH = math.huge
		for _, b in ipairs(battle.Commands:GetChildren()) do
			if b:IsA("TextButton") then
				minH = math.min(minH, b.AbsoluteSize.Y)
			end
		end
		check("M2 command button height >= 40", minH >= 40, tostring(minH))
	end
	local bad = {}
	for _, w in ipairs(wins) do
		for _, d in ipairs(w:GetDescendants()) do
			if
				(d:IsA("TextLabel") or d:IsA("TextButton"))
				and d.Visible
				and d.Text ~= ""
				and not d.TextScaled
				and not d.TextFits
			then
				table.insert(bad, w.Name .. "." .. d.Text:sub(1, 24))
			end
		end
	end
	check("M3 text fits", #bad == 0, table.concat(bad, " / "))
	if battle then
		check("M4 touch controls", GuiService.TouchControlsEnabled == not battle.Visible)
	end
	check("M5 landscape", player.PlayerGui.ScreenOrientation == Enum.ScreenOrientation.LandscapeSensor)
	return out, ("%dx%d"):format(area.X, area.Y)
end

---------------------------------------------------------------- エンディング画面の判定
function actions.endingCheck()
	local pg = player.PlayerGui
	local out = {}
	local function check(id, cond, info)
		table.insert(out, { ok = cond and true or false, text = id .. (info and (" " .. info) or "") })
	end
	local t = os.clock()
	local eg
	while os.clock() - t < 45 do
		eg = pg:FindFirstChild("Ending")
		if eg and eg:GetAttribute("Ready") then
			break
		end
		task.wait(0.2)
	end
	check("E4 ending reached button", eg ~= nil and eg:GetAttribute("Ready") == true)
	if not eg then
		return out
	end
	task.wait(1.2)
	local origin, area = eg.AbsolutePosition, eg.AbsoluteSize
	local texts, bad, outside = {}, {}, {}
	for _, d in ipairs(eg.Body:GetChildren()) do
		if d:IsA("TextLabel") or d:IsA("TextButton") then
			table.insert(texts, d.Text)
			if d.Text ~= "" then
				if not d.TextFits then
					table.insert(bad, d.Text)
				end
				local p, s = d.AbsolutePosition - origin, d.AbsoluteSize
				if p.Y < 0 or p.Y + s.Y > area.Y or p.X < 0 or p.X + s.X > area.X then
					table.insert(outside, d.Text)
				end
			end
		end
	end
	local joined = table.concat(texts, "|")
	check(
		"E4 order: story → stats → おしまい → button",
		joined:find("倒れ", 1, true) ~= nil
			and joined:find("倒した魔物", 1, true) ~= nil
			and joined:find("おしまい", 1, true) ~= nil
			and texts[#texts] == "続ける"
	)
	check("E5 text fits", #bad == 0, table.concat(bad, " / "))
	check("E5 inside screen", #outside == 0, table.concat(outside, " / "))
	check("E5 button >= 44px", eg.Body.Continue.AbsoluteSize.Y >= 44)
	check(
		"E4 main gui hidden, touch off",
		pg.RPG.Enabled == false and GuiService.TouchControlsEnabled == false,
		("rpgEnabled=%s touch=%s"):format(tostring(pg.RPG.Enabled), tostring(GuiService.TouchControlsEnabled))
	)
	return out
end

-- エンディング画面が閉じて、元の画面に戻ったか（戦闘画面が閉じるのを待つこともあるので、5秒まで待つ）
function actions.endingClosed()
	local pg = player.PlayerGui
	local function closed()
		return pg:FindFirstChild("Ending") == nil and pg.RPG.Enabled == true and GuiService.TouchControlsEnabled == true
	end
	local t = os.clock()
	while not closed() and os.clock() - t < 5 do
		task.wait(0.1)
	end
	return closed()
end

bridge.OnClientInvoke = function(action, ...)
	local fn = actions[action]
	if not fn then
		error("unknown test action: " .. tostring(action))
	end
	return fn(...)
end
bridge:InvokeServer("ready") -- サーバーに「準備できた」を知らせる
