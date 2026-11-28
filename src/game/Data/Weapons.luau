-- 武器（RPG ツクールの Weapons）。キーが Id。Traits は装備している間の能力の増減
-- Look は見た目（キャラの右手に付き、メニューの絵にもなる）: Kind = "sword"、Color、Length（刃の長さ）
return {
	CopperSword = {
		Name = "銅の剣",
		Desc = "攻撃 +4",
		Price = 30,
		Traits = { { Param = "Atk", Value = 4 } },
		Look = { Kind = "sword", Color = Color3.fromRGB(196, 120, 64), Length = 2.6 },
	},
	IronSword = {
		Name = "鉄の剣",
		Desc = "攻撃 +9",
		Price = 90,
		Traits = { { Param = "Atk", Value = 9 } },
		Look = { Kind = "sword", Color = Color3.fromRGB(200, 205, 215), Length = 3.2 },
	},
}
