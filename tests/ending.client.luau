-- タスク6の検証・後半（Client で実行）。エンディングの「つづける」が出るまで待って画面を調べる。
-- 終わったら user_mouse_input で LocalPlayer.PlayerGui.Ending.Body.Continue をクリックし、
-- Server で InEnding=false・HumanoidRootPart.Anchored=false になったことを確かめる
local GuiService = game:GetService("GuiService")
local pg = game.Players.LocalPlayer.PlayerGui
local res = {}
local function check(id, cond, info)
	table.insert(res, (cond and "PASS " or "FAIL ") .. id .. (info and (" " .. info) or ""))
end
check("E1 boss defeat fx played", (pg.RPG:GetAttribute("Fx_bossDefeat") or 0) >= 1)
check("E2 boss cinematic played", (pg.RPG:GetAttribute("Fx_bossCinematic") or 0) >= 1)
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
	return table.concat(res, "\n")
end
task.wait(1.2)
-- IgnoreGuiInset の ScreenGui は原点がずれるので、ScreenGui の位置を基準に測る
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
	joined:find("倒れ", 1, true)
		and joined:find("倒した魔物", 1, true)
		and joined:find("おしまい", 1, true)
		and texts[#texts] == "続ける",
	joined
)
check("E5 text fits", #bad == 0, table.concat(bad, " / "))
check("E5 inside screen", #outside == 0, table.concat(outside, " / "))
check("E5 button >= 44px", eg.Body.Continue.AbsoluteSize.Y >= 44)
check("E4 main gui hidden, touch off", pg.RPG.Enabled == false and GuiService.TouchControlsEnabled == false)
return table.concat(res, "\n")
