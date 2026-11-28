-- マップ（村・木・道・敵・ボスの間）をコードで組み立てる。
-- 地面（Baseplate）とスポーン地点は place.rbxlx 側にある。
-- 置き場所や数を変えるときは、下の「配置データ」を書きかえる。
local Map = {}

---------------------------------------------------------------- 配置データ
local TREES = {
	-- x, z, 幹の長さ, 葉の直径, 葉の中心の高さ
	{ -83, 18, 9.05, 7.57, 11.58 },
	{ 42, -4, 8.49, 8.76, 11.40 },
	{ -36, 6, 9.72, 7.68, 12.28 },
	{ 73, -106, 8.99, 8.59, 11.85 },
	{ -69, -45, 9.83, 8.85, 12.78 },
	{ -31, -107, 6.37, 7.01, 8.70 },
	{ -19, -26, 6.69, 8.09, 9.39 },
	{ -39, -11, 8.20, 7.68, 10.76 },
	{ -45, 19, 6.07, 6.76, 8.32 },
	{ 30, -127, 8.04, 6.37, 10.16 },
	{ -30, -33, 7.52, 8.95, 10.51 },
	{ -69, 22, 8.15, 6.68, 10.38 },
	{ 24, -81, 9.64, 6.90, 11.94 },
}

local ENEMIES = {
	-- 種類, x, z
	{ "Slime", 25, -30 },
	{ "Slime", -20, -40 },
	{ "Slime", 5, -55 },
	{ "Goblin", 40, -80 },
	{ "Goblin", -35, -90 },
}

local BOSS_LAIR_CENTER = Vector3.new(0, 0, -160)

---------------------------------------------------------------- 色・素材
local C = {
	Path = Color3.fromRGB(170, 140, 100),
	Wood = Color3.fromRGB(105, 70, 40),
	Leaves = Color3.fromRGB(50, 130, 50),
	Skin = Color3.fromRGB(240, 200, 160),
	Pants = Color3.fromRGB(60, 50, 40),
	GoblinSkin = Color3.fromRGB(110, 150, 60),
}

---------------------------------------------------------------- 部品づくりの道具
local function part(parent, name, props)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in pairs(props) do
		p[k] = v
	end
	p.Parent = parent
	return p
end

local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do
		o[k] = v
	end
	o.Parent = parent
	return o
end

-- 頭の上に出る名札。
-- 敵の名札は大きさをスタッド単位にして、遠いほど小さく見えるようにする。
-- また建物や木の後ろでは隠れるようにする（AlwaysOnTop にすると、遠くの敵の名前が画面に重なって見える）
local function nameTag(adornee, label, opts)
	local bb = new("BillboardGui", {
		Size = opts.size or UDim2.fromScale(6, 1.5),
		StudsOffset = Vector3.new(0, opts.offset or 3.5, 0),
		MaxDistance = opts.maxDistance or 60,
		AlwaysOnTop = opts.onTop == true,
		LightInfluence = 0,
	}, adornee)
	local t = new("TextLabel", {
		Size = UDim2.fromScale(1, 1),
		Font = Enum.Font.SourceSansBold,
		Text = label,
		TextColor3 = opts.color or Color3.new(1, 1, 1),
	}, bb)
	if opts.plate then
		-- NPC 用：黒い札に文字
		t.BackgroundColor3 = Color3.fromRGB(15, 15, 35)
		t.BackgroundTransparency = 0.25
		t.TextSize = 20
		new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, t)
	else
		-- 敵用：縁取りの白文字
		t.BackgroundTransparency = 1
		t.TextScaled = true
		t.TextStrokeTransparency = 0
	end
	return bb
end

-- 板に文字を貼る（看板）
local function signText(board, face, text, color, sizing)
	local sg = new("SurfaceGui", {
		Face = face,
		PixelsPerStud = 50,
		LightInfluence = 0,
		SizingMode = sizing or Enum.SurfaceGuiSizingMode.PixelsPerStud,
		CanvasSize = Vector2.new(800, 600),
	}, board)
	local t = new("TextLabel", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Font = Enum.Font.SourceSansBold,
		Text = text,
		TextColor3 = color,
		TextScaled = true,
	}, sg)
	return t
end

---------------------------------------------------------------- 自然（木・道・看板）
local function tree(parent, x, z, trunkLen, leafSize, leafY)
	part(parent, "Trunk", {
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(trunkLen, 1.6, 1.6),
		CFrame = CFrame.new(x, trunkLen / 2, z) * CFrame.Angles(0, 0, math.rad(90)),
		Color = C.Wood,
		Material = Enum.Material.Wood,
	})
	part(parent, "Leaves", {
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(leafSize, leafSize, leafSize),
		Position = Vector3.new(x, leafY, z),
		Color = C.Leaves,
		Material = Enum.Material.Grass,
	})
end

local function buildScenery()
	local f = Instance.new("Folder")
	f.Name = "Scenery"
	for _, t in ipairs(TREES) do
		tree(f, table.unpack(t))
	end
	part(f, "Path", {
		Size = Vector3.new(8, 0.2, 130),
		Position = Vector3.new(0, 0.1, -55),
		Color = C.Path,
		Material = Enum.Material.Ground,
		CanCollide = false,
	})
	local board = part(f, "SignBoard", {
		Size = Vector3.new(5, 2.4, 0.3),
		Position = Vector3.new(6, 4.2, -8),
		Color = Color3.fromRGB(150, 110, 70),
		Material = Enum.Material.Wood,
	})
	signText(
		board,
		Enum.NormalId.Back,
		"この先、モンスター出没注意",
		Color3.new(1, 1, 1),
		Enum.SurfaceGuiSizingMode.FixedSize
	)
	part(f, "SignPost", {
		Size = Vector3.new(0.5, 4, 0.5),
		Position = Vector3.new(6, 2, -8),
		Color = C.Wood,
		Material = Enum.Material.Wood,
	})
	return f
end

---------------------------------------------------------------- 村（家・NPC・街灯）
-- 入口が -Z 側（南）を向いた家。cx は家の中心の x
local function house(parent, name, cx, label, wallColor, roofColor)
	local m = Instance.new("Model")
	m.Name = name
	local wall = { Color = wallColor, Material = Enum.Material.WoodPlanks }
	local function w(n, size, pos)
		local props = table.clone(wall)
		props.Size = size
		props.Position = pos
		return part(m, n, props)
	end
	part(m, "Floor", {
		Size = Vector3.new(16, 0.4, 12),
		Position = Vector3.new(cx, 0.2, 32),
		Color = Color3.fromRGB(120, 90, 60),
		Material = Enum.Material.Wood,
	})
	w("Back", Vector3.new(16, 9, 1), Vector3.new(cx, 4.5, 38))
	w("Left", Vector3.new(1, 9, 12), Vector3.new(cx - 8, 4.5, 32))
	w("Right", Vector3.new(1, 9, 12), Vector3.new(cx + 8, 4.5, 32))
	w("FrontL", Vector3.new(5, 9, 1), Vector3.new(cx - 5.5, 4.5, 26))
	w("FrontR", Vector3.new(5, 9, 1), Vector3.new(cx + 5.5, 4.5, 26))
	w("FrontTop", Vector3.new(6, 2, 1), Vector3.new(cx, 8, 26))
	-- 切妻屋根：手前の板は手前に、奥の板は奥に下がる
	local roof = { Size = Vector3.new(18, 1, 8.5), Color = roofColor, Material = Enum.Material.Slate }
	local rl = table.clone(roof)
	rl.CFrame = CFrame.new(cx, 11.3, 28.7) * CFrame.Angles(math.rad(-30), 0, 0)
	part(m, "RoofL", rl)
	local rr = table.clone(roof)
	rr.CFrame = CFrame.new(cx, 11.3, 35.3) * CFrame.Angles(math.rad(30), 0, 0)
	part(m, "RoofR", rr)
	part(m, "Counter", {
		Size = Vector3.new(8, 3, 1.5),
		Position = Vector3.new(cx, 1.9, 33),
		Color = Color3.fromRGB(110, 75, 45),
		Material = Enum.Material.Wood,
	})
	part(m, "SignFrame", {
		Size = Vector3.new(9.6, 3.2, 0.3),
		Position = Vector3.new(cx, 7.6, 25.35),
		Color = Color3.fromRGB(80, 50, 25),
		Material = Enum.Material.Wood,
	})
	local sign = part(m, "Sign", {
		Size = Vector3.new(9, 2.6, 0.3),
		Position = Vector3.new(cx, 7.6, 25.1),
		Color = Color3.fromRGB(245, 232, 200),
		Material = Enum.Material.SmoothPlastic,
	})
	local t = signText(sign, Enum.NormalId.Front, label, Color3.fromRGB(70, 35, 15))
	new("UIPadding", { PaddingTop = UDim.new(0.12, 0), PaddingBottom = UDim.new(0.12, 0) }, t)
	m.Parent = parent
	return m
end

-- 話しかけられる村人。pos は足元の中心。Torso に名札と ProximityPrompt（名前は "Prompt"）
local function npc(parent, name, pos, role, label, actionText, shirt)
	local m = Instance.new("Model")
	m.Name = name
	m:SetAttribute("Role", role)
	local function at(dx, dy)
		return Vector3.new(pos.X + dx, pos.Y + dy, pos.Z)
	end
	local torso = part(m, "Torso", { Size = Vector3.new(2, 2, 1), Position = at(0, 3.4), Color = shirt })
	part(m, "Head", { Size = Vector3.new(1.2, 1.2, 1.2), Position = at(0, 5), Color = C.Skin })
	part(m, "LegL", { Size = Vector3.new(0.9, 2, 1), Position = at(-0.5, 1.4), Color = C.Pants })
	part(m, "LegR", { Size = Vector3.new(0.9, 2, 1), Position = at(0.5, 1.4), Color = C.Pants })
	part(m, "ArmL", { Size = Vector3.new(0.8, 2, 1), Position = at(-1.4, 3.4), Color = C.Skin })
	part(m, "ArmR", { Size = Vector3.new(0.8, 2, 1), Position = at(1.4, 3.4), Color = C.Skin })
	nameTag(torso, label, {
		size = UDim2.fromOffset(110, 30),
		offset = 3.4,
		maxDistance = 60,
		onTop = false,
		color = Color3.fromRGB(255, 235, 150),
		plate = true,
	})
	new("ProximityPrompt", {
		Name = "Prompt",
		ActionText = actionText,
		ObjectText = label,
		MaxActivationDistance = 12,
		HoldDuration = 0,
		RequiresLineOfSight = false,
	}, torso)
	m.PrimaryPart = torso
	m.Parent = parent
	return m
end

local function lamp(parent, x, z)
	part(parent, "LampPost", {
		Size = Vector3.new(0.5, 6, 0.5),
		Position = Vector3.new(x, 3, z),
		Color = Color3.fromRGB(40, 40, 40),
		Material = Enum.Material.Metal,
	})
	local color = Color3.fromRGB(255, 220, 140)
	local l = part(parent, "Lamp", {
		Size = Vector3.new(1.2, 1.2, 1.2),
		Position = Vector3.new(x, 6.4, z),
		Color = color,
		Material = Enum.Material.Neon,
	})
	new("PointLight", { Color = color, Range = 14, Brightness = 1 }, l)
end

local function buildVillage()
	local f = Instance.new("Folder")
	f.Name = "Village"
	house(f, "ShopHouse", -16, "道具屋", Color3.fromRGB(190, 150, 100), Color3.fromRGB(150, 50, 40))
	house(f, "InnHouse", 16, "宿屋", Color3.fromRGB(200, 180, 140), Color3.fromRGB(50, 80, 150))
	npc(f, "Shopkeeper", Vector3.new(-16, 0, 35.2), "Shop", "道具屋", "話す", Color3.fromRGB(60, 120, 60))
	npc(f, "Innkeeper", Vector3.new(16, 0, 35.2), "Inn", "宿屋", "泊まる (10G)", Color3.fromRGB(150, 60, 60))
	local elder = npc(f, "Elder", Vector3.new(0, 0, 33.2), "Quest", "村長", "話す", Color3.fromRGB(98, 37, 209))
	part(elder, "Beard", {
		Size = Vector3.new(1, 0.8, 0.3),
		Position = Vector3.new(0, 4.55, 32.5),
		Color = Color3.fromRGB(248, 248, 248),
		CanCollide = false,
	})
	part(elder, "Staff", {
		Size = Vector3.new(0.3, 5, 0.3),
		Position = Vector3.new(1.9, 4, 32.8),
		Color = Color3.fromRGB(105, 64, 40),
		CanCollide = false,
	})
	part(f, "VillagePath", {
		Size = Vector3.new(44, 0.2, 8),
		Position = Vector3.new(0, 0.1, 22),
		Color = C.Path,
		Material = Enum.Material.Ground,
		CanCollide = false,
	})
	lamp(f, -26, 18)
	lamp(f, 26, 18)
	return f
end

---------------------------------------------------------------- 敵
-- 敵は Model。属性 EnemyType が Config.Enemies のキー。PrimaryPart は Body
local function slime(parent, x, z)
	local m = Instance.new("Model")
	m.Name = "Slime"
	m:SetAttribute("EnemyType", "Slime")
	local body = part(m, "Body", {
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(4, 4, 4),
		Position = Vector3.new(x, 1.6, z),
		Color = Color3.fromRGB(80, 200, 90),
		Material = Enum.Material.SmoothPlastic,
		Transparency = 0.15,
	})
	for _, dx in ipairs({ -0.7, 0.7 }) do
		part(m, "Eye", {
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(0.6, 0.6, 0.6),
			Position = Vector3.new(x + dx, 2.1, z - 1.75),
			Color = Color3.new(0, 0, 0),
			CanCollide = false,
		})
	end
	nameTag(body, "スライム", {})
	m.PrimaryPart = body
	m.Parent = parent
	return m
end

-- ゴブリン。cf は足元の中心（向きも含む）
local function goblin(parent, cf, name, enemyType, label)
	local m = Instance.new("Model")
	m.Name = name
	m:SetAttribute("EnemyType", enemyType)
	local function p(n, size, offset, color, props)
		props = props or {}
		props.Size = size
		props.CFrame = cf * offset
		props.Color = color
		return part(m, n, props)
	end
	local body = p("Body", Vector3.new(2.4, 3, 1.6), CFrame.new(0, 2.5, 0), Color3.fromRGB(110, 80, 50))
	local head = p("Head", Vector3.new(2, 1.8, 1.8), CFrame.new(0, 4.9, 0), C.GoblinSkin)
	for _, dx in ipairs({ -1.3, 1.3 }) do
		p("Ear", Vector3.new(0.8, 0.4, 0.3), CFrame.new(dx, 5.2, 0), C.GoblinSkin, { CanCollide = false })
	end
	for _, dx in ipairs({ -0.585, 0.585 }) do
		p("Leg", Vector3.new(0.9, 1, 0.9), CFrame.new(dx, 0.5, 0), C.GoblinSkin)
	end
	for _, dx in ipairs({ -0.45, 0.45 }) do
		p(
			"Eye",
			Vector3.new(0.35, 0.35, 0.1),
			CFrame.new(dx, 5.1, -0.95),
			Color3.fromRGB(255, 40, 40),
			{ Material = Enum.Material.Neon, CanCollide = false }
		)
	end
	p(
		"Club",
		Vector3.new(0.5, 3, 0.5),
		CFrame.new(1.7, 2.8, -0.5) * CFrame.Angles(math.rad(-30), 0, 0),
		Color3.fromRGB(90, 60, 30),
		{ CanCollide = false }
	)
	nameTag(head, label, {})
	m.PrimaryPart = body
	m.Parent = parent
	return m
end

-- ゴブリンキング：ゴブリンを 2.2 倍にして、体の色を変え、王冠をのせる
local function goblinKing(parent, center)
	local m = goblin(parent, CFrame.new(), "GoblinKing", "GoblinKing", "ゴブリンキング")
	m:ScaleTo(2.2)
	m.Body.Color = Color3.fromRGB(61, 21, 133)
	local head = m.Head
	part(m, "Crown", {
		Size = Vector3.new(2.6, 1.2, 2.6),
		CFrame = head.CFrame * CFrame.new(0, head.Size.Y / 2 + 0.5, 0),
		Material = Enum.Material.Neon,
		Color = Color3.fromRGB(255, 200, 40),
	})
	local bb = head:FindFirstChildOfClass("BillboardGui")
	bb.StudsOffset = Vector3.new(0, 5, 0)
	bb.Size = UDim2.fromScale(12, 2.6)
	bb.MaxDistance = 90 -- ボスの間の入口あたりから見える
	bb.TextLabel.TextColor3 = Color3.fromRGB(255, 120, 90)
	-- 入口（+Z 側）を向けて、足が床（高さ 0.4）に乗るように置く
	m:PivotTo(CFrame.new(center.X, 0, center.Z - 2) * CFrame.Angles(0, math.rad(180), 0) * m:GetPivot())
	local minY = math.huge
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then
			minY = math.min(minY, d.Position.Y - d.Size.Y / 2)
		end
	end
	m:PivotTo(m:GetPivot() + Vector3.new(0, 0.4 - minY, 0))
	return m
end

local function buildEnemies()
	local f = Instance.new("Folder")
	f.Name = "Enemies"
	for _, e in ipairs(ENEMIES) do
		local kind, x, z = e[1], e[2], e[3]
		if kind == "Slime" then
			slime(f, x, z)
		elseif kind == "Goblin" then
			goblin(f, CFrame.new(x, 0, z), "Goblin", "Goblin", "ゴブリン")
		end
	end
	goblinKing(f, BOSS_LAIR_CENTER)
	return f
end

---------------------------------------------------------------- ボスの間
local function buildBossLair()
	local f = Instance.new("Folder")
	f.Name = "BossLair"
	local c = BOSS_LAIR_CENTER
	-- 村からの道をボスの間まで延ばす
	part(f, "PathExt", {
		Size = Vector3.new(8, 0.2, 22),
		Position = Vector3.new(0, 0.1, -131),
		Color = C.Path,
		Material = Enum.Material.Ground,
	})
	part(f, "Floor", {
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.4, 36, 36),
		CFrame = CFrame.new(c.X, 0.2, c.Z) * CFrame.Angles(0, 0, math.rad(90)),
		Material = Enum.Material.Slate,
		Color = Color3.fromRGB(90, 85, 95),
	})
	-- 柱とたいまつを円形に並べる。入口（+Z 側）はあける
	for i = 0, 7 do
		local a = math.rad(i * 45 + 22.5)
		if math.cos(a) < 0.9 then
			local pos = Vector3.new(c.X + math.sin(a) * 16, 0, c.Z + math.cos(a) * 16)
			part(f, "Pillar", {
				Size = Vector3.new(2, 10, 2),
				Position = pos + Vector3.new(0, 5, 0),
				Material = Enum.Material.Cobblestone,
				Color = Color3.fromRGB(110, 105, 100),
			})
			local torch = part(f, "Torch", {
				Size = Vector3.new(1, 1, 1),
				Position = pos + Vector3.new(0, 10.6, 0),
				Material = Enum.Material.Neon,
				Color = Color3.fromRGB(255, 140, 40),
				CanCollide = false,
			})
			new("PointLight", { Color = Color3.fromRGB(255, 150, 60), Range = 18, Brightness = 2 }, torch)
			new("Fire", { Size = 3, Heat = 6 }, torch)
		end
	end
	return f
end

---------------------------------------------------------------- 組み立て
-- 各フォルダを中身ごと作ってから parent に置く（置いた時点で中身がそろっている）。
-- すでに同じ名前のフォルダがあるものは作らない。作ったフォルダ名の一覧を返す
local BUILDERS = {
	{ "Scenery", buildScenery },
	{ "BossLair", buildBossLair },
	{ "Village", buildVillage },
	{ "Enemies", buildEnemies },
}

function Map.Build(parent)
	parent = parent or workspace
	local built = {}
	for _, b in ipairs(BUILDERS) do
		local name, fn = b[1], b[2]
		if not parent:FindFirstChild(name) then
			fn().Parent = parent
			table.insert(built, name)
		end
	end
	return built
end

-- ボスの間の中心（敵のうろつき範囲などで使う）
Map.BossLairCenter = BOSS_LAIR_CENTER

return Map
