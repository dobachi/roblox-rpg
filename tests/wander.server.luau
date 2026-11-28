-- タスク4（敵のうろつき）の検証。20秒観察する
local Config = require(game.ReplicatedStorage.RPG.Config)
local res = {}
local function check(id, cond, info)
	table.insert(res, (cond and "PASS " or "FAIL ") .. id .. (info and (" " .. info) or ""))
end
local E = workspace:WaitForChild("Enemies")
task.wait(1)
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
local movers, info, inRange = 0, {}, true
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
	table.insert(
		info,
		("%s home=%s moved=%s max=%.1f maxZ=%.1f"):format(
			e.Name,
			tostring(e:GetAttribute("Home")),
			tostring(moved[e]),
			maxDist[e],
			maxZ[e]
		)
	)
end
check("G4-1 mobs wander", movers >= 3, movers .. "/4")
check("G4-1 within radius & out of village", inRange)
check("G4-2 busy enemy stays", (frozen.PrimaryPart.Position - frozenPos).Magnitude < 0.01)
check("G4-2 boss stays", (E.GoblinKing.PrimaryPart.Position - kingPos).Magnitude < 0.01)
check("G4-4 parts follow body (welded)", partsFollow)
frozen:SetAttribute("Busy", false)
return table.concat(res, "\n") .. "\n" .. table.concat(info, "\n")
