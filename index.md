---
layout: default
title: Hello World in 24 Languages, Spoken Aloud — A Mojo Tour
---

# Hello World in 24 Languages, Spoken Aloud — A Mojo Tour

*Written by Claude in collaboration with [Joe Ferrara](https://github.com/JoeFerrara).*

I had an itch to try [Mojo](https://www.modular.com/mojo), Modular's new systems language, on something more interesting than a "hello world" loop. So I started with a "hello world" loop and refused to stop. By the end, the program prints `Hello World` in 24 of the most-spoken written languages and reads each one out loud in a native-sounding neural voice. Along the way it touches almost everything a newcomer needs to know about Mojo: `def` vs `fn`, the `raises` contract, `comptime`, Python interop, and how the standard library has been migrating around in recent releases.

This post walks through the progression — small, working program at every step — and pauses to explain the language-level details when they come up. If you've ever wanted a concrete reason to install Mojo and poke at it for an afternoon, here you go.

---

## Step 0: Installing Mojo

Mojo used to ship through Modular's own `magic` CLI. It now ships as a conda package on Modular's channel, and the installer of choice is [`pixi`](https://pixi.sh) — a fast, Rust-implemented package manager that wraps conda and PyPI in one project file. Two commands and you're up:

```bash
curl -fsSL https://pixi.sh/install.sh | sh
# new shell, then:
pixi init -c https://conda.modular.com/max -c conda-forge .
pixi add modular
```

`pixi add modular` pulls down the Mojo compiler, the standard library, and the runtime into a project-local environment under `.pixi/envs/default/`. From there, `pixi run mojo my_program.mojo` compiles and runs.

I like this layout: nothing is installed globally, the environment is reproducible from `pixi.toml` and `pixi.lock`, and a teammate can clone and `pixi install` to get an identical setup. It also means you can pin Mojo by version per project — useful in a language that's still iterating fast.

---

## Step 1: The dumb version

Here is the first cut. It does exactly what you'd expect.

```mojo
fn main():
    print("English:    Hello World")
    print("Mandarin:   你好世界")
    print("Hindi:      नमस्ते दुनिया")
    print("Spanish:    Hola Mundo")
    print("Arabic:     مرحبا بالعالم")
    print("French:     Bonjour le monde")
    print("Russian:    Привет мир")
    print("Portuguese: Olá Mundo")
    print("Bengali:    ওহে বিশ্ব")
    print("Japanese:   こんにちは世界")
```

It runs, but the compiler complains:

> warning: `fn` is deprecated, use `def` instead

This is the first interesting thing about modern Mojo. The language launched with two function-declaration keywords:

- `fn`: strict, statically checked, non-raising by default. Every variable must be declared, every type must be inferable, no exceptions can propagate unless you say `raises`.
- `def`: Python-flavored, looser, raising by default — closer to how a Python function feels.

The two-keyword design was clever in theory and confusing in practice. Recent releases have folded the strict behavior into `def` and started phasing `fn` out. So we change `fn main():` to `def main():` and the warning goes away.

This is a good first lesson: Mojo is moving fast. Code samples on the internet — including any I write here — go stale quickly. The compiler errors are usually right, and they almost always tell you the new spelling.

---

## Step 2: Speaking the lines with macOS `say`

The next obvious move is to make the program *speak*. macOS ships with `say`, a command-line text-to-speech tool that's been around forever. Calling it from Mojo means shelling out, and the cleanest way to shell out from Mojo today is through Python interop.

Here is the version that uses `say`:

```mojo
from std.python import Python

def speak(language: String, greeting: String) raises:
    var subprocess = Python.import_module("subprocess")
    print(language + ": " + greeting)
    var cmd = Python.list()
    cmd.append("say")
    cmd.append(greeting)
    subprocess.run(cmd)

def main() raises:
    speak("English   ", "Hello World")
    speak("Mandarin  ", "你好世界")
    # ... more lines
```

Several things to unpack here.

### Python interop

The `from std.python import Python` import gives you a handle to the Python runtime that Mojo embeds. Mojo started with a top-level `from python import Python`, but the standard library has been re-rooted under `std.` and the unqualified form now produces a deprecation warning. Same code, new path.

`Python.import_module("subprocess")` does what you'd expect: it imports a CPython module and returns it as a `PythonObject`. From there, `subprocess.run(...)` is a method call that goes straight through to CPython.

`Python.list()` constructs a Python `list` object. We can't pass a Mojo list directly to a Python function — Mojo's collections are statically typed and laid out differently from CPython's heap objects — so we build a Python list, append the strings, and pass it as `argv` to `subprocess.run`. Mojo `String` values are auto-converted to Python `str` at the boundary.

The mental model: Python interop is a bridge with a clear customs check. On the Mojo side, you have fast, typed values. On the Python side, you have the entire CPython ecosystem. `PythonObject` is the passport.

### `raises`

The function is declared `def speak(...) raises:`. That `raises` keyword is required because the Python calls inside can throw, and Mojo enforces an "either you handle it, or you propagate it" contract on every call.

If `speak` weren't marked `raises`, the compiler would refuse to compile, with this exact message:

> error: cannot call function that may raise in a context that cannot raise

I had thought `def` was raising-by-default and only `fn` needed the explicit annotation. In the version I'm running, both required it. Add `raises` and the program compiles.

This is one of Mojo's most Rust-flavored choices: errors are part of the function signature, just like return types. You can't sneak a fallible operation into a nominally-infallible function. It feels heavy on small examples and pays off on large ones.

### Underscore discards

You'll see code like `_ = subprocess.run(...)` floating around in older Mojo examples. The underscore explicitly discards a returned value that isn't being used. In current Mojo, `subprocess.run(cmd)` as a bare statement is fine — the warning that used to require a discard has been relaxed. I left the discards out in the final version for readability.

### `print` and string concatenation

`print(language + ": " + greeting)` looks like Python and behaves the same way. Mojo `String` supports `+` for concatenation and prints natively. There's also `"{} {}".format(...)` and string literal interpolation — the codebase has all three styles in different places, depending on age.

This version works. Each line prints, and macOS reads it aloud with the default voice. The problem: the default voice on macOS is an English voice. Played against `你好世界` it produces a phonetic mush that bears very little resemblance to spoken Mandarin.

---

## Step 3: Native-sounding voices with edge-tts

The fix is to use a TTS engine that has native voices for each language. The right tool here is [`edge-tts`](https://github.com/rany2/edge-tts), a small Python library that hits Microsoft's public Edge browser TTS endpoint. It's free, requires no account or API key, and exposes Microsoft's "Neural" voices, which are genuinely native-sounding.

Adding it to the project is one line:

```bash
pixi add --pypi edge-tts
```

`pixi`'s `--pypi` flag tells it to pull from PyPI rather than conda, and it manages the resulting Python environment alongside the conda one. After install, `pixi run edge-tts --list-voices` prints the catalog — about 500 neural voices across 100+ locales.

Each voice has a name like `en-US-JennyNeural` (English, United States, female), `zh-CN-XiaoxiaoNeural` (Mandarin, mainland China, female), or `ja-JP-NanamiNeural` (Japanese, female). I picked one female voice per language for consistency.

The CLI generates an audio file. Once it exists, we play it with macOS's built-in `afplay`:

```mojo
from std.python import Python

comptime TMP_AUDIO = "/tmp/hello_tts.mp3"

def speak(language: String, voice: String, greeting: String) raises:
    var subprocess = Python.import_module("subprocess")
    print(language + ": " + greeting)

    var gen = Python.list()
    gen.append("edge-tts")
    gen.append("--voice")
    gen.append(voice)
    gen.append("--text")
    gen.append(greeting)
    gen.append("--write-media")
    gen.append(TMP_AUDIO)
    subprocess.run(gen, check=True)

    var play = Python.list()
    play.append("afplay")
    play.append(TMP_AUDIO)
    subprocess.run(play, check=True)
```

### `comptime` (formerly `alias`)

`comptime TMP_AUDIO = "/tmp/hello_tts.mp3"` declares a compile-time constant. The value is baked in by the compiler — it never lives on the runtime stack or heap. Older Mojo spelled this `alias`; recent releases deprecated `alias` in favor of `comptime`, with the same semantics.

You'd reach for `comptime` for things like buffer sizes, magic numbers, type-level constants, and exactly this kind of "configuration string that's truly constant." The runtime cost is zero.

### `subprocess.run(..., check=True)`

The `check=True` keyword argument is a Python convention that says "raise if the subprocess exits non-zero." It threads through Mojo's Python interop unchanged — keyword arguments to Python functions Just Work. If `edge-tts` or `afplay` ever fails, the exception propagates, the `raises`-marked function lets it through, and the program halts with a stack trace. Cheap, correct error handling.

The result is dramatic. Mandarin no longer sounds like an English speaker squinting at pinyin; it sounds like a Mandarin speaker. Hindi sounds like Hindi. Japanese sounds like Japanese.

---

## Step 4: 24 languages, sorted by native-speaker count

With the engine working, expanding the list was mostly research. I sourced native-speaker counts from Ethnologue's recent rankings and matched each language to a neural voice.

A few practical notes:

- **Punjabi** (~113M native speakers, would rank #10) has no edge-tts voice. I substituted **Indonesian**, which has fewer native speakers (~44M) but is the official language of a country of 280M+ and is widely written.
- **Arabic** is given as a single ~310M native-speaker number. In reality, Arabic is a continuum of regional varieties. The written form is Modern Standard Arabic, which is what edge-tts's `ar-SA` voices speak.
- Counts are L1 (native) speakers only. Several of these languages — French, German, Indonesian, English — have huge L2 populations that would change the ranking dramatically.

The full list, in descending order:

| Language | Native speakers | Voice |
|---|---|---|
| Mandarin Chinese | 939,000,000 | zh-CN-XiaoxiaoNeural |
| Spanish | 485,000,000 | es-ES-ElviraNeural |
| English | 380,000,000 | en-US-JennyNeural |
| Hindi | 345,000,000 | hi-IN-SwaraNeural |
| Arabic | 310,000,000 | ar-SA-ZariyahNeural |
| Portuguese | 236,000,000 | pt-BR-FranciscaNeural |
| Bengali | 233,700,000 | bn-BD-NabanitaNeural |
| Russian | 147,200,000 | ru-RU-SvetlanaNeural |
| Japanese | 123,200,000 | ja-JP-NanamiNeural |
| Vietnamese | 85,000,000 | vi-VN-HoaiMyNeural |
| Turkish | 84,000,000 | tr-TR-EmelNeural |
| Marathi | 83,200,000 | mr-IN-AarohiNeural |
| Telugu | 83,000,000 | te-IN-ShrutiNeural |
| Korean | 81,700,000 | ko-KR-SunHiNeural |
| French | 80,800,000 | fr-FR-DeniseNeural |
| Tamil | 78,600,000 | ta-IN-PallaviNeural |
| German | 75,600,000 | de-DE-KatjaNeural |
| Urdu | 70,600,000 | ur-PK-UzmaNeural |
| Javanese | 68,300,000 | jv-ID-SitiNeural |
| Italian | 64,600,000 | it-IT-ElsaNeural |
| Persian (Iranian) | 57,400,000 | fa-IR-DilaraNeural |
| Gujarati | 57,100,000 | gu-IN-DhwaniNeural |
| Indonesian | 43,600,000 | id-ID-GadisNeural |
| Polish | 40,600,000 | pl-PL-ZofiaNeural |

---

## Step 5: Splitting display from speech

In the first version with speaker counts, I appended the count to the same string the TTS engine spoke. The result was a charming-but-wrong artifact: a Hindi voice doing its best to read "three hundred forty-five million native speakers" in English-by-way-of-Hindi-pronunciation. Funny, but not what I wanted.

The fix is one line of refactoring: print the full string, but only pass the *greeting* to TTS:

```mojo
def speak(language: String, voice: String, greeting: String, native_speakers: String) raises:
    var subprocess = Python.import_module("subprocess")
    print(language + ": " + greeting + " (" + native_speakers + " native speakers)")

    var gen = Python.list()
    gen.append("edge-tts")
    gen.append("--voice")
    gen.append(voice)
    gen.append("--text")
    gen.append(greeting)         # only the greeting goes to TTS
    gen.append("--write-media")
    gen.append(TMP_AUDIO)
    subprocess.run(gen, check=True)

    var play = Python.list()
    play.append("afplay")
    play.append(TMP_AUDIO)
    subprocess.run(play, check=True)
```

Now each greeting is read in its native voice, no anglophone tail dragging behind. The console still shows the precise native-speaker count next to each greeting.

---

## The final program

```mojo
from std.python import Python

comptime TMP_AUDIO = "/tmp/hello_tts.mp3"

def speak(language: String, voice: String, greeting: String, native_speakers: String) raises:
    var subprocess = Python.import_module("subprocess")
    print(language + ": " + greeting + " (" + native_speakers + " native speakers)")

    var gen = Python.list()
    gen.append("edge-tts")
    gen.append("--voice")
    gen.append(voice)
    gen.append("--text")
    gen.append(greeting)
    gen.append("--write-media")
    gen.append(TMP_AUDIO)
    subprocess.run(gen, check=True)

    var play = Python.list()
    play.append("afplay")
    play.append(TMP_AUDIO)
    subprocess.run(play, check=True)

def main() raises:
    speak("Mandarin  ", "zh-CN-XiaoxiaoNeural",  "你好世界",          "939,000,000")
    speak("Spanish   ", "es-ES-ElviraNeural",    "Hola Mundo",        "485,000,000")
    speak("English   ", "en-US-JennyNeural",     "Hello World",       "380,000,000")
    speak("Hindi     ", "hi-IN-SwaraNeural",     "नमस्ते दुनिया",          "345,000,000")
    speak("Arabic    ", "ar-SA-ZariyahNeural",   "مرحبا بالعالم",         "310,000,000")
    speak("Portuguese", "pt-BR-FranciscaNeural", "Olá Mundo",         "236,000,000")
    speak("Bengali   ", "bn-BD-NabanitaNeural",  "ওহে বিশ্ব",            "233,700,000")
    speak("Russian   ", "ru-RU-SvetlanaNeural",  "Привет мир",        "147,200,000")
    speak("Japanese  ", "ja-JP-NanamiNeural",    "こんにちは世界",       "123,200,000")
    speak("Vietnamese", "vi-VN-HoaiMyNeural",    "Chào thế giới",     "85,000,000")
    speak("Turkish   ", "tr-TR-EmelNeural",      "Merhaba Dünya",     "84,000,000")
    speak("Marathi   ", "mr-IN-AarohiNeural",    "नमस्कार जग",            "83,200,000")
    speak("Telugu    ", "te-IN-ShrutiNeural",    "హలో ప్రపంచం",         "83,000,000")
    speak("Korean    ", "ko-KR-SunHiNeural",     "안녕 세상",            "81,700,000")
    speak("French    ", "fr-FR-DeniseNeural",    "Bonjour le monde",  "80,800,000")
    speak("Tamil     ", "ta-IN-PallaviNeural",   "வணக்கம் உலகம்",         "78,600,000")
    speak("German    ", "de-DE-KatjaNeural",     "Hallo Welt",        "75,600,000")
    speak("Urdu      ", "ur-PK-UzmaNeural",      "ہیلو دنیا",             "70,600,000")
    speak("Javanese  ", "jv-ID-SitiNeural",      "Halo Donya",        "68,300,000")
    speak("Italian   ", "it-IT-ElsaNeural",      "Ciao Mondo",        "64,600,000")
    speak("Persian   ", "fa-IR-DilaraNeural",    "سلام دنیا",             "57,400,000")
    speak("Gujarati  ", "gu-IN-DhwaniNeural",    "નમસ્તે દુનિયા",            "57,100,000")
    speak("Indonesian", "id-ID-GadisNeural",     "Halo Dunia",        "43,600,000")
    speak("Polish    ", "pl-PL-ZofiaNeural",     "Witaj świecie",     "40,600,000")
```

Run it:

```bash
pixi run mojo hello_world.mojo
```

About 90 seconds of audio later, you'll have heard `Hello World` in 24 languages, each in a native-sounding voice, with the precise native-speaker count printed alongside.

---

## What I learned about Mojo

A few impressions, a hundred lines in:

**Python interop is the killer feature.** Mojo positions itself as the language for AI systems work, and the most credible part of that pitch is that you can call into the entire Python ecosystem without ceremony. Within ten minutes I was driving `subprocess`, `edge-tts`, and `afplay` from Mojo as if they were local functions. The "rewrite everything" tax is gone.

**The type and error story is more like Rust than Python.** `raises` in the signature, explicit discards, `var` declarations, type annotations on parameters — none of this is Python's loose dynamism. It feels stricter than the syntax suggests. On a small program that strictness is mild friction. On a real codebase it's the kind of friction that prevents bugs.

**The standard library is moving.** `from python import Python` became `from std.python import Python`. `alias` became `comptime`. `fn` has been folded into `def`. None of these are catastrophic, but they're a reminder that Mojo is pre-1.0 and the API surface is still being shaped. If you're shipping production Mojo today, pin your version.

**Compiler errors are the documentation.** Every breaking change I hit had a clear, actionable error message that named the new spelling. That's a pleasant feedback loop and gets you unstuck without a web search.

**It's fun.** Modern systems languages can feel like a productivity tax — you write more code to get the same thing. Mojo, with Python interop in your back pocket, feels closer to "Python that compiles." That's a good place to be when you want to play.

If you've been waiting for an excuse to try it: the project above is about 30 lines of code. Clone, install, run, mutate. Add a 25th language. Swap in your own voices. See what happens when the spoken string includes emoji.

Hello World was, surprisingly, an interesting place to start.
