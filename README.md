# sld

Markdown からブラウザで動く 16:9 のスライドを生成し、SpeakerDeck などにアップロードできる PDF も出力する CLI です。Ruby の標準ライブラリだけで書かれており、[Spinel](https://github.com/matz/spinel) で単一バイナリにできます。

## 使い方

```sh
sld build deck.md [-o deck.html]   # 単一の HTML を出力
sld serve deck.md [-p 4567]        # http://localhost:4567/ で表示。保存すると自動リロード
sld pdf   deck.md [-o deck.pdf]    # headless Chrome で 16:9 の PDF を出力
```

CRuby で実行する場合は、先に `ruby script/embed_assets.rb` で CSS / JS を埋め込んだファイルを生成してから `ruby bin/sld build examples/sample.md` のように実行します。

### PDF 出力

`sld pdf` は Chrome / Chromium を headless で起動して PDF を生成します。1 スライドが 1 ページ（1280×720px = 960×540pt、16:9）になり、段階表示の項目はすべて表示された状態で出力されます。

Chrome は次の順に探します。

1. 環境変数 `SLD_CHROME`
2. `PATH` 上の `google-chrome-stable`、`google-chrome`、`chromium`、`chromium-browser`、`chrome`
3. `/Applications/Google Chrome.app/Contents/MacOS/Google Chrome`

## 操作

| キー | 動作 |
|:--|:--|
| → / ↓ / PageDown / Space / Enter / クリック | 次へ（未表示の段階表示項目があれば 1 つ表示） |
| ← / ↑ / PageUp / Backspace | 前へ（表示済みの段階表示項目があれば 1 つ隠す） |
| Home / End | 最初 / 最後のスライド |
| f | フルスクリーン切り替え |

現在のページは URL の `#3` のような hash に保持されます。

## 記法

```markdown
---
title: 発表タイトル
theme: default
paginate: true
---

# タイトルスライド

## サブタイトル

---

## 2 枚目

- 通常のリスト
* `*` のリストは 1 項目ずつ表示（段階表示）
1) `1)` の番号付きリストも段階表示
```

- ファイル先頭の `---` で囲んだブロックは frontmatter
- 以降の `---` だけの行でスライドを区切る（コードブロック内は除く）
- 見出しだけのスライドは中央寄せで表示

### frontmatter

| キー | 値 | 既定値 |
|:--|:--|:--|
| `title` | HTML の `<title>` | `sld` |
| `theme` | `default` / `dark` | `default` |
| `paginate` | `true` で右下にページ番号 | `false` |
| `lang` | `<html lang>` | `ja` |

### 対応する Markdown

- 見出し（`#`〜`######`）、段落（改行はそのまま改行として表示）
- リスト（`-` / `+` / `*` / `1.` / `1)`、インデントでネスト）
- fenced code（```` ``` ```` / `~~~`、言語名は `language-xxx` class になる）
- 引用、GFM の表（`:--` / `:-:` / `--:` で揃え指定）
- inline: `code`、`**strong**`、`*em*`、`~~del~~`、リンク、画像
- `<!-- -->` のコメントは出力しない

画像などの相対パスは Markdown ファイルのあるディレクトリを基準に解決されます。

## Spinel でバイナリ化

```sh
git clone https://github.com/matz/spinel
cd spinel && make deps && make && cd -
SPINEL=spinel/bin/spinel script/build      # ./sld を出力（script/build PATH で出力先を指定）
./sld build examples/sample.md
```

`script/build` は `assets/` から `lib/sld/embedded_assets.rb` を生成してから Spinel でコンパイルします。`spinel` が PATH にあれば `SPINEL` は不要です。

生成されたバイナリの実行時依存は libc と libm だけです。Spinel でコンパイルできるよう、gem・`IO.popen`・`eval` や動的なメタプログラミングは使っていません。

## 開発

```sh
bundle install
bundle exec rspec
bundle exec rubocop lib/ spec/ bin/ script/
```

### CSS / JS の編集

スタイルと操作用スクリプトは `assets/` にあります。

| ファイル | 用途 |
|:--|:--|
| `assets/base.css` | スライド共通のスタイルとテーマ |
| `assets/present.css` | ブラウザ表示（16:9 のフィット、段階表示） |
| `assets/print.css` | PDF 出力 |
| `assets/present.js` | キー操作、段階表示、ページ保持 |
| `assets/live_reload.js` | `sld serve` の自動リロード |

Spinel のバイナリに同梱するため、これらは `lib/sld/embedded_assets.rb` に文字列定数として埋め込みます。このファイルは生成物なので git では管理していません。

- `bundle exec rspec` と `script/build` は実行のたびに自動で生成し直す
- `ruby bin/sld` を直接実行する場合は、`assets/` を編集した後に `ruby script/embed_assets.rb` を実行する
