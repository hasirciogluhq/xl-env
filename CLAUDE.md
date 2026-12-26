# xl-env

- The module map is in README.md.
- Only `src/process.xl` MAY import `std/os/env`.
- An error or a message MUST NOT hold a value of a setting or a line of a file.
- An `@test` function that uses something under `#if test` MUST stand inside that block too.
- `test/run.sh` MUST pass before a push.
- Commits go to `main`, in the Conventional Commits form.
