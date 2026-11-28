-- タスク7の場面づくり（Server で実行）。scene を書きかえて使う
--   "lose": HP 1・お金 100 でゴブリンと戦う。Client で BattleCommand:FireServer("defend") を1回送ると全滅する
--   "win" : HP 20・攻撃 12 でゴブリンと戦う。Client で「たたかう」を送り続けると、倒してレベルが上がる
-- 期待: lose では HP 0 の表示 → お金半分の行でお金が減る → 真っ暗になってから位置が飛ぶ
--       win では ダメージの行で HP が減る → けいけんちの行で EXP が満タン → レベルの行で Lv と HP が変わる
local scene = "lose"
local p = game.Players:GetPlayers()[1]
local t0 = os.clock()
while not p:GetAttribute("DataLoaded") and os.clock() - t0 < 15 do
	task.wait(0.2)
end
if scene == "lose" then
	p:SetAttribute("Gold", 100)
	p:SetAttribute("HP", 1)
else
	p:SetAttribute("Gold", 10)
	p:SetAttribute("Atk", 12)
	p:SetAttribute("HP", 20)
end
p.Character:PivotTo(CFrame.new(40, 4, -60))
task.wait(1)
game.ServerStorage.RPGTest:Invoke("battle", p, "Goblin")
return scene .. " battle started: " .. tostring(p:GetAttribute("InBattle"))
