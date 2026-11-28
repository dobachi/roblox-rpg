# 検証スクリプト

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
