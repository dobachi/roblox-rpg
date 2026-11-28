-- 戦闘中、サーバーが設定した属性 TestCmd のコマンドを 0.6 秒ごとに送る（5分で止まる）
local player = game.Players.LocalPlayer
local cmdEv = game.ReplicatedStorage.RPG.Remotes.BattleCommand
_G.testDriver = (_G.testDriver or 0) + 1
local my = _G.testDriver
task.spawn(function()
	local t0 = os.clock()
	while _G.testDriver == my and os.clock() - t0 < 300 do
		task.wait(0.6)
		local c = player:GetAttribute("TestCmd")
		if player:GetAttribute("InBattle") and c and c ~= "" then
			cmdEv:FireServer(c)
		end
	end
end)
return "driver started"
