# mojo-24-languages

A small Mojo program that prints `Hello World` in 24 of the most-spoken written languages, then speaks each greeting aloud in a native-sounding neural voice via [edge-tts](https://github.com/rany2/edge-tts) and `afplay`.

Companion blog post: **[Hello World in 24 Languages, Spoken Aloud — A Mojo Tour](https://joeferrara.github.io/mojo-24-languages/)**

## Run it

Requires macOS (for `afplay`) and [pixi](https://pixi.sh).

```bash
pixi install
pixi run mojo hello_world.mojo
```

## Files

- `hello_world.mojo` — the program
- `pixi.toml` / `pixi.lock` — Mojo + edge-tts environment
- `index.md` — the blog post, served via GitHub Pages
- `_config.yml` — Jekyll config for the site
