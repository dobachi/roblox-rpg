-- 地域。入ると画面に名前が出る。イベントの Warp で行ける（"Id" なら Spawn、"Id.地点" なら Points の場所）
--   Name    画面に出す名前
--   Center・Size  範囲（箱）。重なるときは上に書いたものが優先
--   Spawn   Warp で来たときの位置
--   Points  名前を付けた場所（宿屋の前など）
--   Stage   ここにいる敵と戦うときの場所（Stages の名前。無ければ Config.BattleStage）
return {
	{
		Id = "Altar",
		Name = "古い祭壇",
		Center = Vector3.new(0, 10, -160),
		Size = Vector3.new(60, 40, 50),
		Spawn = Vector3.new(0, 4, -138),
		Stage = "BossLair",
	},
	{
		Id = "Village",
		Name = "草原の村",
		Center = Vector3.new(0, 10, 15),
		Size = Vector3.new(110, 40, 60),
		Spawn = Vector3.new(0, 4, 0),
		Points = {
			Inn = Vector3.new(16, 4, 28), -- 宿屋の前
			Elder = Vector3.new(0, 4, 26), -- 村長の前
			Guild = Vector3.new(-40, 4, 26), -- 冒険者ギルドの前
			Church = Vector3.new(40, 4, 26), -- 教会の前（全滅したら戻る）
		},
	},
	{
		Id = "Grassland",
		Name = "南の草原",
		Center = Vector3.new(0, 10, -75),
		Size = Vector3.new(220, 40, 120),
		Spawn = Vector3.new(0, 4, -20),
		Stage = "Grassland",
	},
}
