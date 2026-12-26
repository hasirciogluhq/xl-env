# xl-env

Settings from `.env` files and the process environment for [xlang](https://github.com/hasirciogluhq/xlang).

Nothing is implemented yet.

- `std/os/env` reads the environment of the process: `list`, `get`, `lookup`, `set`. It knows no files.
- `xl-env` reads `.env` files, puts the process environment on top, and gives typed values.
