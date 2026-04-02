# Plan: Port judge to Haskell (MVP — inline snapshots with source rewriting)

judge (janet, original implementaion) and (judge-racket, racket port) can be found in vendor/

## Scope

Basic inline snapshot testing with source rewriting. No test-macro, no trust mode,
no interactive accept. Just: `test`, `deftest`, `--accept`, pretty printer, CLI runner.

Toolchain: cabal + ghcup.

## The core design problem

Judge exploits homoiconicity: macros capture source position, `read` finds expression
boundaries, and the rewriter does byte-level s-expression surgery. Haskell has none
of these. The design below works around each gap.

## API design

### Source position: `HasCallStack` (no Template Haskell needed)

`HasCallStack` gives us `SrcLoc` with file, line, and column at the call site.
This is enough for the rewriter to locate the test form in source.

### Test syntax: `Expect a` data type

```haskell
data Expect a = Pending | Is a

test :: (HasCallStack, Show a) => a -> Expect a -> Judge ()
```

Comparison is done on `show` output (printed representations), matching how
Janet/Racket judge works. No `Eq` constraint needed.

Usage:
```haskell
import Judge

main :: IO ()
main = judge $ do
  test (1 + 2) Pending
  test (map (*2) [1,2,3]) Pending
```

After `judge --accept`:
```haskell
import Judge

main :: IO ()
main = judge $ do
  test (1 + 2) (Is 3)
  test (map (*2) [1,2,3]) (Is [2, 4, 6])
```

**Why this approach:**
- One function, one type — no overloading tricks or TH splices
- `Pending` and `(Is ...)` are fixed syntactic patterns the rewriter can find
  by simple string/delimiter matching — no Haskell parser needed
- Type-safe: `Is "hello"` won't typecheck against `test (1 + 2)`

### Alternatives considered and rejected

| Approach | Problem |
|----------|---------|
| Two functions (`test` / `testEq`) | Rewriter must rename function — more complex |
| Operator (`test expr @= 3`) | Needs intermediate type; `HasCallStack` on operator is awkward |
| TH quasiquoter (`[judge| 1+2 |]`) | Heavy syntax; compile-time only |
| Comment-based (`-- => 3`) | Expected value not checked at compile time |

## Architecture

```
judge-hs/
  judge-hs.cabal
  src/
    Judge.hs              -- re-exports, `judge` entry point
    Judge/
      Types.hs            -- Expect, TestResult, TestInfo, ExpectationInfo
      Test.hs             -- `test`, `deftest` implementations
      Rewriter.hs         -- source text manipulation
      Fmt.hs              -- pretty printer (value → valid Haskell source)
      Runner.hs           -- file discovery, compile/run, orchestrate rewrites
      Color.hs            -- ANSI color with NO_COLOR support
  app/
    Main.hs               -- CLI entry point
  tests/
    haskell-tests/
      scaffold            -- shared cram test helpers
      basic.t             -- core test behavior
      exit-codes.t        -- exit code behavior
      accepting.t         -- --accept mode
      no-color.t          -- NO_COLOR support
```

### Two components

1. **Library** (`Judge`): provides `test`, `deftest`, `judge` (runs tests and
   writes structured results to a temp file as JSON)
2. **CLI** (`judge-exe`): discovers `.hs` files, runs each with `runghc`,
   reads result JSON, applies rewrites, handles `--accept`

### Execution flow

```
User writes:   test (1 + 2) Pending
                     │
       ┌─────────────┘
       ▼
1. CLI discovers .hs files
2. CLI runs each file with `runghc` (or compiled)
3. Library `judge` function:
   a. Runs tests in Judge monad (IO + State)
   b. Each `test` call records: {srcLoc, actual, hasExpected}
   c. Writes results as JSON to a temp file (path from env var)
4. CLI reads results
5. CLI reads source file
6. Rewriter:
   a. For each result where actual ≠ expected (or Pending):
      - Find `Pending` or `(Is <old>)` at the recorded position
      - Replace with `(Is <new>)` where <new> = prettyPrint actual
   b. Apply all non-overlapping splices
7. Write .tested file (or accept in-place with --accept)
```

## Module details

### Rewriter (the hard part, but simplified by `Expect`)

The rewriter's job is dramatically simpler than Racket's because it only needs
to find and replace `Pending` or `(Is ...)` — not arbitrary Haskell expressions.

**Finding `Pending`:**
- From the `test` call's line/col, scan forward for the literal token `Pending`
- Replace with `(Is <pretty-printed value>)`

**Finding `(Is ...)`:**
- From the `test` call's line/col, scan forward for `(Is `
- Use balanced-paren counting to find the matching `)`
- Replace the whole `(Is <old>)` with `(Is <new>)`

**String splice:** Same algorithm as Racket — collect non-overlapping
(start, length, replacement) triples, apply in order.

**Multi-line values:** Indent continuation lines to align with the `(Is ` column,
same as Racket's `reindent-continuation`.

### Pretty printer (Fmt)

Must produce valid Haskell expression strings that round-trip through GHC.

```
Int, Integer     → show (works: "42", "-3")
Double, Float    → show with precision handling
String           → show (works: "\"hello\"")
Bool             → show (works: "True", "False")
Char             → show (works: "'a'")
[a]              → "[1, 2, 3]" with line-breaking at width
(a, b)           → "(1, 2)"
Maybe a          → "Nothing" or "(Just 3)"
Either a b       → "(Left 1)" or "(Right 2)"
Map k v          → parenthesized: "(Map.fromList [(k, v)])"
```

For v1, just use `show`. It produces valid Haskell for all base types.
A `Snapshot` typeclass can be added later for custom formatting.

### Test monad

```haskell
type Judge = StateT JudgeState IO

data JudgeState = JudgeState
  { results     :: [TestResult]
  , currentTest :: Maybe TestInfo
  , sourceFile  :: FilePath    -- from first HasCallStack loc
  }
```

### `deftest`

```haskell
deftest :: HasCallStack => String -> Judge () -> Judge ()
deftest name body = do
  -- push test context
  -- run body (which calls `test` inside)
  -- pop test context, record results
```

### CLI flags

```
judge [OPTIONS] [FILES/DIRS...]

  -a, --accept    Accept all corrections (rewrite source in-place)
  -v, --verbose   Show test names
  --no-color      Disable colored output
  --name PREFIX   Only run tests whose name starts with PREFIX
  --not TARGET    Exclude file or directory
```

## Testing strategy: cram tests

Same approach as Janet and Racket: use cram (Python) for end-to-end CLI tests.
Each `.t` file sources a shared scaffold and exercises the judge CLI.

### Scaffold (`tests/haskell-tests/scaffold`)

```bash
set -uo pipefail
DEFAULT_FILE=script.hs
root=$(dirname $TESTDIR)
HERE=$PWD

use() {
  local file
  file=${1:-$DEFAULT_FILE}
  cat > "$file"
}

sanitize() {
  sed -E -e 's/\x1b\[31m/<red>/g' \
  | sed -E -e 's/\x1b\[32m/<grn>/g' \
  | sed -E -e 's/\x1b\[2m/<dim>/g' \
  | sed -E -e 's|\x1b\[0m|</>|g' \
  | sed -E -e "s|$PWD|\$PWD|g"
}

judge() {
  # judge-exe writes stderr (diffs, summary); stdout is user output
  # swap stderr/stdout so cram captures both, prefix stderr with !
  (judge-exe "$@" 3>&1 1>&2 2>&3 3>&- \
    | sed -e 's/^/! /') 2>&1 \
  | sanitize
}

show_tested() {
  local file
  file=${1:-$DEFAULT_FILE}
  cat "$file.tested"
}
```

Key differences from Racket scaffold:
- `DEFAULT_FILE=script.hs` (not `.rkt`)
- `judge-exe` (our compiled CLI) instead of `raco judge`
- No `#lang` line in test files
- No `relative_path_to` needed (runghc handles module resolution)

### Test portability from Racket

| Racket test | Port to Haskell? | Notes |
|-------------|------------------|-------|
| `basic.t` — fills in blank | Yes | `Pending` → `(Is 3)` instead of inserting 3rd sexp arg |
| `basic.t` — long values multiline | Yes | Same concept, Haskell formatting |
| `basic.t` — preserves formatting | Yes | Only `Pending`/`(Is ...)` changes |
| `basic.t` — corrects wrong result | Yes | `(Is 4)` → `(Is 3)` |
| `basic.t` — does not reformat correct | Yes | Exact same behavior |
| `basic.t` — uncaught exceptions | Yes | Exception in `Judge` monad |
| `basic.t` — multiple failures | Yes | Same |
| `basic.t` — test-error | **No** | Defer test-error to v2 |
| `exit-codes.t` — load errors | Yes | `runghc` compile error |
| `exit-codes.t` — runtime errors | Yes | Exception before tests run |
| `exit-codes.t` — failing tests | Yes | Same |
| `exit-codes.t` — no tests found | Yes | Same |
| `accepting.t` — preserves perms | Yes | Same file acceptance logic |
| `no-color.t` | Yes | Same `NO_COLOR` check |
| `stdout.t` — test-stdout | **No** | Defer to v2 |
| `cycles.t` | **No** | Haskell values are immutable, no cycles |
| `custom-tester.t` | **No** | Defer to v2 |

### Example: `basic.t` for Haskell

```
  $ source $TESTDIR/scaffold

Fills in the blank:

  $ use <<EOF
  > import Judge
  > main = judge $ do
  >   test (1 + 2) Pending
  > EOF
  $ judge
  ! <dim># $PWD/script.hs</>
  ! <red>  test (1 + 2) Pending</>
  ! <grn>  test (1 + 2) (Is 3)</>
  ! 0 passed 1 failed
  [1]

  $ show_tested
  import Judge
  main = judge $ do
    test (1 + 2) (Is 3)

Does not re-format correct results:

  $ use <<EOF
  > import Judge
  > main = judge $ do
  >   test (1 + 2) (Is 3)
  > EOF
  $ judge
  ! 1 passed 0 failed

Corrects wrong results:

  $ use <<EOF
  > import Judge
  > main = judge $ do
  >   test (1 + 2) (Is 99)
  > EOF
  $ judge
  ! <dim># $PWD/script.hs</>
  ! <red>  test (1 + 2) (Is 99)</>
  ! <grn>  test (1 + 2) (Is 3)</>
  ! 0 passed 1 failed
  [1]
```

### What the diff shows

In Racket, the diff shows the entire `(test ...)` form:
```
<red>(test (+ 1 2))</>
<grn>(test (+ 1 2) 3)</>
```

In Haskell, the diff shows the line containing the test call:
```
<red>  test (1 + 2) Pending</>
<grn>  test (1 + 2) (Is 3)</>
```

This is actually simpler — we just show the full source line before/after,
rather than extracting the form text.

## Implementation order

### Step 1: Project scaffold
- `cabal init` with GHC version from ghcup
- Set up `src/`, `app/`, `tests/haskell-tests/`
- Dependencies: `aeson`, `optparse-applicative`, `filepath`, `directory`,
  `process` (for `runghc`), `containers`, `mtl`
- Write scaffold and first cram test skeleton (basic.t with one case)

### Step 2: Types + Test monad
- `Types.hs`: `Expect`, `TestResult`, `ExpectationInfo`, `JudgeState`
- `Test.hs`: `test`, `deftest`, `judge` entry point
- Write results to JSON temp file on completion
- **Verify**: first cram test case passes (fills in the blank)

### Step 3: Rewriter
- `Rewriter.hs`: `findPending`, `findIs`, `stringSplice`, `rewriteSource`
- Balanced-delimiter scanner for `(Is ...)`
- **Verify**: show_tested output matches in cram test

### Step 4: Pretty printer
- Start with `show` for v1
- Add line-breaking for long values
- **Verify**: multiline cram test case passes

### Step 5: Runner / CLI
- `Runner.hs`: file discovery, `runghc` execution, result JSON parsing
- `Main.hs`: CLI with `optparse-applicative`
- `Color.hs`: ANSI helpers with NO_COLOR
- **Verify**: exit-codes.t, accepting.t, no-color.t pass

### Step 6: Full cram test suite
- Port remaining applicable test cases
- Run `cram tests/haskell-tests/`

## Estimated size

| Module | LOC (est.) |
|--------|-----------|
| Types | ~60 |
| Test | ~100 |
| Fmt | ~80 (v1: mostly `show`) |
| Rewriter | ~120 |
| Runner | ~150 |
| Color | ~30 |
| CLI Main | ~50 |
| **Total** | **~590** |
