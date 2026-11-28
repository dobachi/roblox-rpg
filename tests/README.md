# 検証スクリプト

## 単体テスト（unit/）

純粋な計算や判定を確かめる。Roblox 公式スキル（rbx-unit-test）の組み込みテスト環境を使う。
`tests/unit/` は Rojo で `ServerStorage.UnitTest` に同期される（公開したゲームのプレイヤーには届かない）。

- テストを足す: `tests/unit/Cases/<モジュール名>_Test.luau` を作り、`return function(t) t.test("…", function() t.expect.equal(…) end) end` の形で書く
- 実行: テストプレイ中に **Server** で `return require(game.ServerStorage.UnitTest.RunUnitTest)(nil, 5)` → 返り値の `failed` が 0 なら PASS。行ごとの結果は出力ウィンドウに出る
- Jest-Lua を使わない理由: 内部で `loadstring()` を使うため、ゲーム全体の `LoadStringEnabled` をオンにする必要がある（公開するゲームでは安全のためオフにしておきたい）

## 静的チェック（scripts/check.sh）

コードを変えたら `scripts/check.sh` を流す（書式・Selene・Rojo の構成・型チェック）。すべて PASS で終了コード 0。
書式だけなら `scripts/check.sh --fix` で自動で直せる。

## シナリオの検証（以下）

テストプレイ中に Studio MCP の `execute_luau` で実行する（Rojo の同期対象ではない）。
Server 側の `ServerStorage.RPGTest`（Studio のときだけ作られるフック）を使う。

1. `client_driver.luau` を **Client** で実行（戦闘コマンドを自動で送る）
2. `quest_boss.server.luau` を **Server** で実行（タスク1: クエストとボス戦）
3. `save.server.luau` を **Server** で実行（タスク2: 保存と読み込み）

結果は `PASS` / `FAIL` の行で返る。FAIL が 1 つでもあれば直す。

## タスク5（画面レイアウト）

1. Edit で Device Simulator の機種を選ぶ（`StudioDeviceSimulatorService:SetDeviceAsync`）→ テストプレイ開始
2. `layout_scenes.server.luau` を **Server** で実行（お知らせを出す）
3. `layout.client.luau` を **Client** で実行（スマホなら先に `_G.layoutPhone = true`）
4. Server で `return _G.makeScene("shop")` → Client で `return _G.layoutCheck("shop", true)`
5. Server で `return _G.makeScene("battle")` → Client で `return _G.layoutCheck("battle", true)`

## タスク6（ボス撃破の演出とエンディング）

1. `client_driver.luau` を **Client** で実行
2. `ending.server.luau` を **Server** で実行（ボス撃破 → 崩れ落ち → 報告。約25秒）
3. `ending.client.luau` を **Client** で実行（エンディングの画面を調べる）
4. `user_mouse_input` で `LocalPlayer.PlayerGui.Ending.Body.Continue` をクリック → Server で `InEnding` が false、`HumanoidRootPart.Anchored` が false になったか確かめる

## タスク7（戦闘メッセージと HUD のタイミング）

1. `battle_timing.client.luau` を **Client** で実行（記録係）
2. `battle_timing.server.luau` を **Server** で実行（`scene` を "lose" か "win" にする）
3. Client で戦闘コマンドを送る（lose は `defend` を1回、win は `attack` を戦闘が終わるまで）
4. Client で `return _G.battleTimingReport()` → 行ごとの HUD 表示を見て、期待どおりか確かめる

## タスク8（途中から遊べるデバッグ機能）

1. `debug_phases.server.luau` を **Server** で実行（全フェーズへの移動・つよさ・戦闘中/エンディング中の移動）
2. 画面の「フェーズ」ボタンは `user_mouse_input` で `LocalPlayer.PlayerGui.RPG.DebugButton` → `DebugPanel.List.<フェーズId>` / `DebugPanel.Actions.<操作Id>` を押して確かめる
