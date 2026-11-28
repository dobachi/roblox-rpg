-- 道具（RPG ツクールの Items）。キーが Id。武器・防具は Weapons・Armors
--   Name・Desc  名前と説明
--   Price       値段
--   Max         持てる数
--   Occasion    使える場面: "battle" / "field" / "always" / "never"（使えない大事なもの）
--   Effects     使ったときの効果（書き方は framework/docs/DATABASE.md）
return {
	Herb = {
		Name = "薬草",
		Desc = "HPを20回復",
		Price = 8,
		Max = 9,
		Occasion = "always",
		Effects = { { RecoverHP = 20 } },
	},
}
