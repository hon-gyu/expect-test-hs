# expect-test implementation progress

Status as of 2026-04-03. Reference: PLAN.md

## What's done

Everything builds cleanly with `cabal build` (GHC 9.6.7). Zero warnings.

### Library (`src/ExpectTest/`)

| Module | Status | Notes |
|--------|--------|-------|
| `ExpectTest.Types` | Done | `Expect (Pending \| Is a)`, `ExpectTest` monad (StateT over IO), `ExpectationInfo` |
| `ExpectTest.Test` | Done | `test`, `deftest`, `judge` entry point. Writes JSON results to `EXPECT_TEST_RESULT_FILE` env var |
| `ExpectTest.Rewriter` | Done | `findPending`, `findIs` (balanced-paren scanner), `stringSplice`, `rewriteSource` |
| `ExpectTest.Fmt` | Done | `prettyShow` — just `show` for v1 |
| `ExpectTest.Color` | Done | ANSI red/green/dim with `NO_COLOR` env var support |
| `ExpectTest` | Done | Re-exports public API |

### CLI (`app/`)

| Module | Status | Notes |
|--------|--------|-------|
| `ExpectTest.Runner` | Done | File discovery, runghc execution, JSON parsing, diff display, `.tested` files, `--accept` |
| `Main` | Done | optparse-applicative: `--accept/-a`, `--verbose/-v`, positional targets |

### Cram tests (all 4 passing)

```bash
cram --shell=/bin/bash tests/haskell-tests/
# ....
# Ran 4 tests, 0 skipped, 0 failed.
```

| Test file | Status | Cases covered |
|-----------|--------|---------------|
| `basic.t` | Pass | fills in blank, preserves formatting, correct results unchanged, corrects wrong, multiple failures, string values, deftest groups |
| `exit-codes.t` | Pass | failing tests exit 1, passing exit 0, compile errors exit 1, runtime errors exit 1 |
| `accepting.t` | Pass | accept rewrites in-place, accepted file passes, preserves permissions |
| `no-color.t` | Pass | NO_COLOR disables ANSI codes |

## Not in scope for MVP (per PLAN.md)

- `test-error`, `test-stdout`, trust mode, interactive accept
- Custom `Snapshot` typeclass (beyond `show`)
- Multi-line value formatting with indentation alignment
- `--name`, `--not` CLI filters

## How to iterate

```bash
# Build
cabal build

# Run a single cram test
cram --shell=/bin/bash tests/haskell-tests/basic.t

# Run all cram tests
cram --shell=/bin/bash tests/haskell-tests/

# Manual smoke test
cabal exec -- expect-test-exe path/to/test.hs
```

## Naming

The project is called **expect-test** (not judge). The PLAN.md still says "judge" but all code uses:
- Package: `expect-test`
- Executable: `expect-test-exe`
- Modules: `ExpectTest.*`
- The user-facing API function is still called `judge` (as in `judge $ do ...`)
- Internal env var: `EXPECT_TEST_RESULT_FILE`
