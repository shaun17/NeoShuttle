<p align="center">
  <img src="Branding/app-icon-source.png" alt="NeoShuttle のアプリアイコン" width="148">
</p>

<h1 align="center">NeoShuttle</h1>

<p align="center"><strong>サーバーやよく使うコマンドを、メニューバーからワンクリックで。</strong></p>

<p align="center">
  <a href="https://github.com/fitztrev/shuttle">Shuttle</a> をネイティブで書き直しました。<code>~/.shuttle.json</code> をそのまま使えます。<br>
  Ghostty、Seedmux、Warp、kitty、WezTerm などのターミナルに対応し、設定ウインドウも備えています。
</p>

<p align="center">
  <img src="https://img.shields.io/badge/macOS-14%2B-1E1E1E?style=flat-square&logo=apple&logoColor=white" alt="macOS 14+">
  <img src="https://img.shields.io/badge/Swift-6.0-F05138?style=flat-square&logo=swift&logoColor=white" alt="Swift 6.0">
  <img src="https://img.shields.io/github/v/release/shaun17/NeoShuttle?style=flat-square&color=007AFF" alt="Latest release">
  <img src="https://img.shields.io/badge/license-MIT-34C759?style=flat-square" alt="MIT License">
</p>

<p align="center">
  <a href="README.md">简体中文</a> · <a href="README.en.md">English</a> · <strong>日本語</strong> · <a href="README.fr.md">Français</a>
</p>

<p align="center">
  <a href="https://github.com/shaun17/NeoShuttle/releases/latest">ダウンロード</a> ·
  <a href="#クイックスタート">クイックスタート</a> ·
  <a href="#設定リファレンス">設定リファレンス</a> ·
  <a href="#ソースからビルド">ソースからビルド</a>
</p>

## NeoShuttle とは

NeoShuttle は macOS のメニューバーアプリです。よく使う SSH ログイン、スクリプト、コマンドを設定に書いておくと、グループごとに整理されてメニューに並びます。クリックすると、選んだターミナルの新規ウインドウ、新規タブ、分割ペインのいずれかでコマンドが実行されます。

[fitztrev/shuttle](https://github.com/fitztrev/shuttle) をネイティブで書き直したものです。元の Shuttle は何年も更新されておらず、Intel 版のみで、対応ターミナルも Terminal と iTerm だけです。NeoShuttle は元の設定ファイルをそのまま読み込むので、何も変更せずに乗り換えられます。

<p align="center">
  <img src="Branding/screenshot-settings.ja.png" alt="NeoShuttle の設定ウインドウ" width="720">
</p>

## 機能

- **Shuttle の設定と互換**：`~/.shuttle.json` を直接読み込みます。グループ、並べ替え用の接頭辞 `[aaa]`、区切り線 `[---]`、`~/.shuttle.path`、`~/.shuttle-alt.json` は、いずれも元の Shuttle と同じように動作します。
- **8 種類のターミナルに標準対応**：Terminal、iTerm、Ghostty、Seedmux、Warp、kitty、WezTerm、Alacritty。ほかのターミナルも、起動テンプレートまたはキー入力のシミュレーションで追加できます。
- **項目ごとに開き方を指定**：項目ごとにターミナルを選び、新規ウインドウ、新規タブ、現在のウインドウ、分割ペインのどこで開くかを決められます。
- **ドラッグで並べ替え**：設定ウインドウの左側で項目、グループ、SSH ホストをドラッグすると、メニューの順序を変えたり、別のグループに移動したりできます。名前順の自動並べ替えも選べます。
- **実行前に値を入力**：コマンドに `{input:サービス名}` と書くと、項目を選んだときに値を入力してから実行できます。1 つの項目を複数のサービスに使えます。
- **設定ウインドウ**：項目とグループをツリーで管理し、フォームで編集します。保存前の変更も「テストを実行」で試せます。設定ウインドウが認識しないフィールドは、保存しても残ります。
- **SSH ホスト**：`~/.ssh/config` のホストをメニューに追加し、接続情報を確認したり、不要なホストを非表示にしたりできます。
- **Apple Silicon にネイティブ対応**：ユニバーサルバイナリなので、Rosetta は不要です。
- **アプリ内アップデート**：新しいバージョンを 1 日 1 回確認します。メニューの「アップデートを確認…」からいつでも確認でき、自動確認は設定でオフにできます。
- **メニューバーに常駐**：Dock アイコンの常時表示は任意です。

## インストール

1. [Releases](https://github.com/shaun17/NeoShuttle/releases/latest) から最新の `NeoShuttle-<バージョン>.dmg` をダウンロードします。
2. DMG を開き、NeoShuttle を「アプリケーション」フォルダにドラッグします。
3. NeoShuttle を起動すると、メニューバーにロケットのアイコンが表示されます。

公開している DMG は、Developer ID で署名し、Apple の公証を受けています。macOS 14 以降が必要です。

インターフェイスは日本語、英語、簡体字中国語、繁体字中国語、フランス語に対応し、macOS の言語設定に従います。優先する言語がいずれも対応していない場合は、英語で表示されます。NeoShuttle だけ別の言語にするには、「システム設定 › 一般 › 言語と地域 › アプリケーション」で言語を選び、アプリを再起動してください。

## クイックスタート

1. メニューバーのロケットアイコンをクリックします。`~/.shuttle.json` がない場合は、NeoShuttle がサンプルを作成します。既存のファイルには手を加えません。
2. **設定…**（⌘,）を開き、**メニュー項目**の左下にある **+** をクリックして項目を追加し、名前と `ssh user@example.com` のようなコマンドを入力します。
3. **一般**でデフォルトのターミナルと開く場所を選び、**保存**をクリックします。
4. メニューに戻って項目をクリックすると、ターミナルでコマンドが実行されます。

NeoShuttle が初めてターミナルを制御するときは、macOS が許可を求めます。詳しくは[アクセス権](#アクセス権)をご覧ください。

## 設定ウインドウ

設定ウインドウには 3 つのページがあります。設定ファイルへの変更は、**保存**（⌘S）をクリックしたときに初めて書き込まれ、**変更を破棄**で取り消せます。**システム**の項目はすぐに反映されます。

| ページ | 内容 |
|---|---|
| メニュー項目 | メニューと同じ順序のツリーです。ドラッグで並べ替えや別のグループへの移動ができます。初期状態ではグループが先の名前順で、最初にドラッグすると手動の並び順に切り替わります。左下の並べ替えボタンで名前順に戻せます。名前、コマンド、ターミナル、開く場所、テーマ、ウインドウタイトル、所属グループ、並べ替えキー、区切り線を編集できます。右クリックで実行、複製、移動、削除ができます。`~/.ssh/config` のホストは読み取り専用で表示されます。 |
| 一般 | デフォルトのターミナル、開く場所、テーマ。設定ファイルとエディタ。SSH ホストの切り替え、一覧、除外ルール。ログイン時の起動、Dock アイコン、自動アップデート。 |
| カスタムターミナル | カスタムターミナルを作成してテストします。名前を変更すると、それを使っている項目も更新されます。 |

保存時には、次のようにファイルを保護します。

- ウインドウを開いてから最初に保存する前に、元のファイルを `~/.shuttle.json.bak` にバックアップします。
- ファイルがほかの場所で変更されていた場合は、上書きする前に確認します。
- ファイルを解析できない場合は、元のファイルを上書きしないよう編集を無効にします。
- 保存するとファイルの書式が整えられます。JSON5 の `//` コメントは残りません。

## 設定リファレンス

設定ファイルはデフォルトで `~/.shuttle.json` です。メニューを開くたびに読み直すので、編集後にアプリを再起動する必要はありません。設定に問題があると、メニューの一番上に ⚠️ のメッセージが表示されます。

```json
{
  "terminal": "Ghostty",
  "open_in": "tab",
  "default_theme": "",
  "editor": "default",
  "show_ssh_config_hosts": true,
  "hosts": [
    {
      "Work": [
        { "name": "db-primary", "cmd": "ssh db-primary" },
        { "name": "staging", "cmd": "ssh staging", "inTerminal": "split" }
      ]
    },
    { "name": "api-prod", "cmd": "ssh deploy@api.example.com", "terminal": "iTerm", "inTerminal": "new" },
    { "name": "Docs", "cmd": "https://github.com/shaun17/NeoShuttle" }
  ]
}
```

| キー | 値 | 説明 |
|---|---|---|
| `terminal` | ターミナル名 | デフォルトのターミナル。標準対応のターミナル名（大文字と小文字は区別せず、`.app` は省略可）か、`custom_terminals` で定義した名前を指定します。 |
| `open_in` | `tab` / `new` | コマンドをデフォルトで開く場所。 |
| `menu_order` | `name` / `manual` | メニューの並び順。`name`（デフォルト）は名前順でグループが先、`manual` は `hosts` に書かれた順で、ドラッグしていない `~/.ssh/config` のホストは最後に並びます。 |
| `default_theme` | プロファイル名 | デフォルトの外観。Terminal と iTerm のプロファイルにのみ有効です。 |
| `editor` | `default` / アプリ名 / コマンド | 「編集…」で設定ファイルを開くアプリ。`default` はシステムのデフォルトアプリ、`Zed` や `Cursor` などのアプリ名はそのアプリで開き、`vi` や `nano` はターミナルで開きます。 |
| `show_ssh_config_hosts` | `true` / `false` | `~/.ssh/config` のホストを追加するかどうか。 |
| `ssh_config_ignore_hosts` | 文字列の配列 | 非表示にするホスト（完全一致）。 |
| `ssh_config_ignore_keywords` | 文字列の配列 | 名前にこれらの語を含むホストを非表示にします。 |
| `custom_terminals` | オブジェクト | [カスタムターミナル](#カスタムターミナル)を参照。 |
| `hosts` | 配列 | メニューの内容。`{ "グループ名": [...] }` はグループで、入れ子にできます。 |

項目のフィールド：

| キー | 説明 |
|---|---|
| `name` | メニューに表示する名前。接頭辞 `[abc]` は名前順の並べ替えに使われ、表示されません。`[---]` を付けると、項目の後に区切り線が入ります。 |
| `cmd` | 実行するコマンド。`https://…` のようなリンクは直接開きます。[実行前に入力する値](#実行前に値を入力)を含められます。 |
| `terminal` | この項目で使うターミナル。デフォルトより優先されます。 |
| `inTerminal` | `new` / `tab` / `current` / `split`。この項目にのみ適用されます。 |
| `theme` / `title` | 外観とウインドウタイトル。 |

項目の `terminal` と `inTerminal` は、デフォルトの設定より優先されます。開く場所を個別に設定した項目があると**一般**ページに表示され、まとめてデフォルトに戻せます。

### 実行前に値を入力

`cmd` に `{input:名前}` と書くと、項目を選んだときに入力パネルが開き、実行されるコマンドを確認しながら値を入力できます。`{input:名前=デフォルト値}` と書くと、デフォルト値があらかじめ入力されます。

```json
{ "name": "ログ", "cmd": "tail -n {input:行数=200} -f /var/log/{input:サービス名}.log" }
```

- 同じ名前の値は 1 回だけ入力し、すべての箇所に使われます。すべての値を入力するまで実行できません。
- 入力した内容は文字どおりコマンドに渡されます。空白や特殊文字を含む場合は自動的に引用符で囲まれ、引用符の中にも書けます。ワイルドカードやパイプはコマンド側に書いてください。
- `cmd` がリンクの場合、入力した内容は URL エンコードされます。

### SSH ホスト

`show_ssh_config_hosts` をオンにすると、`~/.ssh/config`（`Include` で読み込むファイルも含む）の各 `Host` が、`ssh <Host>` を実行する項目になります。`Host *` のようなワイルドカードのルールと、`.` で始まる名前は対象外です。名前に含まれる `/` はサブメニューになります。メニューに表示する名前だけを変えるには、`Host` の下に次の行を追加します。

```
Host db1
    HostName 10.0.0.12
    # shuttle.name Work/データベース
```

SSH ホストも設定ウインドウでドラッグできます。`~/.ssh/config` は変更されず、位置は `hosts` に参照として保存されます。

```json
{ "name": "db1", "cmd": "ssh db1", "ssh_host": "db1" }
```

`ssh_host` は `Host` 名です。表示名と接続方法は引き続き `~/.ssh/config` に従います。ホストを非表示にしたり、そこから削除したりすると、参照は表示されません。

## 対応ターミナル

| ターミナル | 方式 | 新規ウインドウ | 新規タブ | 現在のウインドウ | 分割ペイン |
|---|---|---|---|---|---|
| Terminal | AppleScript | ✓ | ✓ ¹ | ✓ | 新規タブと同じ |
| iTerm | AppleScript | ✓ | ✓ | ✓ | ✓ |
| Ghostty 1.3+ | AppleScript | ✓ | ✓ | ✓ | ✓ |
| Seedmux | ローカル制御インターフェイス | 新規タブ | ✓ ¹ | ✓ | ✓ |
| Warp | Launch Configuration | ✓ | 新規ウインドウ | 新規ウインドウ | 新規ウインドウ |
| kitty | `kitty @` リモート制御 ² | ✓ | ✓ | ✓ | ✓ |
| WezTerm | `wezterm cli` | ✓ | ✓ | ✓ | ✓ |
| Alacritty | `alacritty msg` | ✓ | 新規ウインドウ | 新規ウインドウ | 新規ウインドウ |

¹ ⌘T のシミュレーションで実現しているため、「アクセシビリティ」の許可が必要です。許可がない場合、Terminal は新規ウインドウ、Seedmux は分割ペインで開きます。<br>
² `kitty.conf` で `allow_remote_control` と `listen_on` を設定する必要があります。設定していない場合は、毎回新規ウインドウで開きます。

kitty、WezTerm、Alacritty では、コマンドをログインシェルで実行し、終了後もシェルに残ります。ターミナルに直接入力した場合と同じ動作です。

### カスタムターミナル

標準で対応していないターミナルは `custom_terminals` で定義すると、ほかのターミナルと同じように `terminal` で指定できます。

```json
"custom_terminals": {
  "Rio":   { "launch": "open -na Rio --args -e /bin/zsh -lic {cmd}" },
  "Hyper": { "app": "Hyper", "keystroke": true, "delay": 1.0 }
}
```

- **`launch`**：ログインシェルで実行する起動コマンドです。`{cmd}` と `{title}` は引用符付きの引数に置き換えられるため、テンプレート内でさらに引用符で囲まないでください。
- **`keystroke`**：制御用のインターフェイスがまったくないターミナル向けです。NeoShuttle は `app` を最前面に表示して ⌘N または ⌘T を押し、`delay` 秒待ってからコマンドを入力して Return キーを押します。「アクセシビリティ」の許可が必要です。待機中にフォーカスが移ると、コマンドは送信されません。

標準対応のターミナルと同じ名前のカスタムターミナルを定義すると、カスタムターミナルが優先されます。

## アクセス権

| アクセス権 | 必要な場面 | 許可する場所 |
|---|---|---|
| オートメーション | Terminal、iTerm、Ghostty でのコマンド実行 | システム設定 › プライバシーとセキュリティ › オートメーション |
| アクセシビリティ | Terminal と Seedmux の新規タブ、キー入力のシミュレーションを使うカスタムターミナル | システム設定 › プライバシーとセキュリティ › アクセシビリティ |

NeoShuttle が GitHub に接続するのは、アップデートの確認とダウンロードのときだけです。自動確認は**一般**でオフにできます。Seedmux の制御には、この Mac 上のインターフェイスを使います。アプリがデータを収集することはありません。

## ソースからビルド

Xcode と [XcodeGen](https://github.com/yonaskolb/XcodeGen)（`brew install xcodegen`）が必要です。Xcode プロジェクトは `project.yml` から生成するため、リポジトリには含まれていません。

```sh
git clone https://github.com/shaun17/NeoShuttle.git
cd NeoShuttle
xcodegen generate
open NeoShuttle.xcodeproj
```

### 署名

デフォルトではアドホック署名を使うので、デベロッパアカウントがなくてもビルドして実行できます。ただし、アドホック署名はビルドのたびに変わるため、macOS が「オートメーション」と「アクセシビリティ」の許可を繰り返し求めます。自分の証明書を使えば、これを避けられます。

```sh
cp Config/Signing.local.xcconfig.example Config/Signing.local.xcconfig
# Team ID と Bundle ID の接頭辞を記入します。このファイルはコミットされません。
```

### テスト

```sh
xcodebuild -project NeoShuttle.xcodeproj -scheme NeoShuttle test
```

プロジェクトを生成した後に `Scripts/test_localization_fallback.sh` を実行すると、アプリを起動せずに言語の選択とフォールバックを検証できます。

`NeoShuttleCore` には、純粋なロジック（設定の読み書き、ssh_config、エスケープとテンプレート、プロンプトの検出）がすべて含まれ、ユニットテストの対象になっています。`NeoShuttle` は、メニューバーアプリ、設定ウインドウ、各ターミナルのランチャーです。

### DMG の作成

```sh
Scripts/build_dmg.sh
```

`dist/` に `NeoShuttle-<バージョン>-development.dmg` と `.sha256` が作成されます。自分の Mac にインストールするためのものです。ほかの人に配布するには、Developer ID 証明書と `notarytool` のキーチェーンプロファイルが必要です。

```sh
RELEASE_MODE=developer-id NOTARY_KEYCHAIN_PROFILE=<プロファイル名> Scripts/build_dmg.sh
```

スクリプトはアプリに署名し、Apple の公証に提出して、公証チケットを添付します。途中で失敗すると、そこで停止します。

### アプリ内アップデート

アプリ内アップデートには [Sparkle](https://sparkle-project.org) を使っています。リリースビルドでは、署名付きの更新フィード `dist/appcast.xml` も作成されます。リリースのたびに、DMG と一緒に GitHub Release にアップロードしてください。アップロードしないと、インストール済みのアプリがアップデートを確認できなくなります。また、リリースごとに `project.yml` の `CURRENT_PROJECT_VERSION` を増やす必要があります。Sparkle はこの値でバージョンの新旧を判断します。

署名用の秘密鍵は公開者のログインキーチェーンにあり、対応する公開鍵は `project.yml` の `SUPublicEDKey` です。Debug ビルドはアップデートを確認しません。

### アイコン

アプリアイコンとメニューバーアイコンは、`Branding/` の元画像から生成します。

```sh
python3 Scripts/make-app-icon.py         # Pillow と numpy が必要
python3 Scripts/make-menu-bar-icon.py    # Pillow が必要
```

## 現在の制限

- Ghostty や Seedmux など一部のターミナルは、名前による外観の切り替えに対応していません。そのため、`theme` は Terminal と iTerm でのみ有効です。ほかのターミナルを使う場合、設定にテーマは表示されません。
- Seedmux には公開された外部インターフェイスがありません。NeoShuttle は、Seedmux がエージェントの連携用に提供しているローカル制御インターフェイスを使っているため、Seedmux の更新後にこの部分の修正が必要になることがあります。
- Warp は Launch Configuration でしかコマンドを実行できないため、常に新規ウインドウで開きます。
- 設定ウインドウから保存すると、設定ファイルの書式が整えられ、JSON5 のコメントは残りません。

## 謝辞

アイデアと設定ファイルの形式は、Trevor Fitzgerald 氏の [Shuttle](https://github.com/fitztrev/shuttle) に基づいています。英語とフランス語のローカライズは [@leto1210](https://github.com/leto1210) さんによるものです。

## ライセンス

[MIT](LICENSE)
