-- 雑魚敵のうろつき。敵ごとにループを1つ持ち、体（PrimaryPart）だけを Tween で動かす。
-- ほかの部品は体に溶接してあるので一緒に動く。戦闘中（Busy）・倒された後（Defeated）は止まる。
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("RPG"):WaitForChild("Config"))
local EnemyDefs = require(ReplicatedStorage.RPG:WaitForChild("Data"):WaitForChild("Enemies"))
local Enemies = workspace:WaitForChild("Enemies")

-- 体以外の部品を体に溶接して、体だけ Anchored にする
local function rig(enemy)
	local root = enemy.PrimaryPart
	for _, d in ipairs(enemy:GetDescendants()) do
		if d:IsA("BasePart") and d ~= root then
			local w = Instance.new("WeldConstraint")
			w.Part0 = root
			w.Part1 = d
			w.Parent = d
			d.Anchored = false
			d.Massless = true
		end
	end
	root.Anchored = true
end

local function canMove(enemy)
	return enemy.Parent ~= nil and not enemy:GetAttribute("Busy") and not enemy:GetAttribute("Defeated")
end

local function wander(enemy)
	local root = enemy.PrimaryPart
	local home = root.Position
	enemy:SetAttribute("Home", home) -- うろつきの中心（確認用）
	local rng = Random.new()
	while enemy.Parent do
		task.wait(rng:NextNumber(Config.WanderPause[1], Config.WanderPause[2]))
		if canMove(enemy) then
			-- 家（最初の位置）のまわりで、村側に入らない点を選ぶ
			local angle = rng:NextNumber(0, math.pi * 2)
			local dist = rng:NextNumber(3, Config.WanderRadius)
			local target = home + Vector3.new(math.cos(angle) * dist, 0, math.sin(angle) * dist)
			target = Vector3.new(target.X, root.Position.Y, math.min(target.Z, Config.WanderMaxZ))
			local from = root.Position
			local delta = target - from
			if delta.Magnitude > 0.5 then
				-- 進む向きに顔（-Z 面）を向けてから歩く
				local goal = CFrame.lookAt(target, target + delta.Unit)
				root.CFrame = CFrame.lookAt(from, from + delta.Unit)
				enemy:SetAttribute("Moving", true)
				local tween = TweenService:Create(
					root,
					TweenInfo.new(delta.Magnitude / Config.WanderSpeed, Enum.EasingStyle.Linear),
					{ CFrame = goal }
				)
				tween:Play()
				-- 歩いている途中で戦闘が始まったら、その場で止まる
				while tween.PlaybackState == Enum.PlaybackState.Playing do
					if not canMove(enemy) then
						tween:Cancel()
						break
					end
					task.wait(0.1)
				end
				enemy:SetAttribute("Moving", false)
			end
		end
	end
end

local function setup(enemy)
	if not enemy:IsA("Model") or not enemy.PrimaryPart then
		return
	end
	local def = EnemyDefs[enemy:GetAttribute("EnemyType")]
	if not def or def.Boss then
		return
	end
	rig(enemy)
	task.spawn(wander, enemy)
end

for _, e in ipairs(Enemies:GetChildren()) do
	setup(e)
end
Enemies.ChildAdded:Connect(setup)
