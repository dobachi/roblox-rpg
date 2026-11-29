-- 戦闘の場所（ステージ）。戦闘が始まると、そのプレイヤーの画面の中だけに、フィールドから遠く離れた所へ組み立てる。
-- どこで戦うかは、敵のデータの Stage → 地域（Data/Areas）の Stage → Config.BattleStage の順に決まる。
--
-- 書き方: Stages.<名前> = { Name = 表示名, Build = function(m) ... end }
--   Build は m（Model）の中に部品を作る。座標はステージの中心からの相対で、床の上面が高さ 0。
--   主人公は -X 側、敵は +X 側に向かい合って立ち、カメラは +Z 側から映す。
--   景色は奥（-Z 側）と左右に置き、手前（+Z 側、中心から 50 くらいまで）はあけておく
local MapKit =
	require(game:GetService("ReplicatedStorage"):WaitForChild("RPG"):WaitForChild("Lib"):WaitForChild("MapKit"))
local part, new = MapKit.part, MapKit.new

local Stages = {}

local function tree(m, x, z, h, leaf)
	part(m, "Trunk", {
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(h, 1.6, 1.6),
		CFrame = CFrame.new(x, h / 2, z) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(110, 75, 45),
		Material = Enum.Material.Wood,
	})
	part(m, "Leaves", {
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(leaf, leaf, leaf),
		Position = Vector3.new(x, h + leaf * 0.3, z),
		Color = Color3.fromRGB(60, 130, 55),
		Material = Enum.Material.Grass,
	})
end

local function rock(m, x, z, s, color)
	part(m, "Rock", {
		Size = Vector3.new(s * 1.3, s, s),
		CFrame = CFrame.new(x, s * 0.35, z) * CFrame.Angles(0, math.rad((x * 37 + z * 11) % 90), math.rad(8)),
		Color = color or Color3.fromRGB(125, 125, 120),
		Material = Enum.Material.Slate,
	})
end

-- 草原: 奥に木と岩、地面の真ん中に土の道
Stages.Grassland = {
	Name = "草原",
	Build = function(m)
		part(m, "Floor", {
			Size = Vector3.new(400, 1, 400),
			Position = Vector3.new(0, -0.5, 0),
			Color = Color3.fromRGB(95, 160, 75),
			Material = Enum.Material.Grass,
		})
		part(m, "Path", {
			Size = Vector3.new(400, 0.1, 7),
			Position = Vector3.new(0, 0.05, -2),
			Color = Color3.fromRGB(150, 120, 80),
			Material = Enum.Material.Ground,
		})
		for _, t in ipairs({
			{ -30, -26, 8, 9 },
			{ -14, -38, 9, 10 },
			{ 4, -30, 7, 8 },
			{ 22, -40, 10, 11 },
			{ 36, -24, 8, 9 },
			{ -46, -12, 9, 9 },
			{ 50, -8, 8, 9 },
			{ -6, -60, 11, 12 },
			{ 34, -64, 10, 12 },
			{ -36, -58, 10, 11 },
		}) do
			tree(m, table.unpack(t))
		end
		rock(m, -18, -16, 2.5)
		rock(m, 14, -18, 3)
		rock(m, 28, -12, 1.8)
	end,
}

-- 洞窟: 奥と左右を岩の壁でかこみ、天井を半分かける。光る石で照らす
Stages.Cave = {
	Name = "洞窟",
	Build = function(m)
		local wall = Color3.fromRGB(70, 62, 58)
		local function w(name, size, pos)
			part(m, name, { Size = size, Position = pos, Color = wall, Material = Enum.Material.Rock })
		end
		part(m, "Floor", {
			Size = Vector3.new(160, 1, 160),
			Position = Vector3.new(0, -0.5, 0),
			Color = Color3.fromRGB(85, 78, 70),
			Material = Enum.Material.Slate,
		})
		w("BackWall", Vector3.new(90, 40, 4), Vector3.new(0, 20, -24))
		w("LeftWall", Vector3.new(4, 40, 80), Vector3.new(-34, 20, 10))
		w("RightWall", Vector3.new(4, 40, 80), Vector3.new(34, 20, 10))
		w("Ceiling", Vector3.new(90, 4, 40), Vector3.new(0, 30, -6))
		for _, s in ipairs({ { -22, -18, 7 }, { -10, -20, 4 }, { 12, -19, 6 }, { 24, -16, 9 }, { -28, -4, 5 } }) do
			part(m, "Stalagmite", {
				Size = Vector3.new(2.5, s[3], 2.5),
				Position = Vector3.new(s[1], s[3] / 2, s[2]),
				Color = Color3.fromRGB(95, 85, 78),
				Material = Enum.Material.Rock,
			})
		end
		for _, c in ipairs({ { -16, -21 }, { 6, -21 }, { 26, -12 }, { -30, 6 } }) do
			local crystal = part(m, "Crystal", {
				Size = Vector3.new(1.2, 3, 1.2),
				CFrame = CFrame.new(c[1], 1.5, c[2]) * CFrame.Angles(0, 0, math.rad(12)),
				Color = Color3.fromRGB(110, 200, 255),
				Material = Enum.Material.Neon,
			})
			new("PointLight", { Color = Color3.fromRGB(120, 200, 255), Range = 22, Brightness = 2 }, crystal)
		end
	end,
}

-- ボスの間: 暗い石の床、奥に柱とたいまつ、赤いじゅうたん
Stages.BossLair = {
	Name = "ボスの間",
	Build = function(m)
		part(m, "Floor", {
			Size = Vector3.new(400, 1, 400),
			Position = Vector3.new(0, -0.5, 0),
			Color = Color3.fromRGB(70, 65, 75),
			Material = Enum.Material.Slate,
		})
		part(m, "Carpet", {
			Size = Vector3.new(40, 0.1, 8),
			Position = Vector3.new(0, 0.05, 0),
			Color = Color3.fromRGB(120, 30, 35),
			Material = Enum.Material.Fabric,
		})
		part(m, "BackWall", {
			Size = Vector3.new(400, 90, 4),
			Position = Vector3.new(0, 45, -30),
			Color = Color3.fromRGB(60, 55, 60),
			Material = Enum.Material.Cobblestone,
		})
		-- 左右の壁（カメラが引いたときに外の空が見えないように）
		for _, x in ipairs({ -70, 70 }) do
			part(m, "SideWall", {
				Size = Vector3.new(4, 90, 200),
				Position = Vector3.new(x, 45, 70),
				Color = Color3.fromRGB(60, 55, 60),
				Material = Enum.Material.Cobblestone,
			})
		end
		for _, x in ipairs({ -36, -22, -8, 8, 22, 36 }) do
			local z = (x == -8 or x == 8) and -24 or -18
			part(m, "Pillar", {
				Size = Vector3.new(3, 14, 3),
				Position = Vector3.new(x, 7, z),
				Color = Color3.fromRGB(110, 105, 100),
				Material = Enum.Material.Cobblestone,
			})
			local torch = part(m, "Torch", {
				Size = Vector3.new(1.2, 1.2, 1.2),
				Position = Vector3.new(x, 14.8, z),
				Color = Color3.fromRGB(255, 140, 40),
				Material = Enum.Material.Neon,
				CanCollide = false,
			})
			new("PointLight", { Color = Color3.fromRGB(255, 150, 60), Range = 24, Brightness = 2 }, torch)
			new("Fire", { Size = 4, Heat = 6 }, torch)
		end
	end,
}

return Stages
