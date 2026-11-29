-- 主人公と仲間（RPG ツクールの Actors・Classes）。キーが Id。主人公の Id は Config.LeaderActor
--   Name       名前（主人公はプレイヤーの名前を使うので無くてよい）
--   Base       レベル1の値（MaxHP・MaxMP・Atk・Def）
--   Growth     レベルが1上がるごとに増える値
--   ExpCurve   次のレベルまでの経験値 = floor(Base × レベル ^ Power)
--   Skills     覚える呪文（そのレベルになると使える）
--   JoinLevel  仲間に加わったときのレベル（無ければ 1）
--   Weapon・Armor  加わったときの装備（パーティの持ち物に足して装備する）
--   Look       見た目 { Shirt, Pants, Skin（色）, Face（顔の Id）, Outfit（装飾品の一覧） }。
--              Outfit は基本部品の Lib/Outfit の種類: { { Kind = "Hair", Color = … }, … }
--              （Hair・Headband・PointyHat・Helmet・Mitre・Cape・Shoulders・Belt・Robe）。外部の品は使わない
-- 仲間（Mage・Warrior・Priest）は仮のもの。名前や顔ぶれはシナリオで決める
return {
	Hero = {
		Base = { MaxHP = 30, MaxMP = 10, Atk = 9, Def = 3 },
		Growth = { MaxHP = 6, MaxMP = 2, Atk = 2, Def = 1 },
		ExpCurve = { Base = 10, Power = 1.5 },
		Skills = {
			{ Level = 1, Skill = "Fire" },
			{ Level = 3, Skill = "Heal" },
		},
		-- 主人公: 青い上着・赤いはちまき・赤いマント・茶色の髪
		Look = {
			Shirt = Color3.fromRGB(50, 90, 170),
			Pants = Color3.fromRGB(70, 50, 35),
			Outfit = {
				{ Kind = "Hair", Color = Color3.fromRGB(90, 55, 30) },
				{ Kind = "Headband", Color = Color3.fromRGB(200, 40, 40) },
				{ Kind = "Cape", Color = Color3.fromRGB(180, 30, 40) },
				{ Kind = "Belt" },
			},
		},
	},
	Mage = {
		Name = "見習い魔法使い",
		Base = { MaxHP = 22, MaxMP = 18, Atk = 6, Def = 2 },
		Growth = { MaxHP = 4, MaxMP = 4, Atk = 1, Def = 1 },
		ExpCurve = { Base = 10, Power = 1.5 },
		Skills = {
			{ Level = 1, Skill = "Fire" },
		},
		JoinLevel = 2,
		-- 魔法使い: 紫のローブととんがり帽子・銀色の髪
		Look = {
			Shirt = Color3.fromRGB(110, 60, 160),
			Pants = Color3.fromRGB(80, 40, 120),
			Outfit = {
				{ Kind = "Hair", Color = Color3.fromRGB(200, 200, 210) },
				{ Kind = "PointyHat", Color = Color3.fromRGB(90, 40, 140) },
				{ Kind = "Robe", Color = Color3.fromRGB(110, 60, 160) },
			},
		},
	},
	Warrior = {
		Name = "見習い戦士",
		Base = { MaxHP = 36, MaxMP = 0, Atk = 11, Def = 5 },
		Growth = { MaxHP = 7, MaxMP = 0, Atk = 3, Def = 2 },
		ExpCurve = { Base = 12, Power = 1.5 },
		JoinLevel = 2,
		Weapon = "CopperSword",
		-- 戦士: 赤い上着に兜・肩当て・ベルト
		Look = {
			Shirt = Color3.fromRGB(170, 60, 50),
			Pants = Color3.fromRGB(60, 60, 70),
			Outfit = {
				{ Kind = "Hair", Color = Color3.fromRGB(40, 30, 25) },
				{ Kind = "Helmet" },
				{ Kind = "Shoulders" },
				{ Kind = "Belt" },
			},
		},
	},
	Priest = {
		Name = "見習い僧侶",
		Base = { MaxHP = 26, MaxMP = 14, Atk = 7, Def = 3 },
		Growth = { MaxHP = 5, MaxMP = 3, Atk = 1, Def = 1 },
		ExpCurve = { Base = 10, Power = 1.5 },
		Skills = {
			{ Level = 1, Skill = "Heal" },
		},
		JoinLevel = 2,
		-- 僧侶: 白いローブと僧帽・金の髪
		Look = {
			Shirt = Color3.fromRGB(235, 235, 245),
			Pants = Color3.fromRGB(235, 235, 245),
			Outfit = {
				{ Kind = "Hair", Color = Color3.fromRGB(220, 180, 80) },
				{ Kind = "Mitre" },
				{ Kind = "Robe", Color = Color3.fromRGB(235, 235, 245) },
			},
		},
	},
}
