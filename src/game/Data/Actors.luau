-- 主人公と仲間（RPG ツクールの Actors・Classes）。キーが Id。主人公の Id は Config.LeaderActor
--   Name       名前（主人公はプレイヤーの名前を使うので無くてよい）
--   Base       レベル1の値（MaxHP・MaxMP・Atk・Def）
--   Growth     レベルが1上がるごとに増える値
--   ExpCurve   次のレベルまでの経験値 = floor(Base × レベル ^ Power)
--   Skills     覚える呪文（そのレベルになると使える）
--   JoinLevel  仲間に加わったときのレベル（無ければ 1）
--   Weapon・Armor  加わったときの装備（パーティの持ち物に足して装備する）
--   Look       見た目 { Shirt, Pants, Skin（色）, Face（顔の Id）, Hair（髪のアクセサリーの Id） }。
--              フィールドでついてくる姿と、戦闘で並ぶ姿に使う（無ければ決まった色）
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
		Look = { Shirt = Color3.fromRGB(110, 60, 160) },
	},
	Warrior = {
		Name = "見習い戦士",
		Base = { MaxHP = 36, MaxMP = 0, Atk = 11, Def = 5 },
		Growth = { MaxHP = 7, MaxMP = 0, Atk = 3, Def = 2 },
		ExpCurve = { Base = 12, Power = 1.5 },
		JoinLevel = 2,
		Weapon = "CopperSword",
		Look = { Shirt = Color3.fromRGB(170, 60, 50) },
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
		Look = { Shirt = Color3.fromRGB(230, 230, 240) },
	},
}
