-- Config.ExpToNext（次のレベルまでに必要な経験値）の単体テスト
return function(t)
	local Config = require(game:GetService("ReplicatedStorage").RPG.Config)
	local expect = t.expect

	-- レベル1から2に上がるには 10 必要（ゲームの最初のバランス）
	t.test("requires 10 exp at level 1", function()
		expect.equal(Config.ExpToNext(1), 10)
	end)

	-- レベルが上がるほど、次のレベルまでの経験値は増える
	t.test("grows with level", function()
		for level = 1, 30 do
			expect.truthy(Config.ExpToNext(level + 1) > Config.ExpToNext(level))
		end
	end)

	-- 経験値は整数で返る（画面に小数が出ないように）
	t.test("returns whole numbers", function()
		for level = 1, 30 do
			local v = Config.ExpToNext(level)
			expect.equal(v, math.floor(v))
		end
	end)
end
