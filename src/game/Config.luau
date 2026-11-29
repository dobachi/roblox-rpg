-- 調整用の数値（バランス・時間・範囲）。ゲームの中身（主人公・技・道具・敵・クエスト・文章）は Data/ にある
local Config = {}

-- 戦闘
Config.RunChance = 0.6 -- 逃げる成功率
Config.LegacyHerbsItem = "Herb" -- 古いセーブデータの「薬草の数」を、この道具の数として読む
Config.RespawnTime = 10 -- 倒した敵が復活するまでの秒数
Config.BattleCooldown = 3 -- 戦闘後に再エンカウントしない秒数
Config.ChaseRest = 5 -- 逃げた・全滅した後、その敵が追いかけてこない秒数
Config.BattleStage = "Grassland" -- 戦闘の場所（Stages）。敵や地域に Stage が無いときに使う
-- 戦闘メッセージを1行出す間隔（秒）。クライアントの表示とボスの消え始めをそろえるのに使う
Config.MessageDelay = 0.9
-- 全滅したとき、メッセージが流れ終わってから復活（全回復・スポーン地点へ）するまでの秒数。
-- この間にクライアントは画面を暗くする
Config.ReviveDelay = 2

-- パーティ（仲間。決まりは基本部品の docs/PARTY.md）
Config.LeaderActor = "Hero" -- 主人公の Id（Data/Actors）
Config.PartyMax = 4 -- パーティの人数の上限（主人公を含む）
Config.ReviveCostPerLevel = 10 -- 教会で生き返らせる代金（一人あたり レベル × この値）
Config.DefaultRespawn = "Village.Church" -- 全滅したときに戻る場所（まだどの教会にも寄っていないとき）
Config.FollowTeleport = 40 -- 仲間がこれより離れたら、主人公の後ろへ移す（スタッド）

-- 見た目（V1）: ちびキャラの体型（頭・背・幅・奥行きの倍率。Roblox の HumanoidDescription の値）
Config.Chibi = { Head = 1.5, Height = 0.85, Width = 0.95, Depth = 0.95 }
Config.HeroOwnAvatar = false -- true ならプレイヤー自身のアバターの服・髪のまま（体型と装飾品だけ変える）

-- フィールド
Config.RegenInterval = 3 -- 戦闘外の自然回復間隔（秒）
Config.RegenRate = 0.05 -- 1回の回復量（最大HP/MPに対する割合）
Config.InnPrice = 10 -- 宿屋の値段
Config.ShopRange = 15 -- 店員からこの距離以内でないと買えない
Config.AutoSaveInterval = 60 -- 自動保存の間隔（秒）

-- 敵のうろつき（ボスは動かない）
Config.WanderRadius = 12 -- 最初の位置からこの距離まで
Config.WanderSpeed = 4 -- 歩く速さ（スタッド/秒）
Config.WanderPause = { 2, 5 } -- 立ち止まる秒数（最小, 最大）
Config.WanderMaxZ = -12 -- これより北（村・スポーン側）には行かない

-- エンディングの時間（文章は Data/Story）
Config.Ending = {
	StartDelay = 4, -- 報告のメッセージを読む時間（秒）を置いてから始める
	FadeTime = 2, -- 画面が暗くなるまでの秒数
	LineInterval = 1.8, -- 文章を1行ずつ出す間隔（秒）
	Timeout = 180, -- 「続ける」が押されなくても、この秒数で動けるように戻す
}

-- デバッグ（Studio のテストプレイでだけ使える。フェーズの中身は Data/Debug）
Config.Debug = {
	Enabled = true, -- false にすると Studio でも使えなくする
	StartPhase = nil, -- 例: "beforeBoss"。nil ならセーブデータのとおりに始まる
}

-- イベント（会話など）
Config.Event = {
	ReplyTimeout = 180, -- 会話窓が放置されたら、この秒数でイベントを終える
	CheckInterval = 0.25, -- Touch（場所に入る）と Autorun（自動で始まる）を調べる間隔（秒）
	MinShowTime = 0.25, -- 会話窓を出してから、送れるようになるまでの秒数（話しかけたキーで飛ばさないように）
}

return Config
