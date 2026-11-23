# CLAUDE.md

sld turns a Markdown file into a 16:9 browser presentation (`build` / `serve`) and a PDF (`pdf`, via headless Chrome). It is plain Ruby with no runtime gems, so it can be compiled into a single binary with [Spinel](https://github.com/matz/spinel).

## Commands

```bash
bundle exec rspec                      # tests (also regenerates embedded assets)
bundle exec rubocop                    # lint
bin/sld serve examples/sample.md       # dev server with live reload (no build step needed)
bin/sld pdf examples/sample.md         # needs Chrome; override with SLD_CHROME
script/build sld                       # Spinel binary (SPINEL=/path/to/spinel to override)
script/smoke_test ./sld                # binary output must match CRuby byte for byte
```

## Workflow

- TDD with RSpec: write a failing spec first. Specs live in `spec/sld/<class>_spec.rb`.
- Run rspec and rubocop before committing. Commits follow Conventional Commits in English.
- Track feature work as a section in `docs/tasks.md` and mark items `[x]` when done.
- Update `README.md` (English) when user-facing syntax, keys, env vars or themes change.

## Spinel constraints

Everything under `lib/` and `bin/` must stay compilable by Spinel. Known limits:

- No `IO.popen`; use `Open3.capture2` for subprocesses.
- `require_relative` only, with literal paths. No runtime gems.
- Data files cannot be bundled, which is why assets are embedded (below).

After changing Ruby code that the binary uses, build with `script/build` and run `script/smoke_test` if Spinel is available; CI does this in the `binary` job.

## Assets

- CSS/JS are edited in `assets/` (themes in `assets/themes/<name>.css`, highlight.js in `assets/vendor/`).
- `script/embed_assets.rb` compiles them into `lib/sld/embedded_assets.rb` as heredoc constants. That file is generated and gitignored; spec_helper and `script/build` regenerate it. Never edit it directly.
- `bin/sld` reads the generated file, so after editing `assets/` run `ruby script/embed_assets.rb` (or rspec) and restart `sld serve` before checking in the browser.
- New asset files must be added to `EmbedAssets::FILES`. Theme files are picked up by glob; their names must match `[a-z0-9]+(-[a-z0-9]+)*`.
- Browser JS is plain ES5 IIFEs that talk through `window.sld` (defined in `present.js`). The slide frame is fixed at 1280×720 and scaled.

## Behaviour to preserve

- Environment variables win over frontmatter: `SLD_THEME` → frontmatter `theme` → `default`, and `SLD_LANG` → frontmatter `lang` → `ja`. Specs clear these vars in an `around` hook; pass `env: {}` to `Renderer` / `Theme` in specs.
- HTML comments become speaker notes; they are rendered only in present mode, never in the PDF.
- Print mode always shows page numbers.
- Font sizes inside `.slide` are in `em`: `overflow.js` shrinks a slide that does not fit by lowering only the slide's own font-size (down to 60%; `fit: false` disables it).
- Lists with `*` or `1)` markers reveal step by step; `-`, `+` and `1.` do not.

## Releases

Bump `lib/sld/version.rb`, then push a `v<version>` tag. The release workflow checks the tag against `Sld::VERSION`, builds the Linux binary and publishes it. GitHub Actions are pinned to commit SHAs and updated by Dependabot.
