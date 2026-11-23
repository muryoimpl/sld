---
title: sld で発表する
theme: default
paginate: true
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

![Ruby](images/ruby.svg)

---

# ありがとうございました
