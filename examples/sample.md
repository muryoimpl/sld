---
title: sld で発表する
theme: default
paginate: true
footer: "sld sample deck"
---

# sld で発表する

## Markdown から 16:9 のスライドへ

<!-- p キーで発表者ビューを開けます。ノートはここに書きます。 -->

---

## sld とは

- Markdown を読み込んでブラウザでプレゼンテーション
- `---` でスライドを区切る
- frontmatter でタイトルやテーマを設定
- SpeakerDeck にアップロードできる PDF を出力

---

## 段階表示

`*` で書いたリストは 1 項目ずつ表示されます。

* → / ↓ で次の項目
* ← / ↑ で前の項目
* すべて表示したら次のスライドへ

<!--
- 実際にキーを押して見せる
- 発表者ビューでも段階表示の状態がわかる
-->

---

## コード

```ruby
deck = Sld::Deck.parse(File.read("deck.md"))
puts Sld::Renderer.new(deck).render
```

> Spinel でコンパイルすると単一バイナリになります。

---

## 表と画像

| コマンド | 内容 |
|:--|:--|
| `sld build` | HTML を出力 |
| `sld serve` | 自動リロード付きで表示 |
| `sld pdf` | 16:9 の PDF を出力 |

![Ruby h:200 center](images/ruby.svg)

---

![bg right:40% 60%](images/ruby.svg)

## 画像の配置

- `![w:400](a.png)` で大きさを指定
- `![center](a.png)` で中央寄せ
- `![bg](a.png)` で背景画像
- `![bg right:40%](a.png)` で右に画像、左に本文

---

![bg contain](images/ruby.svg)

<!-- 画像だけのページでは、ヘッダー・フッター・ページ番号を隠します。 -->

---

# ありがとうございました
