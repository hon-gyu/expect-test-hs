  $ source $TESTDIR/scaffold

Phase 2: compile/runtime errors should exit 2 (not 1) to distinguish from test failures.

Compile errors exit 2:

  $ use <<EOF
  > import ExpectTest
  > main :: IO ()
  > main = judge $ do
  >   test (1 + "hello") Pending
  > EOF
  $ judge script.hs > /dev/null 2>&1
  [2]

Runtime errors exit 2:

  $ use <<EOF
  > import ExpectTest
  > main :: IO ()
  > main = judge $ do
  >   test (error "boom" :: Int) Pending
  > EOF
  $ judge script.hs > /dev/null 2>&1
  [2]

Test failures still exit 1:

  $ use <<EOF
  > import ExpectTest
  > main :: IO ()
  > main = judge $ do
  >   test (1 + 2) (Is 99)
  > EOF
  $ judge script.hs > /dev/null 2>&1
  [1]

Passing tests still exit 0:

  $ use <<EOF
  > import ExpectTest
  > main :: IO ()
  > main = judge $ do
  >   test (1 + 2) (Is 3)
  > EOF
  $ judge script.hs > /dev/null 2>&1
