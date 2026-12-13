# sld

English | [日本語](README.ja.md)

A CLI that turns Markdown into 16:9 slides you present in the browser, and exports PDFs you can upload to SpeakerDeck and similar services. It is written using only the Ruby standard library, so it can be compiled into a single binary with [Spinel](https://github.com/matz/spinel).

## Installation

Download the binary for Linux x86_64 from [Releases](https://github.com/muryoimpl/sld/releases). It is built on Ubuntu 24.04 and needs glibc 2.39 or later.

```sh
gh release download --repo muryoimpl/sld --pattern '*linux-x86_64.tar.gz*'
sha256sum -c sld-*-linux-x86_64.tar.gz.sha256
tar xzf sld-*-linux-x86_64.tar.gz
install sld-*-linux-x86_64/sld ~/.local/bin/
sld --version
```

On other platforms, [build it with Spinel](#building-a-binary-with-spinel) or run it with CRuby.

## Usage

```sh
sld new   deck.md                  # Create a deck from a template
sld build deck.md [-o deck.html]   # Write a single HTML file
sld serve deck.md [-p 4567]        # Serve at http://localhost:4567/ and reload on save
sld pdf   deck.md [-o deck.pdf]    # Export a 16:9 PDF with headless Chrome
```

To run it with CRuby, first generate the file that embeds the CSS and JS with `ruby script/embed_assets.rb`, then run a command such as `ruby bin/sld build examples/sample.md`.

`sld build` embeds the local images that slides, backgrounds and the header / footer refer to as data URIs (Base64), so the HTML file works on its own wherever you put it. PNG, JPEG, GIF, SVG and WebP are embedded; URLs such as `https://...` are left as they are. An image that is missing or of another type is kept as a path with a warning such as `Warning: image not found: images/a.png`, and the HTML is still written. Pass `--no-embed` to keep all image paths, for example to keep the HTML small when it stays next to the images.

`sld new` writes a sample deck with frontmatter, step-by-step items, a speaker note and code to start from. It does not overwrite an existing file, and the directory must already exist.

### PDF export

`sld pdf` starts Chrome / Chromium in headless mode to generate the PDF. Each slide becomes one page (1280×720px = 960×540pt, 16:9), all step-by-step items are shown, and page numbers are always added regardless of `paginate`. Speaker notes are not included.

`sld pdf` shrinks slides that do not fit and warns about those that still overflow (see [Fitting and overflow detection](#fitting-and-overflow-detection)):

```
sld: warning: slide 4 overflows the 16:9 frame
```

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
| p | Open the presenter view in a new window |
| o | Open the slide overview |
| Number keys, then Enter | Go to that page (e.g. `1` `2` Enter for page 12) |

The current page is kept in the URL hash, such as `#3`.

### Slide overview

Press `o` to show all slides as thumbnails. The current slide has a gray border and the selected one a blue border.

- Click a thumbnail, or move with the arrow keys and press Enter, to go to that slide
- Type a page number and press Enter to go to that page. The matching thumbnail is selected as you type
- Press Esc or `o` to close it
- It also works in the presenter view, and moving there also moves the audience window

### Fitting and overflow detection

sld checks whether the content of each slide fits inside the slide's padding, with all step-by-step items shown.

- A slide that does not fit is shrunk until it fits. Images without an explicit size shrink first, down to 40% of their maximum height, so that the text keeps its size
- If that is not enough, the text shrinks: every font size scales together, down to 60% of the theme's size. Images with an explicit size do not shrink
- A slide that still does not fit at 60% counts as overflowing
- In `sld serve`, the presenter view, and the slide overview, slides that overflow get a red border and an "Overflow" label
- An HTML file from `sld build` does not show the label when you present it
- `sld pdf` prints a warning for each slide that overflows
- `fit: false` in the frontmatter turns shrinking off, so every slide that does not fit is reported as overflowing

If you write a custom theme, give font sizes inside `.slide` in `em` so they shrink with the slide.

### Presenter view

Press `p` to open the presenter view in a new window. Move that window to your own screen and show the original window to the audience.

- It shows the current slide, the next slide, the [speaker notes](#speaker-notes), the page number, the elapsed time, and the current time
- Items that are not revealed yet are shown faded on the current slide
- The two windows stay in sync: moving in either one moves the other, even after one of them is reloaded
- Click the elapsed time to reset it
- It works both with `sld serve` and with an HTML file from `sld build` opened directly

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

### Speaker notes

HTML comments in a slide become its speaker notes. They are shown only in the [presenter view](#presenter-view), not on the slides or in PDFs:

```markdown
## Agenda

- Background
- Demo

<!--
Keep the background short.
- Show the demo before 10 minutes
-->
```

- Notes can use Markdown, such as lists and `code`
- When a slide has more than one comment, they are joined in order
- `<!-- -->` inside a code block is code, not a note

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
| `theme` | A built-in theme name or a path to a CSS file (see [Themes](#themes); overridden by `SLD_THEME`) | `default` |
| `paginate` | `true` shows page numbers at the bottom right in the browser (PDFs always have them) | `false` |
| `header` | Text at the top left of every slide (inline Markdown such as `**bold**`, links and images works) | none |
| `footer` | Text at the bottom left of every slide (inline Markdown works) | none |
| `fit` | `false` stops shrinking slides that do not fit (see [Fitting and overflow detection](#fitting-and-overflow-detection)) | `true` |
| `lang` | `<html lang>` (overridden by `SLD_LANG`) | `ja` |

### Theme and lang from environment variables

`SLD_THEME` and `SLD_LANG` override `theme` and `lang` for any deck, which is handy for switching them when you present without editing the deck.

| Setting | Resolved in this order |
|:--|:--|
| `theme` | `SLD_THEME`, then `theme` in the frontmatter, then `default` |
| `lang` | `SLD_LANG`, then `lang` in the frontmatter, then `ja` |

Empty values are ignored. Unknown theme names are ignored too, and the next value in the order is used. `SLD_THEME` also accepts a path to a CSS file, relative to the current directory.

```sh
# For a single command
SLD_THEME=dark SLD_LANG=en sld serve deck.md

# For every command in your shell (e.g. in ~/.bashrc or ~/.zshrc)
export SLD_THEME=dark
export SLD_LANG=en
```

Note that exporting them in your shell overrides the `theme` and `lang` of every deck. To set them for a single deck, use the frontmatter and leave the environment variables unset:

```markdown
---
theme: dark
lang: en
---
```

### Themes

These themes are built in:

| Name | Look |
|:--|:--|
| `default` | White background with red headings |
| `dark` | Dark background with red headings |
| `github` | GitHub's light Markdown style |
| `github-dark` | GitHub's dark Markdown style |

#### Using your own CSS

Instead of a name, `theme` can be a path to a CSS file. The CSS is embedded in the generated HTML and PDF.

```markdown
---
theme: ./my-theme.css
---
```

- A path in the frontmatter is relative to the Markdown file, and a path in `SLD_THEME` is relative to the current directory
- The value must end with `.css`. If the file does not exist, sld stops with `Theme file not found`
- `sld serve` also reloads the page when the theme file changes
- `url()` in the CSS is resolved relative to the Markdown file, because the CSS is embedded in the page

A theme sets these CSS variables on `:root`:

```css
:root {
  --bg: #fdf6e3;       /* slide background */
  --fg: #586e75;       /* text */
  --accent: #cb4b16;   /* h1, the h2 underline, links */
  --muted: #93a1a1;    /* page numbers, strikethrough, subtitles on title slides */
  --code-bg: #eee8d5;  /* code and table header background */
  --code-fg: #586e75;  /* code text */
  --border: #d3cbb7;   /* table borders, blockquote bar */
  --quote: #657b83;    /* blockquote text */
}
```

Code highlighting colors are set the same way. Any color you leave out falls back to one of the colors above:

```css
:root {
  --hl-keyword: #859900;   /* keywords (falls back to --accent) */
  --hl-string: #2aa198;    /* strings (--fg) */
  --hl-number: #d33682;    /* numbers and literals (--accent) */
  --hl-comment: #93a1a1;   /* comments (--muted) */
  --hl-title: #268bd2;     /* function and section names (--fg) */
  --hl-type: #b58900;      /* types, classes, built-ins (--accent) */
  --hl-variable: #cb4b16;  /* variables, attributes, parameters (--fg) */
  --hl-meta: #6c71c4;      /* preprocessor and meta information (--muted) */
}
```

Any other rules can follow, because the theme is loaded after sld's own styles. Each slide is a `1280×720` `section.slide`, and slides that contain only headings also have the `lead` class:

```css
.slide h1 { color: var(--fg); }
.slide.lead { background: linear-gradient(135deg, #fdf6e3, #eee8d5); }
```

The built-in themes in [`assets/themes/`](assets/themes/) are written the same way, so you can copy one as a starting point.

### Supported Markdown

- Headings (`#` to `######`) and paragraphs (line breaks are kept as line breaks)
- Lists (`-` / `+` / `*` / `1.` / `1)`, nested by indentation)
- Fenced code (```` ``` ```` / `~~~`), highlighted when a language is given (see [Code highlighting](#code-highlighting))
- Blockquotes and GFM tables (alignment with `:--` / `:-:` / `--:`)
- Inline: `code`, `**strong**`, `*em*`, `~~del~~`, links, and images (see [Image size and placement](#image-size-and-placement))
- `<!-- -->` comments become speaker notes and are not shown on the slides

Relative paths, such as image paths, are resolved against the directory of the Markdown file.

### Image size and placement

Options are written in the alt text of an image, separated by spaces, in the same way as [Marp](https://marp.app/). The other words stay as the alt text.

| Syntax | Result |
|:--|:--|
| `![w:400](a.png)` / `![width:400px](a.png)` | Width (`px` if no unit; `%`, `em`, `rem`, `vw`, `vh` also work) |
| `![h:300](a.png)` / `![height:50%](a.png)` | Height |
| `![Logo w:200 center](a.png)` | Centered horizontally (an sld extension) |
| `![bg](a.png)` | Background image covering the whole slide |
| `![bg contain](a.png)` / `![bg fit](a.png)` | Background image that fits inside the slide |
| `![bg auto](a.png)` / `![bg 50%](a.png)` | Background image at its own size or scaled |
| `![bg left](a.png)` / `![bg right](a.png)` | Image on one half of the slide, content on the other half |
| `![bg right:40%](a.png)` | Image on the right 40% of the slide |

```markdown
![bg right:40% contain](images/photo.png)

## Two columns

- The content moves to the left side
- The image stays on the right
```

- Background images are taken from lines that contain only `bg` images. A `bg` image written next to text is shown as a regular image
- Several background images on a slide are placed side by side
- Background images are also kept in PDFs
- A slide with only background images and no text is a full-screen image page: the [header, footer](#frontmatter) and page number are not shown on it, in the browser or in PDFs. Speaker notes do not count as text

### Code highlighting

Code blocks with a language name are highlighted with [highlight.js](https://highlightjs.org/), both in the browser and in PDFs:

````markdown
```ruby
puts "Hello"
```
````

- Common languages are supported, such as `ruby`, `javascript`, `typescript`, `python`, `go`, `rust`, `java`, `c`, `cpp`, `bash`, `shell`, `sql`, `json`, `yaml`, `html` / `xml`, `css`, `diff`, and `markdown`
- Code blocks without a language, or with an unsupported one, are shown as plain text
- highlight.js is bundled with sld, so no network access is needed. It is embedded only in decks that have code blocks with a language
- Colors come from the theme (see the `--hl-*` variables in [Using your own CSS](#using-your-own-css))

## Building a binary with Spinel

```sh
git clone https://github.com/matz/spinel
git -C spinel checkout 5b41c52d31ff0087a7aa192122680daade9e6e77   # the commit CI uses
cd spinel && make deps && make && cd -
SPINEL=spinel/bin/spinel script/build      # Writes ./sld (pass a path to script/build to change it)
./sld build examples/sample.md
```

`script/build` generates `lib/sld/embedded_assets.rb` from `assets/` and then compiles with Spinel. If `spinel` is on `PATH`, `SPINEL` is not needed.

`script/smoke_test ./sld` checks the binary: its version, that it writes the same HTML as CRuby, and that it can export a PDF.

The resulting binary depends only on libc and libm at runtime. To stay compilable with Spinel, sld does not use gems, `IO.popen`, `eval`, or dynamic metaprogramming.

## Development

```sh
bundle install
bundle exec rspec
bundle exec rubocop lib/ spec/ bin/ script/
```

### CI and releases

GitHub Actions runs these:

| Workflow | When | What |
|:--|:--|:--|
| `CI` | Push to `main` and pull requests | Specs and RuboCop, then builds the binary with Spinel and runs `script/smoke_test` |
| `Release` | Push of a `v*` tag | Checks that the tag matches `Sld::VERSION`, runs the specs, builds and smoke-tests the binary, and attaches `sld-<version>-linux-x86_64.tar.gz` and its SHA-256 to a GitHub release |

Spinel is pinned to one commit (`SPINEL_REF` in both workflows) and its build is cached. Update the commit deliberately in both files.

Actions are pinned to commit SHAs, with the version in a comment. Dependabot (`.github/dependabot.yml`) checks them weekly, including the composite action in `.github/actions/setup-spinel`, and opens one grouped pull request that updates both the SHA and the comment.

To release a new version:

1. Update `Sld::VERSION` in `lib/sld/version.rb` and commit it
2. Tag the commit and push the tag:

   ```sh
   git tag v0.1.0
   git push origin v0.1.0
   ```

### Editing CSS / JS

Styles and scripts live in `assets/`.

| File | Purpose |
|:--|:--|
| `assets/base.css` | Common slide styles |
| `assets/themes/*.css` | Built-in themes (the file name is the theme name) |
| `assets/present.css` | Browser presentation (16:9 fitting, step-by-step items) |
| `assets/print.css` | PDF export |
| `assets/present.js` | Keyboard controls, step-by-step items, page tracking |
| `assets/presenter.css` | Presenter view layout, hiding speaker notes |
| `assets/presenter.js` | Presenter view and syncing it with the audience window |
| `assets/overview.css` / `assets/overview.js` | Slide overview and going to a page by number |
| `assets/overflow.css` / `assets/overflow.js` | Overflow detection and its label |
| `assets/live_reload.js` | Live reload for `sld serve` |
| `assets/highlight_init.js` | Runs highlight.js on code blocks with a language |
| `assets/vendor/highlight.min.js` | highlight.js 11.11.1 (common languages build from cdnjs) |

To bundle them into the Spinel binary, they are embedded as string constants in `lib/sld/embedded_assets.rb`. That file is generated, so it is not tracked by git.

- `bundle exec rspec` and `script/build` regenerate it on every run
- When running `ruby bin/sld` directly, run `ruby script/embed_assets.rb` after editing `assets/`

To add a built-in theme, put `assets/themes/<name>.css` and regenerate. Theme names may contain lowercase letters, digits, and hyphens.

## Third-party licenses

sld bundles [highlight.js](https://github.com/highlightjs/highlight.js) 11.11.1, which is licensed under the BSD 3-Clause License. Its license is in [`assets/vendor/highlight.js.LICENSE`](assets/vendor/highlight.js.LICENSE). The sld binary and the HTML files generated from decks with code blocks include highlight.js, so keep this notice when you redistribute them.
