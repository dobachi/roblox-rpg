-- タスク7（戦闘メッセージと HUD のタイミング）の記録係（Client で実行）
-- メッセージが変わるたび・キャラの位置が大きく飛んだときに、HUD の表示（HP・EXP・お金・Lv）と暗転の状態を _G.rec に記録する。
-- 使い方: これを実行 → Server で戦闘を始める（battle_timing.server.luau）→ Client で _G.battleTimingReport() を実行して表を見る
local p = game.Players.LocalPlayer
local gui = p.PlayerGui:WaitForChild("RPG")
local hud = gui.HUD
_G.rec = {}
_G.recOn = (_G.recOn or 0) + 1
local my = _G.recOn
local function hudText()
	local hp, gold, exp, lv
	for _, d in ipairs(hud:GetChildren()) do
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
task.spawn(function()
	local msg = gui.Battle.Message:FindFirstChildOfClass("TextLabel")
	local lastMsg, lastPos = "", nil
	while _G.recOn == my do
		local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		local pos = root and root.Position
		local jumped = lastPos and pos and (pos - lastPos).Magnitude > 10
		if msg.Text ~= lastMsg or jumped then
			lastMsg = msg.Text
			local lines = string.split(msg.Text, "\n")
			local hp, gold, exp, lv = hudText()
			table.insert(_G.rec, {
				t = os.clock(),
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
-- 戦闘画面と暗転が終わるまで待ってから、記録を表にして返す
_G.battleTimingReport = function()
	local t = os.clock()
	task.wait(1)
	while (gui.Battle.Visible or gui.Blackout.Visible) and os.clock() - t < 40 do
		task.wait(0.1)
	end
	local out, t0 = {}, _G.rec[1] and _G.rec[1].t or 0
	for _, r in ipairs(_G.rec) do
		table.insert(
			out,
			("%.1fs %s | Lv%s %s | %s | %sG | black=%.2f%s"):format(
				r.t - t0,
				r.line,
				tostring(r.lv),
				tostring(r.hp),
				tostring(r.exp),
				tostring(r.gold),
				r.black,
				r.jumped and " ★位置が飛んだ" or ""
			)
		)
	end
	return table.concat(out, "\n")
end
return "recorder on"
