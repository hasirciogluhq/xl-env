# xl-env

Settings from `.env` files and the process environment for [xlang](https://github.com/hasirciogluhq/xlang).

- Reads the `.env` format of [motdotla/dotenv](https://github.com/motdotla/dotenv).
- Several files with a fixed order, and modes such as `.env.production`.
- The environment of the process wins over the files unless you say otherwise.
- Typed reads, one check that reports every missing or wrong setting, and a comparison with `.env.example`.
- Quiet by default. No message and no error holds a value.

## Install

```sh
xl pkg add github.com/hasirciogluhq/xl-env
```

## Use

```swift
from "std" import println, String, Vec, Result
from "github.com/hasirciogluhq/xl-env" import load, dotenv, verify, required, optional
from "github.com/hasirciogluhq/xl-env" import Options, Settings, Rule, Kind

@entry fn main() -> i32 {
    local wanted: Options = dotenv()                  // `.env`, when it is there
    switch load(&wanted) {
        case Result.Ok(settings) {
            local rules: Vec<Rule> = Vec<Rule>()
            rules.push(required(String("DATABASE_URL"), Kind.Text))
            rules.push(optional(String("PORT"), Kind.IntegerIn(1, 65535)))
            local broken = verify(&settings, &rules)
            for i in 0..broken.length() { println(broken.get(i).message().asStr()) }
            return broken.length() == 0 ? 0 : 1
        }
        case Result.Err(error) {
            println(error.message().asStr())          // for example `.env:3: a quote is not closed`
            return 1
        }
    }
}
```

## Files and precedence

| Options | Files, a later one winning |
| --- | --- |
| `options()` | none; add them with `file(path)` and `requiredFile(path)` |
| `dotenv()` | `.env` |
| `forMode(&directory, &mode)` | `.env`, `.env.local`, `.env.<mode>`, `.env.<mode>.local` |

A missing file is fine unless it was added with `requiredFile`. A mode holds ASCII letters, digits, `-` and `_`.

`base` says what is there before the files: `Base.Process` (the default), `Base.Empty`, or `Base.Values` with
`NAME=value` entries. The base wins over the files; set `overrideBase` to let the files win.

## Options

| Field | Default | Meaning |
| --- | --- | --- |
| `files` | none | the files, in order |
| `expected` | none | names the program knows; add with `expect(name)` |
| `example` | empty | a file such as `.env.example` whose names are expected too |
| `base` | `Base.Process` | what is there before the files |
| `overrideBase` | false | the files win over the base |
| `expand` | false | replace references in unquoted and double-quoted values |
| `strict` | false | unknown, missing and duplicate names and broken lines are errors, all reported together |
| `verbosity` | `Verbosity.Quiet` | `Quiet`, `Normal` or `Verbose` |
| `maxFileBytes` | 1 MiB | per file |
| `maxEntries` | 10000 | per file |

Unknown and missing names are checked in strict loading only when some names are expected.

Messages go to a `Sink` you give to `loadWith`:

```swift
struct Console { unused: u8 }

impl Sink for Console {
    fn write(self, message: *String) { println(message) }
}
```

`Normal` reports the files read and the lines skipped. `Verbose` adds the optional files that are not there and where
each value is from.

## Settings

`get`, `has`, `names`, `origin`, and typed reads: `text`, `boolean`, `integer`, `float`, `duration`, `list`. Each typed
read fails when the setting is missing or wrong; `textOr`, `booleanOr`, `integerOr`, `floatOr` and `durationOr` give a
fallback for a missing one only.

| Kind | Accepted |
| --- | --- |
| boolean | `true` `1` `yes` `on`, `false` `0` `no` `off`, any case |
| integer | decimal, optional `-`, 64-bit |
| duration | `250ms`, `30s`, `5m`, `1h30m`, `2d`; the result is in milliseconds |
| list | split by the separator you give, each item trimmed |

`verify(&settings, &rules)` returns every broken rule. `compare(&settings, &expected)` returns the `missing` and
`unknown` names.

## References

Off by default, so that a `$` in a secret stays. With `expand: true`:

| Form | Result |
| --- | --- |
| `$NAME`, `${NAME}` | the value, or nothing |
| `${NAME:-word}` | `word` when unset or empty |
| `${NAME-word}` | `word` when unset |
| `${NAME:+word}` | `word` when set and not empty |
| `${NAME+word}` | `word` when set |
| `\$` | a `$` |

A referred name holds letters, digits and `_`. Single-quoted and backtick values are never expanded. A cycle is an
error, references nest 32 deep at most, and an expanded value is at most 1 MiB (8 MiB for all). Commands are never run:
`$(...)` is plain text.

## Differences from motdotla/dotenv

- A quote that is not closed, and text after a closing quote, are errors. dotenv reads them literally.
- A value starts on the line of its name.
- Only ASCII blanks are trimmed.
- A value with a NUL byte and a name over 1024 bytes are refused.
- A line that is no assignment can be reported, and is an error in strict loading.
- With several files a later one wins. In dotenv the first one wins.
- References are part of the package (dotenv needs dotenv-expand) and `$(...)` is not a command.
- There is no encrypted vault and no writing of files.

## Writing the process environment

`settings.applyToProcess()` writes the settings that came from files into the environment of the running process and
returns how many. Later reads and child processes started afterwards see them. It needs std 2.0.0 or later.

- A setting the environment had the last word on is not written.
- Any other variable of the same name is replaced, also one that the loading did not look at (`Base.Empty` or given
  values as the base).
- A refused write returns `ProcessWrite` with the reason. What was written before it stays.
- On Linux the standard library keeps its own table: a linked C library does not see the changes.

## Security

- Keep `.env` files with secrets out of version control; commit a `.env.example` with names only.
- A `.env` file cannot replace what the process was started with unless `overrideBase` is set, or you write settings
  loaded over another base into the process.
- Load files only from directories you trust, and do not take a path from a request.
- Errors name files, lines and settings. They never hold a value or a line of a file.
- Names are shown. Quote a secret that spans lines, or a piece of it can be read as a name.

## Modules

| File | Content |
| --- | --- |
| `src/index.xl` | the public API |
| `src/parser.xl` | the `.env` format |
| `src/resolve.xl` | precedence and references |
| `src/values.xl` | booleans, numbers, durations, lists |
| `src/settings.xl` | the loaded settings and typed reads |
| `src/check.xl` | rules and comparison with expected names |
| `src/options.xl` | what a caller asks for |
| `src/loader.xl` | loading and messages |
| `src/file.xl` | reading a file with a size limit |
| `src/base.xl` | what is there before the files |
| `src/process.xl` | the only use of `std/os/env` |
| `src/error.xl` | errors |

## Test

```sh
test/run.sh
```
