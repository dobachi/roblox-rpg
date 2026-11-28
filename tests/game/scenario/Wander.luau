-- 敵のうろつき（タスク4）。20秒見て、動く・範囲内・戦闘中は止まる・ボスは動かない・部品が離れない
return function(H)
	local Config = require(game:GetService("ReplicatedStorage").RPG.Config)
	local E = workspace:WaitForChild("Enemies")
	local mobs, moved, maxDist, maxZ = {}, {}, {}, {}
	for _, e in ipairs(E:GetChildren()) do
		table.insert(mobs, e)
		moved[e] = false
		maxDist[e] = 0
		maxZ[e] = -math.huge
	end
	local frozen = E:FindFirstChild("Slime")
	frozen:SetAttribute("Busy", true)
	task.wait(0.3)
	local frozenPos = frozen.PrimaryPart.Position
	local kingPos = E.GoblinKing.PrimaryPart.Position
	local partsFollow = true
	local t = os.clock()
	while os.clock() - t < 20 do
		task.wait(0.25)
		for _, e in ipairs(mobs) do
			local p = e.PrimaryPart.Position
			local home = e:GetAttribute("Home") or p
			local d = (Vector3.new(p.X, 0, p.Z) - Vector3.new(home.X, 0, home.Z)).Magnitude
			if d > 0.5 then
				moved[e] = true
			end
			maxDist[e] = math.max(maxDist[e], d)
			maxZ[e] = math.max(maxZ[e], p.Z)
			for _, part in ipairs(e:GetDescendants()) do
				if
					part:IsA("BasePart")
					and part ~= e.PrimaryPart
					and (part.Position - p).Magnitude > (e.Name == "GoblinKing" and 24 or 8)
				then
					partsFollow = false
				end
			end
		end
	end
	local movers, inRange = 0, true
	for _, e in ipairs(mobs) do
		if e ~= frozen and e.Name ~= "GoblinKing" then
			if moved[e] then
				movers += 1
			end
			if
				not e:GetAttribute("Home")
				or maxDist[e] > Config.WanderRadius + 0.5
				or maxZ[e] > Config.WanderMaxZ + 0.5
			then
				inRange = false
			end
		end
	end
	H.check("G4-1 mobs wander", movers >= 3, movers .. "/4")
	H.check("G4-1 within radius & out of village", inRange)
	H.check("G4-2 busy enemy stays", (frozen.PrimaryPart.Position - frozenPos).Magnitude < 0.01)
	H.check("G4-2 boss stays", (E.GoblinKing.PrimaryPart.Position - kingPos).Magnitude < 0.01)
	H.check("G4-4 parts follow body (welded)", partsFollow)
	frozen:SetAttribute("Busy", false)
end
