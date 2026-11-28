# roblox-rpg

Roblox のターン制RPG（王道ファンタジー）。

- フィールドで敵（スライム・ゴブリン）に触れるとコマンド式の戦闘になる
- 村の「村長」からクエストを受け、最後はボス「ゴブリンキング」に挑む。倒して報告するとエンディング
- 村には道具屋と宿屋がある。レベル・お金・装備・クエストの進み具合は DataStore に保存する
- スマホ（横向き）でも遊べる配置にしている
- ゲーム内の文章（セリフ・メッセージ・アイテム名・コマンド）は漢字交じりの日本語。長いセリフは `Config.luau` 側で改行を入れる（お知らせ欄は1行 25 文字ほどが目安）

## 構成

スクリプトもマップも `src/` のコードが正本。`place.rbxlx` には地面（Baseplate）とスポーン地点だけが入っている。

ソースは「基本部品」（[rpg-framework](https://github.com/dobachi/rpg-framework) を `framework/` に git submodule で取り込む。どの RPG でも使う部品で、ゲームの名前やセリフは書かない）と、
「ゲーム本体」（`src/game/`：このゲームのデータ・数値・マップ）に分けている。基本部品にゲーム固有の名前が無いことは `scripts/check.sh` が調べる。
clone するときは `git clone --recursive`（clone 済みなら `git submodule update --init`）。

設計は `framework/docs/ARCHITECTURE.md`、イベントの書き方は `framework/docs/EVENTS.md`。

| パス | Studio 上の場所 | 内容 |
|---|---|---|
| `framework/src/shared/Lib/` | `ReplicatedStorage.RPG.Lib` | 純粋な計算：能力値と経験値・ダメージ・セーブデータの補正・イベントの条件とページとコマンド（単体テストあり） |
| `framework/src/server/Main.server.luau` | `ServerScriptService.Main` | サーバーの入口（部品を起動するだけ） |
| `framework/src/server/Services/` | `ServerScriptService.Services` | サーバーの部品：World・SaveService・GameState・PlayerData・Enemies・Battle・Quests・Story・Town・Events・Debug・TestHook |
| `framework/src/client/Main.client.luau` | `StarterPlayerScripts.Main` | クライアントの入口（画面の部品を起動するだけ） |
| `framework/src/client/UI/` | `StarterPlayerScripts.UI` | 画面の部品：Kit・Screen・Hud・QuestTracker・BattleScreen・Notice・Shop・MessageWindow・Layout・DebugPanel・Ending |
| `src/game/Config.luau` | `ReplicatedStorage.RPG.Config` | 調整用の数値（成長・時間・範囲） |
| `src/game/Data/` | `ReplicatedStorage.RPG.Data` | ゲームの中身：イベント・コモンイベント・敵・アイテム・お店・クエスト・文章・デバッグ用フェーズ |
| `src/game/Map.luau` | `ServerScriptService.Map` | マップの配置データと組み立て（村・木・道・敵・ボスの間）。基本部品の World が `Build` を呼ぶ |
| `default.project.json` | — | Rojo のマッピング（RemoteEvent と StarterGui の設定もここで定義） |
| `place.rbxlx` | — | プレイス本体（地面・スポーン地点・ライティングなど） |
| `framework/tests/` | `ServerStorage.UnitTest`・`ScenarioTests` | 基本部品の単体テストと、検証の仕組み（Harness・ClientAgent・RunAll）・イベントの仕組みの検証 |
| `tests/game/` | `ServerStorage.GameTests` | このゲームの流れの検証（一覧は `Suites.luau`）。使い方は `tests/README.md` |
| `scripts/` | — | `check.sh`（まとめて検査）、`framework-exceptions.txt`（基本部品に一時的に残してよいゲーム固有の名前） |
| `docs/` | — | 機能ごとのゴールと検証ループと結果（PLAN.md） |

部品は「登録簿」（`Services/init.luau`・`UI/init.luau`）を通して互いを呼ぶ。部品を足すときは、ファイルを置いて登録簿の `ORDER` に名前を加える。

## 開発の流れ

1. Studio で `place.rbxlx` を開く
2. このディレクトリで `rojo serve` を起動する
3. Studio の Rojo プラグインで Connect する
4. `src/` のファイルを編集すると、約1秒で Studio に反映される
5. テストプレイ（F5）で確かめる。Rojo は Edit 側にだけ同期するので、プレイ中に直したら止めてから始め直す

- **数値を変える**（敵の強さ・値段・経験値など）: `src/shared/Config.luau`
- **マップを変える**（木・敵・建物の位置や数）: `src/server/Map.luau` の配置データ。Studio 上で直接置いたものは保存されない
- **新しい部品を足す**: `src/server/Services/` か `src/client/UI/` に置き、登録簿（`init.luau`）の `ORDER` に名前を加える

## 開発の道具

道具のバージョンは Rokit（`rokit.toml`）で固定している。最初に `rokit install` を一度実行する（Rokit の入れ方は DevRoblox の SETUP.md）。

| 道具 | 役目 |
|---|---|
| Rojo 7.7.1 | ファイルを Studio に同期する |
| StyLua | 書式をそろえる（`stylua.toml`） |
| Selene | 静的チェック（`selene.toml`。Roblox 用の設定） |
| luau-lsp | 型チェック |
| Wally | パッケージ管理（`wally.toml`。今は依存なし。公開時に ProfileStore などを入れる） |

コードを変えたら `scripts/check.sh` を流す（すべて PASS で終了コード 0）。単体テストとシナリオの検証は `tests/README.md`。

## Rojo

[Rojo](https://github.com/rojo-rbx/rojo) は、ローカルのファイルを Roblox Studio に同期するツール。

### 使っているバージョン

- Rojo CLI / プラグインとも **7.7.1**（CLI とプラグインのバージョンはそろえる）

### インストール（Windows + WSL2 の場合）

CLI は WSL に、プラグインは Windows 側の Studio に入れる。

```bash
ROJO_VER=7.7.1
mkdir -p ~/.local/bin /tmp/rojo-install && cd /tmp/rojo-install

# CLI（WSL）
curl -fLO "https://github.com/rojo-rbx/rojo/releases/download/v${ROJO_VER}/rojo-${ROJO_VER}-linux-x86_64.zip"
unzip -o "rojo-${ROJO_VER}-linux-x86_64.zip" rojo
install -m 755 rojo ~/.local/bin/rojo
rojo --version   # Rojo 7.7.1

# プラグイン（Windows の %LOCALAPPDATA%\Roblox\Plugins に置く）
curl -fLO "https://github.com/rojo-rbx/rojo/releases/download/v${ROJO_VER}/Rojo.rbxm"
PLUGINS="$(wslpath "$(cmd.exe /c 'echo %LOCALAPPDATA%' 2>/dev/null | tr -d '\r')")/Roblox/Plugins"
mkdir -p "$PLUGINS" && cp Rojo.rbxm "$PLUGINS/"
```

プラグインを置いたら Studio を再起動する。ツールバーに **Rojo** タブが出ればOK。

### 接続

```bash
rojo serve          # このディレクトリで実行。localhost:34872 で待ち受ける
```

Studio の **Rojo** タブ → パネルを開き、`localhost` / `34872` のまま **Connect** → 差分確認が出たら **Accept**。
WSL2 の localhost 転送により、Windows 側の Studio から WSL の `rojo serve` に届く。

### 同期の範囲（`default.project.json`）

| ファイル / 定義 | Studio 上の場所 |
|---|---|
| `src/shared/Config.luau` | `ReplicatedStorage.RPG.Config`（ModuleScript） |
| RemoteEvent 7個（JSON 内で定義） | `ReplicatedStorage.RPG.Remotes` |
| `src/server/*.server.luau` | `ServerScriptService` の Script |
| `src/server/SaveService.luau` / `Map.luau` | `ServerScriptService` の ModuleScript |
| `src/client/RPGClient.client.luau` | `StarterPlayer.StarterPlayerScripts.RPGClient`（LocalScript） |
| `ScreenOrientation = LandscapeSensor`（JSON 内で定義） | `StarterGui`（画面を横向きに固定） |

- ファイル名の `.server.luau` / `.client.luau` で Script / LocalScript が決まる。どちらでもなければ ModuleScript
- Workspace のマップは同期対象外。起動時に `MapBuilder` がコードから作る

### 注意

- **接続中は Studio 上でスクリプトを直接編集しない**。`src/` が正本で、同期で上書きされる
- **`default.project.json` に新しいサービスや、サービスのプロパティを足したときは、Rojo を接続し直す**。接続したままだと反映されないことがある
- 設定の確認は `rojo build -o /tmp/check.rbxlx` でできる（エラーが出なければマッピングは正しい）

## セーブ（DataStore）

ゲームを Roblox に公開し、Studio の Game Settings → Security →「Enable Studio Access to API Services」をオンにすると DataStore に保存する。
公開していないときはメモリに保存する（サーバーを止めると消える）。出力に `[SaveService] DataStore が使えないため…` と出るのはこのため。

## ライセンス

MIT License（`LICENSE`）。基本部品 rpg-framework も MIT License
