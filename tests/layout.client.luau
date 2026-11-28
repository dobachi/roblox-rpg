-- タスク5（画面レイアウト）の検証（Client で実行）。_G.layoutCheck(scene, phone) を登録して field を調べる
-- 見えているウィンドウ同士の重なり・画面外へのはみ出し・ボタンの高さ・文字のはみ出し・タッチ操作・画面の向き
_G.layoutCheck = function(scene, phone)
	local Players = game:GetService("Players")
	local GuiService = game:GetService("GuiService")
	local gui = Players.LocalPlayer.PlayerGui:WaitForChild("RPG")
	local area = gui.AbsoluteSize
	local res = { ("[%s] screen=%dx%d"):format(scene, area.X, area.Y) }
	local fails = 0
	local function check(id, cond, info)
		if not cond then
			fails += 1
		end
		table.insert(res, (cond and "PASS " or "FAIL ") .. id .. (info and (" " .. info) or ""))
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
	local names = {}
	for _, w in ipairs(wins) do
		local p, s = rect(w)
		table.insert(names, ("%s(%d,%d %dx%d)"):format(w.Name, p.X, p.Y, s.X, s.Y))
	end
	table.insert(res, "windows: " .. table.concat(names, " "))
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
				or b.Name == "DebugPanel" -- フェーズの一覧は一時的に手前に重ねて出すもの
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
		check(
			"M4 touch controls",
			GuiService.TouchControlsEnabled == not battle.Visible,
			"enabled=" .. tostring(GuiService.TouchControlsEnabled)
		)
	end
	check("M5 landscape", Players.LocalPlayer.PlayerGui.ScreenOrientation == Enum.ScreenOrientation.LandscapeSensor)
	if fails == 0 then
		return ("%s\n%s\nALL PASS (%d checks)"):format(res[1], res[2], #res - 2)
	end
	return table.concat(res, "\n")
end
return _G.layoutCheck("field+notice", _G.layoutPhone == true)
