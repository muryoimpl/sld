# sld 実装タスク

完了したタスクは `[x]` にする。

## 1. 開発環境

- [x] Gemfile（rspec、rubocop、rubocop-rspec）、.rspec、spec/spec_helper.rb、.rubocop.yml を追加し bundle install

## 2. パーサー

- [x] Frontmatter: 先頭の `---` ブロックを Hash にする（文字列・数値・true/false）
- [x] Deck: frontmatter を分離し、`---` でスライドに分割する（fenced code 内の `---` は無視）
- [x] Inline: HTML escape、`code`、strong、em、del、link、image
- [x] Markdown: 段落、見出し h1–h6
- [x] Markdown: リスト（`-` / `*` / `1.`）、ネスト、`*` 項目の fragment 化
- [x] Markdown: fenced code（言語 class 付与）
- [x] Markdown: blockquote
- [x] Markdown: GFM table
- [x] Markdown: HTML コメント除去

## 3. HTML 生成

- [x] Assets: テーマ CSS（default / dark）と操作用 JS
- [x] Renderer: present モード（16:9 固定キャンバス、scale でフィット、ページ番号）
- [x] Renderer: print モード（@page 1280x720、fragment 全表示）
- [x] JS: →/↓ で次、←/↑ で前、fragment の段階表示、URL hash でページ保持、f で fullscreen

## 4. CLI

- [x] CLI: ARGV 解析と usage
- [x] CLI: `sld build deck.md [-o deck.html]`
- [x] examples/sample.md を作成し、ブラウザで表示と操作を確認

## 5. Server

- [x] Server: リクエスト処理（`/`、`/__mtime`、静的ファイル、パストラバーサル拒否）
- [x] Server: TCPServer ループと自動リロード
- [x] CLI: `sld serve deck.md [-p PORT]`

## 6. PDF

- [x] Pdf: Chrome 検出（SLD_CHROME、PATH、macOS）
- [x] Pdf: print HTML の一時出力と print-to-pdf 実行
- [x] CLI: `sld pdf deck.md [-o deck.pdf]`、16:9 のページサイズを確認

## 7. 仕上げ

- [x] Spinel でバイナリ化して build / pdf を確認
- [x] README.md に使い方と記法を記載

## 8. CSS / JS のファイル分離

- [x] CSS / JS を `assets/` の単独ファイルに切り出す
- [x] `script/embed_assets.rb` で `lib/sld/embedded_assets.rb` を生成し、同期を spec で検査する
- [x] 出力 HTML が変わらないこと、Spinel でバイナリ化できることを確認

## 9. 生成ファイルを git 管理から外す

- [x] `lib/sld/embedded_assets.rb` を `.gitignore` に追加し、git の管理から外す
- [x] `EmbedAssets.write`（内容が変わったときだけ書き込む）を追加し、spec_helper から呼んで rspec 実行時に自動生成する
- [x] `script/build` で生成と Spinel のコンパイルをまとめる

## 10. lang の既定値の変更

- [x] `SLD_LANG` で `<html lang>` の既定値を変更できるようにする（frontmatter の `lang` を優先）
- [x] README に変更例を記載し、usage に `SLD_LANG` を追加

## 11. PDF のページ番号

- [x] PDF 生成時（print モード）は `paginate` に関係なくページ番号を付ける

## 12. README

- [x] 記号の違うリストが 1 つにまとめられる不具合を修正（記号が変わったら別のリストにする）
- [x] 段階表示になるリスト記号の使い分けを README に追記

## 13. theme の既定値の変更

- [x] `SLD_THEME` で theme の既定値を変更できるようにする（frontmatter の `theme` を優先、未知のテーマ名は無視）
- [x] Renderer の既定値の引数を `env:` にまとめ、spec を環境変数に左右されないようにする
- [x] README に変更例を記載し、usage に `SLD_THEME` を追加
- [x] `SLD_THEME` を frontmatter の `theme` より優先するよう変更（`SLD_LANG` は従来どおり frontmatter 優先）
- [x] `SLD_LANG` も frontmatter の `lang` より優先するよう変更し、`SLD_THEME` と揃える

## 14. CSS ファイルによるテーマと github / github-dark テーマ

- [x] 組み込みテーマを `assets/themes/<name>.css` に 1 テーマ 1 ファイルで分け、`:root` の CSS 変数と上書きルールで書く形式にする
- [x] `script/embed_assets.rb` で `assets/themes/*.css` を埋め込み、名前からテーマの CSS を引けるようにする
- [x] Deck に Markdown ファイルのディレクトリを持たせる（`Deck.load`）
- [x] `Sld::Theme`: 組み込みテーマ名、または `.css` のパスからテーマを決める（`SLD_THEME` は実行ディレクトリ基準、frontmatter はデッキのディレクトリ基準、ファイルが無ければエラー）
- [x] Renderer: 選ばれたテーマの CSS だけを HTML に埋め込む
- [x] CLI / Server / Pdf を `Deck.load` に切り替え、serve はテーマ CSS の変更でも自動リロードする
- [x] `github` / `github-dark` テーマを追加
- [x] README にテーマの作り方と指定方法を記載し、ブラウザと PDF で表示を確認

## 15. コードのシンタックスハイライト

- [x] highlight.js（common 言語の配布版）とライセンスを `assets/vendor/` に同梱する
- [x] 生成スクリプトで highlight.js と初期化スクリプトを埋め込む
- [x] Renderer: 言語指定のあるコードブロックがあるときだけ、ブラウザ表示と PDF の両方に highlight.js を埋め込む（`</script` をエスケープ）
- [x] 言語指定のあるブロックだけをハイライトし、未知の言語は無視する
- [x] ハイライトの色を CSS 変数（`--hl-*`）で指定し、4 つの組み込みテーマに配色を入れる
- [x] README に使い方、テーマの変数、ライセンス表記を記載し、ブラウザと PDF で表示を確認

## 16. スピーカーノートと発表者ビュー

- [x] Markdown: HTML コメントの中身をノートとして集める（複数あれば連結、共通のインデントを除く）
- [x] Renderer: ブラウザ表示では各スライドに `<aside class="notes">` を出力し、PDF には出力しない
- [x] JS: `p` キーで発表者ビューのウィンドウを開く（現在のスライド、次のスライド、ノート、ページ、経過時間、現在時刻）
- [x] JS: 聴衆側と発表者ビューの操作を `postMessage` で同期する（どちらのウィンドウの再読み込み後も同期が戻る）
- [x] CSS: ノートを非表示にし、発表者ビューのレイアウトを作る
- [x] README に書き方と操作方法を記載し、ブラウザで同期と表示を確認

## 17. 画像のサイズ・配置

- [x] `Sld::Image`: 代替テキストのキーワード（`w:` / `width:` / `h:` / `height:` / `center` / `bg` と背景の指定）を解釈する。不正な値は代替テキストとして扱う
- [x] Inline: 通常の画像に大きさと中央寄せを反映する
- [x] Markdown: `bg` 画像だけの行を背景画像として集める
- [x] Renderer: 背景画像のレイヤーと、左右分割（`left` / `right` / `left:40%`）を出力する
- [x] CSS: 背景画像と左右分割のスタイル
- [x] README とサンプルに記法を追加し、ブラウザと PDF で表示を確認

## 18. スライド一覧

- [x] `o` キーでスライド一覧を開閉し、クリックか矢印キーと Enter で移動、Esc で閉じる
- [x] 数字を入力して Enter でそのページへ移動する（一覧を開いていなくても使える）
- [x] 発表者ビューでも使え、移動すると聴衆側の画面も同期する
- [x] 一覧を開いているときも、数字 + Enter でそのページへ移動する（入力中は該当するサムネイルを選択する）
- [x] README に操作を記載し、ブラウザで確認

## 19. はみ出しの検出

- [x] JS: 各スライドの内容が 1280×720 を超えているかを測り、印を付ける
- [x] `sld serve`、発表者ビュー、スライド一覧ではみ出しを表示する（build した HTML の発表画面には出さない）
- [x] `sld pdf`: Chrome で描画した DOM からはみ出したスライドを調べ、警告を出す
- [x] README に記載し、ブラウザと PDF で確認

## 20. CI とリリース

- [x] `Sld::VERSION`（0.1.0）を追加し、`sld --version` / `sld version` で表示する
- [x] Spinel のビルドを composite action にまとめる（動作を確認したコミットに固定し、ビルド結果をキャッシュする）
- [x] CI: push / PR で rspec と RuboCop、Linux で Spinel バイナリを作り build / pdf を試す
- [x] リリース: `v*` タグの push で、タグとバージョンの一致を確認し、Linux x86_64 のバイナリを GitHub Release に添付する
- [x] README にインストール方法とリリース手順を記載する
- [x] GitHub Actions 上で CI が通ることを確認（smoke test と Spinel のキャッシュ保存を含む）
- [x] action をコミットハッシュで指定し、Dependabot（github-actions、週次、composite action を含む）を設定する

## 21. ヘッダー・フッター

- [x] Renderer: frontmatter の `header` / `footer` を全スライドに出力する（インラインの Markdown を使える）
- [x] CSS: ヘッダーを左上、フッターを左下に表示する（ページ番号は右下のまま）
- [x] JS: はみ出しの判定からヘッダー・フッターを除く
- [x] README とサンプルに記載し、ブラウザと PDF で確認

## 22. はみ出したときの自動縮小

- [x] CSS: スライド内の文字サイズを em にそろえ、スライドの font-size だけで全体を縮小できるようにする（見た目は変えない）
- [x] JS: はみ出したスライドは収まるまで文字サイズを下げる（下限は 60%）。下限でも収まらなければはみ出しとして扱う
- [x] Renderer: frontmatter の `fit: false` で自動縮小を無効にする
- [x] README に記載し、ブラウザと PDF で確認

## 23. 全画面画像のページ

- [x] Renderer: 文字のない `bg` 画像だけのスライドには、ヘッダー・フッター・ページ番号を出力しない（PDF でも同じ）
- [x] README に記載し、ブラウザと PDF で確認

## 24. 雛形の作成（`sld new`）

- [x] `Sld::TEMPLATE`: frontmatter と見本のスライド（段階表示、ノート、コード）を持つ雛形。そのまま描画でき、はみ出さない
- [x] CLI: `sld new <deck.md>` で雛形を書き出す。既存のファイルは上書きせず、ディレクトリがなければエラーにする
- [x] Spinel のバイナリでも動くことを smoke test で確認する
- [x] README（英語・日本語）と usage に記載する

## 25. はみ出した画像の縮小

- [x] CSS: 大きさを指定していない画像の最大の高さを CSS 変数で変えられるようにする（既定は 520px のまま）
- [x] JS: はみ出したスライドは、文字より先に画像を縮める（下限は 40%）。それでも収まらなければ文字を縮める
- [x] README（英語・日本語）に記載し、ブラウザと PDF で確認

## 26. build での画像の埋め込み

- [x] `Image::CONTENT_TYPES`: 画像の MIME type を `Server` から移し、両方で使う
- [x] `ImageEmbedder`: スライド HTML の `<img src>` と背景の `url()` にあるローカル画像を data URI（Base64 は Spinel 向けに `getbyte` で実装）に置き換える。URL はそのまま、見つからない・未対応の画像は警告して参照のまま残す
- [x] Renderer / CLI: `sld build` で既定で埋め込み、`--no-embed` で参照のまま残す。警告は stderr に出し exit 0
- [x] README（英語・日本語）と usage に記載し、別ディレクトリに出した HTML でブラウザ表示を確認
