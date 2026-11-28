-- お店。イベントの { OpenShop = "Id" } で開く
--   Name    お店の画面の見出し
--   Keeper  店の人（workspace からの道筋）。離れすぎると買えない・画面が閉じる
--   Items   品ぞろえ（Data/Items の Id）
return {
	Village = {
		Name = "道具屋",
		Keeper = "Village.Shopkeeper",
		Items = { "Herb", "CopperSword", "IronSword", "WoodShield" },
	}, -- 村の道具屋
}
