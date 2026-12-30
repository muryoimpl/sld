# sld

[English](README.md) | 日本語

Markdown から 16:9 のスライドを作ってブラウザで発表し、SpeakerDeck などにアップロードできる PDF も出力できる CLI です。Ruby の標準ライブラリだけで書かれているので、[Spinel](https://github.com/matz/spinel) で単一のバイナリにコンパイルできます。

## インストール

Linux x86_64 用のバイナリを [Releases](https://github.com/muryoimpl/sld/releases) からダウンロードしてください。Ubuntu 24.04 でビルドしており、glibc 2.39 以降が必要です。

```sh
gh release download --repo muryoimpl/sld --pattern '*linux-x86_64.tar.gz*'
sha256sum -c sld-*-linux-x86_64.tar.gz.sha256
tar xzf sld-*-linux-x86_64.tar.gz
install sld-*-linux-x86_64/sld ~/.local/bin/
sld --version
```

その他の環境では、[Spinel でビルドする](#spinel-でバイナリを作る)か、CRuby で実行してください。

## 使い方

```sh
sld new   deck.md                  # 雛形からデッキを作る
sld build deck.md [-o deck.html]   # 1 つの HTML ファイルを書き出す
sld serve deck.md [-p 4567]        # http://localhost:4567/ で表示し、保存すると再読み込みする
sld pdf   deck.md [-o deck.pdf]    # headless Chrome で 16:9 の PDF を出力する
```

CRuby で実行するときは、先に `ruby script/embed_assets.rb` で CSS と JS を埋め込んだファイルを生成してから、`ruby bin/sld build examples/sample.md` のように実行します。

`sld build` は、スライド、背景、ヘッダー・フッターから参照しているローカルの画像を data URI（Base64）として埋め込みます。HTML ファイルをどこに置いても、1 ファイルだけで画像が表示されます。埋め込むのは PNG、JPEG、GIF、SVG、WebP で、`https://...` などの URL はそのまま残します。見つからない画像や他の形式の画像は、`Warning: image not found: images/a.png` のように警告してパスのまま残し、HTML は書き出します。画像と同じ場所に置いて HTML を小さくしたいときなどは、`--no-embed` を付けるとすべての画像をパスのまま残します。

`sld new` は、frontmatter、段階表示、スピーカーノート、コードを含む見本のデッキを書き出します。書き始めの雛形として使ってください。既存のファイルは上書きせず、書き出し先のディレクトリはあらかじめ作っておく必要があります。

### PDF の出力

`sld pdf` は Chrome / Chromium を headless モードで起動して PDF を生成します。1 枚のスライドが 1 ページ（1280×720px = 960×540pt、16:9）になり、段階表示の項目はすべて表示され、`paginate` の設定にかかわらずページ番号が付きます。スピーカーノートは含まれません。

`sld pdf` は収まらないスライドを縮小し、それでもはみ出すスライドについて警告を出します（[自動縮小とはみ出しの検出](#自動縮小とはみ出しの検出)を参照）。

```
sld: warning: slide 4 overflows the 16:9 frame
```

Chrome は次の順に探します。

1. 環境変数 `SLD_CHROME`
2. `PATH` 上の `google-chrome-stable`、`google-chrome`、`chromium`、`chromium-browser`、`chrome`
3. `/Applications/Google Chrome.app/Contents/MacOS/Google Chrome`

## 操作

| キー | 動作 |
|:--|:--|
| → / ↓ / PageDown / Space / Enter / クリック | 次へ（隠れている段階表示の項目があれば、次の項目を表示） |
| ← / ↑ / PageUp / Backspace | 前へ（表示済みの段階表示の項目があれば、最後の項目を隠す） |
| Home / End | 最初 / 最後のスライド |
| f | 全画面表示の切り替え |
| p | 発表者ビューを新しいウィンドウで開く |
| o | スライド一覧を開く |
| 数字キーのあとに Enter | そのページへ移動（例：`1` `2` Enter で 12 ページ） |

表示中のページは `#3` のように URL のハッシュに記録されます。

### スライド一覧

`o` キーで全スライドをサムネイルで表示します。表示中のスライドは灰色の枠、選択中のスライドは青い枠で示されます。

- サムネイルをクリックするか、矢印キーで選んで Enter を押すと、そのスライドへ移動します
- ページ番号を入力して Enter を押すと、そのページへ移動します。入力中は該当するサムネイルが選択されます
- Esc か `o` で閉じます
- 発表者ビューでも使え、そこで移動すると聴衆側のウィンドウも移動します

### 自動縮小とはみ出しの検出

sld は、段階表示の項目をすべて表示した状態で、各スライドの内容がスライドの余白の内側に収まっているかを調べます。

- 収まらないスライドは、収まるまで縮小します。文字の大きさを保つため、大きさを指定していない画像を先に縮めます（下限は画像の最大の高さの 40%）
- それでも収まらなければ文字を縮めます。すべての文字サイズが一緒に縮み、下限はテーマの文字サイズの 60% です。大きさを指定した画像は縮みません
- 60% でも収まらないスライドは、はみ出しとして扱います
- `sld serve`、発表者ビュー、スライド一覧では、はみ出したスライドに赤い枠と「Overflow」のラベルが付きます
- `sld build` で作った HTML で発表するときは、ラベルは表示されません
- `sld pdf` は、はみ出したスライドごとに警告を出します
- frontmatter に `fit: false` を書くと縮小しなくなり、収まらないスライドはすべてはみ出しとして報告されます

独自のテーマを書くときは、`.slide` の中の文字サイズを `em` で指定してください。そうすればスライドと一緒に縮小されます。

### 発表者ビュー

`p` キーで発表者ビューを新しいウィンドウで開きます。そのウィンドウを手元の画面に移し、元のウィンドウを聴衆に見せます。

- 現在のスライド、次のスライド、[スピーカーノート](#スピーカーノート)、ページ番号、経過時間、現在時刻を表示します
- 現在のスライドでまだ表示していない項目は、薄く表示されます
- 2 つのウィンドウは同期します。どちらで移動しても、もう一方も移動します。片方を再読み込みしても同期は続きます
- 経過時間をクリックするとリセットされます
- `sld serve` でも、`sld build` で作った HTML を直接開いた場合でも使えます

## 書き方

```markdown
---
title: 発表タイトル
theme: default
paginate: true
---

# タイトルスライド

## サブタイトル

---

## 2 枚目のスライド

- 通常のリスト
* `*` のリストの項目は 1 つずつ表示される（段階表示）
1) `1)` で書いた番号付きリストも段階表示になる
```

- ファイル先頭の `---` で囲まれたブロックが frontmatter です
- それ以降は、`---` だけの行でスライドを区切ります（コードブロックの中は除く）
- 見出しだけのスライドは中央寄せで表示されます

### スピーカーノート

スライド内の HTML コメントは、そのスライドのスピーカーノートになります。ノートは[発表者ビュー](#発表者ビュー)にだけ表示され、スライドや PDF には出ません。

```markdown
## アジェンダ

- 背景
- デモ

<!--
背景は短めに。
- 10 分までにデモを見せる
-->
```

- ノートにはリストや `code` などの Markdown を使えます
- 1 枚のスライドに複数のコメントがあれば、順に連結されます
- コードブロック内の `<!-- -->` はコードであり、ノートにはなりません

### 段階表示のリスト

すべてのリストが 1 項目ずつ表示されるわけではありません。リストの記号で表示のしかたが決まります。

| 記号 | 動作 |
|:--|:--|
| `-` / `+` | スライドを開いた時点で全項目を表示 |
| `*` | → / ↓ を押すたびに 1 項目ずつ表示 |
| `1.` | スライドを開いた時点で全項目を表示 |
| `1)` | → / ↓ を押すたびに 1 項目ずつ表示 |

```markdown
- これらの項目は
- まとめて表示される

* これらの項目は
* 1 つずつ表示される

1. 番号付きで、まとめて
2. 通常のリストと同じように表示される

1) 番号付きで、
2) 1 つずつ表示される
```

スライドの項目をすべて表示したあとにキーを押すと、次のスライドへ進みます。戻るときは、逆順に 1 項目ずつ隠れます。PDF では段階表示の項目は常にすべて表示されます。

### frontmatter

| キー | 値 | 既定値 |
|:--|:--|:--|
| `title` | HTML の `<title>` | `sld` |
| `theme` | 組み込みテーマの名前、または CSS ファイルのパス（[テーマ](#テーマ)を参照。`SLD_THEME` が優先） | `default` |
| `paginate` | `true` でブラウザでも右下にページ番号を表示（PDF には常に付く） | `false` |
| `header` | 全スライドの左上に表示する文字（`**太字**`、リンク、画像などのインラインの Markdown を使える） | なし |
| `footer` | 全スライドの左下に表示する文字（インラインの Markdown を使える） | なし |
| `fit` | `false` で収まらないスライドの縮小をやめる（[自動縮小とはみ出しの検出](#自動縮小とはみ出しの検出)を参照） | `true` |
| `lang` | `<html lang>`（`SLD_LANG` が優先） | `ja` |

### 環境変数でテーマと言語を指定する

`SLD_THEME` と `SLD_LANG` は、どのデッキでも `theme` と `lang` より優先されます。デッキを編集せずに、発表時に切り替えたいときに便利です。

| 設定 | 決まる順序 |
|:--|:--|
| `theme` | `SLD_THEME`、frontmatter の `theme`、`default` の順 |
| `lang` | `SLD_LANG`、frontmatter の `lang`、`ja` の順 |

空の値は無視されます。知らないテーマ名も無視され、次の候補が使われます。`SLD_THEME` には CSS ファイルのパスも指定でき、カレントディレクトリからの相対パスとして扱われます。

```sh
# 1 回のコマンドだけ
SLD_THEME=dark SLD_LANG=en sld serve deck.md

# シェルのすべてのコマンドで（~/.bashrc や ~/.zshrc など）
export SLD_THEME=dark
export SLD_LANG=en
```

シェルで export すると、すべてのデッキの `theme` と `lang` が上書きされることに注意してください。1 つのデッキだけで設定したいときは、環境変数は設定せずに frontmatter を使います。

```markdown
---
theme: dark
lang: en
---
```

### テーマ

次のテーマが組み込まれています。

| 名前 | 見た目 |
|:--|:--|
| `default` | 白い背景に赤い見出し |
| `dark` | 暗い背景に赤い見出し |
| `github` | GitHub のライトな Markdown のスタイル |
| `github-dark` | GitHub のダークな Markdown のスタイル |

#### 独自の CSS を使う

`theme` には、名前の代わりに CSS ファイルのパスも指定できます。CSS は生成される HTML と PDF に埋め込まれます。

```markdown
---
theme: ./my-theme.css
---
```

- frontmatter のパスは Markdown ファイルからの相対パス、`SLD_THEME` のパスはカレントディレクトリからの相対パスです
- 値は `.css` で終わる必要があります。ファイルが存在しなければ、sld は `Theme file not found` で終了します
- `sld serve` は、テーマファイルが変わったときにも再読み込みします
- CSS はページに埋め込まれるので、CSS 内の `url()` は Markdown ファイルからの相対パスとして解決されます

テーマでは、`:root` に次の CSS 変数を設定します。

```css
:root {
  --bg: #fdf6e3;       /* スライドの背景 */
  --fg: #586e75;       /* 文字 */
  --accent: #cb4b16;   /* h1、h2 の下線、リンク */
  --muted: #93a1a1;    /* ページ番号、取り消し線、タイトルスライドのサブタイトル */
  --code-bg: #eee8d5;  /* コードと表の見出しの背景 */
  --code-fg: #586e75;  /* コードの文字 */
  --border: #d3cbb7;   /* 表の罫線、引用の縦線 */
  --quote: #657b83;    /* 引用の文字 */
}
```

コードのハイライトの色も同じように設定します。省略した色は、上の色のいずれかが使われます。

```css
:root {
  --hl-keyword: #859900;   /* キーワード（省略時は --accent） */
  --hl-string: #2aa198;    /* 文字列（--fg） */
  --hl-number: #d33682;    /* 数値とリテラル（--accent） */
  --hl-comment: #93a1a1;   /* コメント（--muted） */
  --hl-title: #268bd2;     /* 関数名とセクション名（--fg） */
  --hl-type: #b58900;      /* 型、クラス、組み込み（--accent） */
  --hl-variable: #cb4b16;  /* 変数、属性、引数（--fg） */
  --hl-meta: #6c71c4;      /* プリプロセッサとメタ情報（--muted） */
}
```

テーマは sld 自身のスタイルのあとに読み込まれるので、ほかのルールも続けて書けます。各スライドは `1280×720` の `section.slide` で、見出しだけのスライドには `lead` クラスも付きます。

```css
.slide h1 { color: var(--fg); }
.slide.lead { background: linear-gradient(135deg, #fdf6e3, #eee8d5); }
```

[`assets/themes/`](assets/themes/) の組み込みテーマも同じ書き方なので、コピーして出発点にできます。

### 対応している Markdown

- 見出し（`#` から `######`）と段落（改行はそのまま改行になる）
- リスト（`-` / `+` / `*` / `1.` / `1)`、インデントで入れ子）
- フェンスで囲んだコード（```` ``` ```` / `~~~`）。言語を指定するとハイライトされる（[コードのハイライト](#コードのハイライト)を参照）
- 引用と GFM の表（`:--` / `:-:` / `--:` で揃え）
- インライン：`code`、`**強調**`、`*強調*`、`~~取り消し~~`、リンク、画像（[画像の大きさと配置](#画像の大きさと配置)を参照）
- `<!-- -->` のコメントはスピーカーノートになり、スライドには表示されない

画像のパスなどの相対パスは、Markdown ファイルのディレクトリを基準に解決されます。

### 画像の大きさと配置

[Marp](https://marp.app/) と同じように、画像の代替テキストにスペース区切りでオプションを書きます。オプション以外の語は代替テキストとして残ります。

| 書き方 | 結果 |
|:--|:--|
| `![w:400](a.png)` / `![width:400px](a.png)` | 幅（単位がなければ `px`。`%`、`em`、`rem`、`vw`、`vh` も使える） |
| `![h:300](a.png)` / `![height:50%](a.png)` | 高さ |
| `![Logo w:200 center](a.png)` | 左右中央に配置（sld 独自の拡張） |
| `![bg](a.png)` | スライド全体を覆う背景画像 |
| `![bg contain](a.png)` / `![bg fit](a.png)` | スライドに収まる背景画像 |
| `![bg auto](a.png)` / `![bg 50%](a.png)` | 元の大きさ、または拡大縮小した背景画像 |
| `![bg left](a.png)` / `![bg right](a.png)` | スライドの半分に画像、もう半分に本文 |
| `![bg right:40%](a.png)` | スライドの右 40% に画像 |

```markdown
![bg right:40% contain](images/photo.png)

## 2 段組み

- 本文は左側に寄る
- 画像は右側に表示される
```

- 背景画像は、`bg` 画像だけの行から集めます。文字と同じ行に書いた `bg` 画像は通常の画像として表示されます
- 1 枚のスライドに背景画像が複数あれば、横に並べます
- 背景画像は PDF にも出力されます
- 文字がなく背景画像だけのスライドは全画面画像のページになり、ブラウザでも PDF でも[ヘッダー・フッター](#frontmatter)とページ番号を表示しません。スピーカーノートは文字に数えません

### コードのハイライト

言語名を付けたコードブロックは、ブラウザでも PDF でも [highlight.js](https://highlightjs.org/) でハイライトされます。

````markdown
```ruby
puts "Hello"
```
````

- `ruby`、`javascript`、`typescript`、`python`、`go`、`rust`、`java`、`c`、`cpp`、`bash`、`shell`、`sql`、`json`、`yaml`、`html` / `xml`、`css`、`diff`、`markdown` など、よく使われる言語に対応しています
- 言語のないコードブロックや、対応していない言語のコードブロックは、そのまま表示されます
- highlight.js は sld に同梱されているので、ネットワークには接続しません。言語付きのコードブロックがあるデッキにだけ埋め込まれます
- 色はテーマで決まります（[独自の CSS を使う](#独自の-css-を使う)の `--hl-*` 変数を参照）

## Spinel でバイナリを作る

```sh
git clone https://github.com/matz/spinel
git -C spinel checkout 5b41c52d31ff0087a7aa192122680daade9e6e77   # CI で使っているコミット
cd spinel && make deps && make && cd -
SPINEL=spinel/bin/spinel script/build      # ./sld を書き出す（script/build にパスを渡すと変更できる）
./sld build examples/sample.md
```

`script/build` は `assets/` から `lib/sld/embedded_assets.rb` を生成してから、Spinel でコンパイルします。`spinel` が `PATH` にあれば `SPINEL` は不要です。

`script/smoke_test ./sld` はバイナリを検査します。バージョン、CRuby と同じ HTML を書き出すこと、PDF を出力できることを確かめます。

できたバイナリが実行時に依存するのは libc と libm だけです。Spinel でコンパイルできるように、sld は gem、`IO.popen`、`eval`、動的なメタプログラミングを使いません。

## 開発

```sh
bundle install
bundle exec rspec
bundle exec rubocop lib/ spec/ bin/ script/
```

### CI とリリース

GitHub Actions で次のワークフローを実行します。

| ワークフロー | タイミング | 内容 |
|:--|:--|:--|
| `CI` | `main` への push と pull request | spec と RuboCop を実行し、Spinel でバイナリをビルドして `script/smoke_test` を実行 |
| `Release` | `v*` タグの push | タグが `Sld::VERSION` と一致するかを確かめ、spec を実行し、バイナリをビルドして smoke test を行い、`sld-<version>-linux-x86_64.tar.gz` とその SHA-256 を GitHub Release に添付 |

Spinel は 1 つのコミットに固定され（両方のワークフローの `SPINEL_REF`）、ビルド結果はキャッシュされます。コミットを更新するときは、両方のファイルを意図して書き換えてください。

action はコミットハッシュで指定し、バージョンをコメントに書いています。Dependabot（`.github/dependabot.yml`）が `.github/actions/setup-spinel` の composite action も含めて週に 1 回確認し、ハッシュとコメントの両方を更新する pull request を 1 つにまとめて作ります。

新しいバージョンをリリースするには、次のようにします。

1. `lib/sld/version.rb` の `Sld::VERSION` を更新してコミットする
2. そのコミットにタグを付けて push する

   ```sh
   git tag v0.1.0
   git push origin v0.1.0
   ```

### CSS / JS の編集

スタイルとスクリプトは `assets/` にあります。

| ファイル | 役割 |
|:--|:--|
| `assets/base.css` | スライド共通のスタイル |
| `assets/themes/*.css` | 組み込みテーマ（ファイル名がテーマ名） |
| `assets/present.css` | ブラウザでの発表（16:9 への合わせ込み、段階表示） |
| `assets/print.css` | PDF の出力 |
| `assets/present.js` | キー操作、段階表示、ページの記録 |
| `assets/presenter.css` | 発表者ビューのレイアウト、スピーカーノートを隠す |
| `assets/presenter.js` | 発表者ビューと、聴衆側のウィンドウとの同期 |
| `assets/overview.css` / `assets/overview.js` | スライド一覧と、番号でのページ移動 |
| `assets/overflow.css` / `assets/overflow.js` | 自動縮小、はみ出しの検出とラベル |
| `assets/live_reload.js` | `sld serve` の自動再読み込み |
| `assets/highlight_init.js` | 言語付きのコードブロックに highlight.js を適用 |
| `assets/vendor/highlight.min.js` | highlight.js 11.11.1（cdnjs の common languages 版） |

Spinel のバイナリに同梱するため、これらは `lib/sld/embedded_assets.rb` に文字列定数として埋め込まれます。このファイルは生成物なので git では管理していません。

- `bundle exec rspec` と `script/build` は実行のたびに再生成します
- `ruby bin/sld` を直接実行するときは、`assets/` を編集したあとに `ruby script/embed_assets.rb` を実行してください

組み込みテーマを追加するには、`assets/themes/<name>.css` を置いて再生成します。テーマ名に使えるのは英小文字、数字、ハイフンです。

## サードパーティのライセンス

sld は [highlight.js](https://github.com/highlightjs/highlight.js) 11.11.1 を同梱しています。highlight.js は BSD 3-Clause License で提供されており、ライセンスは [`assets/vendor/highlight.js.LICENSE`](assets/vendor/highlight.js.LICENSE) にあります。sld のバイナリと、コードブロックを含むデッキから生成した HTML には highlight.js が含まれるので、再配布するときはこの表記を残してください。
