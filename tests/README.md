# 検証

コードを変えたら、次の3つを流す。すべて PASS してからコミットする。

| 種類 | 何を確かめるか | 実行のしかた | PASS の条件 |
|---|---|---|---|
| コードの検査 | 書式・静的チェック・型チェック・Rojo の構成 | `scripts/check.sh`（書式だけなら `--fix` で自動で直る） | 「すべて PASS」・終了コード 0 |
| 単体テスト（`unit/`） | 純粋な計算や判定 | テストプレイ中に **Server** で `return require(game.ServerStorage.UnitTest.RunUnitTest)(nil, 5)` | 返り値の `failed` が 0 |
| シナリオの検証（`scenario/`） | 実際に遊ぶ流れ（クエスト・戦闘・セーブ・エンディング・画面配置など） | テストプレイ中に **Server** で `return require(game.ServerStorage.ScenarioTests.RunAll)()` | 「n checks, 0 FAIL」 |

`unit/` と `scenario/` は Rojo で `ServerStorage` に同期される。公開したゲームのプレイヤーには届かない。

## 単体テスト（unit/）

Roblox 公式スキル（rbx-unit-test）の組み込みテスト環境を使う。

- テストを足す: `unit/Cases/<モジュール名>_Test.luau` を作り、`return function(t) t.test("…", function() t.expect.equal(…) end) end` の形で書く
- 期待値は、いまの実装が返す値ではなく「本来こうあるべき」という仕様から決める
- Jest-Lua を使わない理由: 内部で `loadstring()` を使うため、ゲーム全体の `LoadStringEnabled` をオンにする必要がある（公開するゲームでは安全のためオフにしておきたい）

## シナリオの検証（scenario/）

| モジュール | 内容 | 時間の目安 |
|---|---|---|
| `Save` | 保存 → 読み込みで一致、おかしな値の補正 | 数秒 |
| `Town` | 道具屋で買う・装備・二重に買えない・遠いと買えない・宿屋（泊まる／やめる） | 10秒 |
| `Wander` | 敵のうろつき（20秒観察） | 20秒 |
| `BattleTiming` | 戦闘メッセージと HUD の表示がそろう、全滅すると暗転してから復活 | 25秒 |
| `Layout` | いまの画面サイズで、フィールド・お店・戦闘の画面配置 | 10秒 |
| `DebugPhases` | フェーズへの移動と強さの操作 | 15秒 |
| `QuestBoss` | クエスト2つとボス戦 | 40秒 |
| `Ending` | ボス撃破の演出とエンディング | 40秒 |
| `Events` | イベント：会話窓・選択肢・Talk/Touch/Autorun・フラグの保存・偽の返事・時間切れ | 25秒 |

- 一部だけ流す: `require(game.ServerStorage.ScenarioTests.RunAll)({ "Save", "QuestBoss" })`。全部だと4分ほどかかるので、2〜3回に分けて呼ぶとよい（例: `{ "Events", "Save", "Town", "Wander", "BattleTiming", "Layout" }` と `{ "DebugPhases", "QuestBoss", "Ending" }`）
- 会話窓は検証係が自動で送る（選択肢は1番目）。手で調べるときは `H.client("dialogAuto", false)`、選ぶ番号を決めるときは `H.client("dialogAuto", true, { 2 })`
- 全行の結果は出力ウィンドウに `[Scenario]` 付きで出る。返り値は要約と FAIL の行だけ
- 仕組み: `Harness` が検証の共通部品。クライアント側で見る必要があるもの（画面配置・HUD の表示・エンディング画面）は、Studio のときだけプレイヤーに配る `ClientAgent` に `TestBridge`（RemoteFunction）で頼む
- サーバー側の操作は、Studio のときだけ作られる `ServerStorage.RPGTest`（BindableFunction）を使う
- 機種ごとの画面配置: Edit で Device Simulator の機種を切り替えてから（`StudioDeviceSimulatorService:SetDeviceAsync("samsung_galaxy_a06")` など）テストプレイを始め、`Layout` を流す
- 手で確かめるもの: エンディングの「続ける」ボタンを実際に押す操作（`user_mouse_input` で `LocalPlayer.PlayerGui.Ending.Body.Continue` をクリック）

## 検証を足すとき

- 新しい機能には、ゴールの ID（例: `B1`）を付けた判定を `scenario/` に足し、`RunAll.luau` の `ORDER` に名前を加える
- 判定は `H.check("ID 内容", 条件, 補足)` で書く。補足には、FAIL のときに原因がわかる値を入れる
