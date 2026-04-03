# expect-test

Inline snapshot testing for Haskell with automatic source rewriting.

Write a test with `Pending`, run it, and `expect-test` fills in the expected value for you. When a value changes, it shows you the diff and can update the source in-place with `--accept`.

```haskell
import ExpectTest

main :: IO ()
main = judge $ do
  test (1 + 2) Pending
  test (map (*2) [1,2,3]) Pending
```

Run `expect-test-exe --accept` and the file becomes:

```haskell
import ExpectTest

main :: IO ()
main = judge $ do
  test (1 + 2) (Is 3)
  test (map (*2) [1,2,3]) (Is [2,4,6])
```

## Install

Requires GHC 9.6+ and cabal.

```bash
cabal build
```

## Usage

```bash
# Run tests (shows diffs, writes .tested files)
cabal exec -- expect-test-exe path/to/test.hs

# Accept all corrections (rewrites source in-place)
cabal exec -- expect-test-exe --accept path/to/test.hs

# Run against a directory (discovers .hs files recursively)
cabal exec -- expect-test-exe src/
```

### CLI flags

```
expect-test-exe [OPTIONS] [FILES/DIRS...]

  -a, --accept    Accept all corrections (rewrite source in-place)
  -v, --verbose   Show test names
```

### Exit codes

| Code | Meaning |
|------|---------|
| 0 | All tests passed |
| 1 | Test failures, compile errors, or runtime errors |

## API

### `test`

```haskell
test :: (HasCallStack, Show a) => a -> Expect a -> ExpectTest ()
```

Compares `show actual` against the expected value. Use `Pending` for a new test (to be filled in), or `Is value` for an existing expectation.

### `deftest`

```haskell
deftest :: HasCallStack => String -> ExpectTest () -> ExpectTest ()
```

Groups tests under a name.

```haskell
main = judge $ do
  deftest "arithmetic" $ do
    test (1 + 2) (Is 3)
    test (2 * 3) (Is 6)
```

### `judge`

```haskell
judge :: ExpectTest () -> IO ()
```

Entry point that runs all tests and writes results for the CLI to process.

## How it works

1. You write tests using `test expr Pending` or `test expr (Is expected)`
2. The CLI runs each `.hs` file with `runghc`
3. The library records each test's source location (via `HasCallStack`), actual value, and pass/fail status, writing results as JSON to a temp file
4. The CLI reads the results and source file
5. The rewriter finds `Pending` or `(Is ...)` tokens at the recorded positions using simple string scanning and balanced-paren matching
6. It replaces them with `(Is <actual>)` where `<actual>` is the `show` output
7. Without `--accept`, corrections are written to `.tested` files; with `--accept`, the source is rewritten in-place

## Roadmap

Porting features from the original [judge](https://github.com/ianthehenry/judge) (Janet). Checked items are done.

### Phase 1: MVP (done)

- [x] `test` with `Pending` / `(Is ...)` syntax
- [x] `deftest` groups
- [x] `--accept` mode (rewrite source in-place)
- [x] `.tested` file output
- [x] Recursive file discovery (skips hidden files/dirs)
- [x] ANSI color diff output with `NO_COLOR` env var
- [x] Exit 0 for pass, exit 1 for failures
- [x] Preserves file permissions on accept
- [x] Cram test suite (basic, exit-codes, accepting, no-color)

### Phase 2: Better output

- [ ] Pretty printer for long/nested values (multi-line with indentation)
- [ ] Exit code 2 for compile/runtime errors (vs 1 for test failures)
- [ ] `--color` / `--no-color` explicit CLI flags
- [ ] Verbose mode prints deftest names

### Phase 3: Interactive mode

- [ ] `-i` / `--interactive` flag
- [ ] Per-test prompts: y/n/a/A/d/q/Q
- [ ] Scope control: accept-file (a), accept-all (A), skip-file (d), quit (q/Q)

### Phase 4: CLI filters

- [ ] `--name PREFIX` — run tests whose name starts with prefix
- [ ] `--name-exact NAME` — exact name match
- [ ] `--not FILE` — exclude a file or directory
- [ ] `--not-name PREFIX` / `--not-name-exact NAME`
- [ ] `FILE:LINE:COL` targeting for editor integration

### Phase 5: Stdout capture

- [ ] `testStdout` — capture and snapshot stdout from an expression

### Phase 6: Advanced

- [ ] Float precision — smart serialization that round-trips without extra digits
- [ ] File change detection — refuse to overwrite if source changed during run
- [ ] Custom `Snapshot` typeclass (alternative to `show`)
- [ ] `testError` — test that an expression throws, snapshot the error message

### Not applicable

Some judge features rely on Janet-specific semantics and won't be ported:
cyclic data structures, mutable value formatting, macro expansion testing,
module cache semantics, bracket/tuple distinction, `deftest-type` lifecycle hooks.

## Environment

- `NO_COLOR` — set to any value to disable ANSI color output

## Inspired by

- [judge](https://github.com/ianthehenry/judge) (Janet) — the original inline snapshot testing tools this project ports to Haskell
