-- 技・呪文（RPG ツクールの Skills）。キーが Id
--   Name・Desc  名前と説明
--   MpCost      消費 MP
--   Occasion    使える場面: "battle"（戦闘だけ）/ "field"（フィールドだけ）/ "always"（どちらでも）
--   Target      "enemy"（敵）/ "self"（自分）
--   Effects     効果（書き方は framework/docs/DATABASE.md）
--   Fx          戦闘での演出: "fire" / "heal" / "hit"
return {
	Fire = {
		Name = "ファイア",
		Desc = "敵に炎のダメージ",
		MpCost = 3,
		Occasion = "battle",
		Target = "enemy",
		Effects = { { Damage = "magic", Base = 6, PerLevel = 3 } }, -- 防御を無視して、レベルで強くなる
		Fx = "fire",
	},
	Heal = {
		Name = "ヒール",
		Desc = "HPを30回復",
		MpCost = 4,
		Occasion = "always",
		Target = "self",
		Effects = { { RecoverHP = 30 } },
		Fx = "heal",
	},
}
