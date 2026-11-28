-- 検証用のフック（Studio のときだけ作る）。tests/scenario の Harness から
-- ServerStorage.RPGTest:Invoke(action, player, arg) で呼ぶ
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local S = require(script.Parent)

local TestHook = {}

local actions = {}
function actions.talk(player)
	S.Story.talkToElder(player)
end
function actions.battle(player, enemyName)
	-- 条件（距離・クールダウン）を飛ばして、すぐ戦闘を始める
	local enemy = S.Enemies.find(enemyName)
	if enemy and not S.Battle.isInBattle(player) then
		S.Battle.setCooldown(player, 0)
		enemy:SetAttribute("Busy", false)
		enemy:SetAttribute("Defeated", false)
		S.Battle.start(player, enemy)
	end
end
function actions.state(player)
	return S.Battle.getState(player)
end
function actions.setEnemyHP(player, hp)
	S.Battle.setEnemyHP(player, hp)
end
function actions.endBattle(player)
	if S.Battle.isInBattle(player) then
		S.Battle.finish(player, "run", { "（テスト）戦闘を終えた。" })
	end
end
function actions.save(player)
	return S.PlayerData.save(player)
end
-- はじめの状態に戻してから読み込みなおす
function actions.reload(player)
	S.PlayerData.setup(player)
	S.PlayerData.setFrozen(player, false) -- エンディング中に呼ばれても動けるように戻す
	S.PlayerData.load(player)
end
function actions.wipe(player)
	return S.SaveService.Wipe(player.UserId)
end
function actions.saveMode()
	return S.SaveService.Mode
end
function actions.phase(player, phaseId)
	return S.Debug.applyPhase(player, phaseId)
end
function actions.debugAction(player, actionId)
	return S.Debug.applyAction(player, actionId)
end
function actions.inn(player)
	S.Town.useInn(player)
end
-- 倒されたボスをすぐ復活させる（検証の順番に左右されないように）
function actions.resetBoss()
	local king = S.Enemies.find("GoblinKing")
	if king then
		S.Enemies.revive(king)
	end
end

function TestHook.init()
	if not RunService:IsStudio() then
		return
	end
	local hook = Instance.new("BindableFunction")
	hook.Name = "RPGTest"
	hook.OnInvoke = function(action, player, arg)
		local fn = actions[action]
		if not fn then
			error("unknown test action: " .. tostring(action))
		end
		local result = fn(player, arg)
		if result == nil then
			return true
		end
		return result
	end
	hook.Parent = ServerStorage
end

return TestHook
