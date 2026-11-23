# sld

A CLI that turns Markdown into 16:9 slides you present in the browser, and exports PDFs you can upload to SpeakerDeck and similar services. It is written using only the Ruby standard library, so it can be compiled into a single binary with [Spinel](https://github.com/matz/spinel).

## Usage

```sh
sld build deck.md [-o deck.html]   # Write a single HTML file
sld serve deck.md [-p 4567]        # Serve at http://localhost:4567/ and reload on save
sld pdf   deck.md [-o deck.pdf]    # Export a 16:9 PDF with headless Chrome
```

To run it with CRuby, first generate the file that embeds the CSS and JS with `ruby script/embed_assets.rb`, then run a command such as `ruby bin/sld build examples/sample.md`.

### PDF export

`sld pdf` starts Chrome / Chromium in headless mode to generate the PDF. Each slide becomes one page (1280×720px = 960×540pt, 16:9), all step-by-step items are shown, and page numbers are always added regardless of `paginate`.

Chrome is looked up in this order:

1. The `SLD_CHROME` environment variable
2. `google-chrome-stable`, `google-chrome`, `chromium`, `chromium-browser`, or `chrome` on `PATH`
3. `/Applications/Google Chrome.app/Contents/MacOS/Google Chrome`

## Controls

| Key | Action |
|:--|:--|
| → / ↓ / PageDown / Space / Enter / Click | Next (reveals the next step-by-step item if any are hidden) |
| ← / ↑ / PageUp / Backspace | Previous (hides the last revealed step-by-step item if any) |
| Home / End | First / last slide |
| f | Toggle fullscreen |

The current page is kept in the URL hash, such as `#3`.

## Syntax

```markdown
---
title: My Talk
theme: default
paginate: true
---

# Title slide

## Subtitle

---

## Second slide

- A regular list
* Items in a `*` list appear one at a time (step-by-step)
1) Ordered lists written with `1)` are step-by-step too
```

- A block enclosed by `---` at the top of the file is the frontmatter
- After that, a line containing only `---` separates slides (except inside code blocks)
- Slides that contain only headings are centered

### Step-by-step lists

Not every list is revealed one item at a time. The list marker decides how each list appears.

| Marker | Behavior |
|:--|:--|
| `-` / `+` | All items are shown when the slide opens |
| `*` | Items appear one at a time as you press → / ↓ |
| `1.` | All items are shown when the slide opens |
| `1)` | Items appear one at a time as you press → / ↓ |

```markdown
- These items are
- all shown at once

* These items appear
* one at a time

1. Numbered, shown at once
2. like a regular list

1) Numbered, appearing
2) one at a time
```

Once all items on a slide are shown, the next key press moves to the next slide. Going back hides the items one at a time in reverse order. Step-by-step items are always shown in exported PDFs.

### Frontmatter

| Key | Value | Default |
|:--|:--|:--|
| `title` | The HTML `<title>` | `sld` |
| `theme` | `default` / `dark` (overridden by `SLD_THEME`) | `default` |
| `paginate` | `true` shows page numbers at the bottom right in the browser (PDFs always have them) | `false` |
| `lang` | `<html lang>` | `SLD_LANG`, or `ja` if unset |

### Theme and lang from environment variables

`theme` and `lang` can also be set with environment variables. They are resolved in different orders:

| Setting | Resolved in this order |
|:--|:--|
| `theme` | `SLD_THEME`, then `theme` in the frontmatter, then `default` |
| `lang` | `lang` in the frontmatter, then `SLD_LANG`, then `ja` |

`SLD_THEME` overrides the theme of any deck, which is handy for switching themes when you present. Unknown theme names are ignored, and the next value in the order is used.

`SLD_LANG` only sets the default for decks that do not specify `lang`.

```sh
# Present any deck with the dark theme
SLD_THEME=dark sld serve deck.md

# Use en for decks without lang, in every shell (e.g. in ~/.bashrc or ~/.zshrc)
export SLD_LANG=en
```

To set them for a single deck, use the frontmatter:

```markdown
---
theme: dark
lang: en
---
```

### Supported Markdown

- Headings (`#` to `######`) and paragraphs (line breaks are kept as line breaks)
- Lists (`-` / `+` / `*` / `1.` / `1)`, nested by indentation)
- Fenced code (```` ``` ```` / `~~~`; the language name becomes a `language-xxx` class)
- Blockquotes and GFM tables (alignment with `:--` / `:-:` / `--:`)
- Inline: `code`, `**strong**`, `*em*`, `~~del~~`, links, and images
- `<!-- -->` comments are not rendered

Relative paths, such as image paths, are resolved against the directory of the Markdown file.

## Building a binary with Spinel

```sh
git clone https://github.com/matz/spinel
cd spinel && make deps && make && cd -
SPINEL=spinel/bin/spinel script/build      # Writes ./sld (pass a path to script/build to change it)
./sld build examples/sample.md
```

`script/build` generates `lib/sld/embedded_assets.rb` from `assets/` and then compiles with Spinel. If `spinel` is on `PATH`, `SPINEL` is not needed.

The resulting binary depends only on libc and libm at runtime. To stay compilable with Spinel, sld does not use gems, `IO.popen`, `eval`, or dynamic metaprogramming.

## Development

```sh
bundle install
bundle exec rspec
bundle exec rubocop lib/ spec/ bin/ script/
```

### Editing CSS / JS

Styles and scripts live in `assets/`.

| File | Purpose |
|:--|:--|
| `assets/base.css` | Common slide styles and themes |
| `assets/present.css` | Browser presentation (16:9 fitting, step-by-step items) |
| `assets/print.css` | PDF export |
| `assets/present.js` | Keyboard controls, step-by-step items, page tracking |
| `assets/live_reload.js` | Live reload for `sld serve` |

To bundle them into the Spinel binary, they are embedded as string constants in `lib/sld/embedded_assets.rb`. That file is generated, so it is not tracked by git.

- `bundle exec rspec` and `script/build` regenerate it on every run
- When running `ruby bin/sld` directly, run `ruby script/embed_assets.rb` after editing `assets/`
