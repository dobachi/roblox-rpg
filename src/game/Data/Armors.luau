-- 防具（RPG ツクールの Armors）。キーが Id。Traits は装備している間の能力の増減
-- Look は見た目（キャラの左腕に付き、メニューの絵にもなる）: Kind = "shield"、Color、Size（盾の大きさ）
return {
	WoodShield = {
		Name = "木の盾",
		Desc = "防御 +3",
		Price = 25,
		Traits = { { Param = "Def", Value = 3 } },
		Look = { Kind = "shield", Color = Color3.fromRGB(150, 100, 55), Size = 1.8 },
	},
}
