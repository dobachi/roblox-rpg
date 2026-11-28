-- シナリオ検証をまとめて流す（Studio のテストプレイ中に Server で実行）。
--   return require(game.ServerStorage.ScenarioTests.RunAll)()            … 全部
--   return require(game.ServerStorage.ScenarioTests.RunAll)({ "Save" })  … 指定したものだけ
-- 結果は「n 項目中 FAIL m」と、FAIL の行の一覧（全行は出力ウィンドウ）
local Harness = require(script.Parent.Harness)

local ORDER = { "Save", "Town", "Wander", "BattleTiming", "Layout", "DebugPhases", "QuestBoss", "Ending", "Events" }

return function(names)
	names = names or ORDER
	local total, fails, lines = 0, {}, {}
	local started = os.clock()
	for _, name in ipairs(names) do
		local suite = script.Parent:FindFirstChild(name)
		local H = Harness.new(name)
		-- 前の検証の影響を受けないように、毎回はじめの状態に戻す
		H.reset()
		H.resetBoss()
		local ok, err = pcall(require(suite), H)
		if not ok then
			H.check("(suite error)", false, tostring(err))
		end
		for _, r in ipairs(H.results) do
			total += 1
			local line = (r.ok and "PASS " or "FAIL ") .. r.text
			table.insert(lines, line)
			if not r.ok then
				table.insert(fails, line)
			end
		end
		H.reset()
	end
	for _, l in ipairs(lines) do
		print("[Scenario] " .. l)
	end
	local summary = ("%d checks, %d FAIL (%.0fs)"):format(total, #fails, os.clock() - started)
	print("[Scenario] " .. summary)
	return summary .. (#fails > 0 and ("\n" .. table.concat(fails, "\n")) or "")
end
