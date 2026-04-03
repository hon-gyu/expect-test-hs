  $ source $TESTDIR/scaffold

Verbose mode prints deftest names:

  $ use <<EOF
  > import ExpectTest
  > main :: IO ()
  > main = judge $ do
  >   deftest "arithmetic" $ do
  >     test (1 + 2) (Is 3)
  >   deftest "strings" $ do
  >     test "hello" (Is "hello")
  > EOF
  $ judge --verbose script.hs
  ! <dim># $PWD/script.hs</>
  ! running test: arithmetic
  ! running test: strings
  ! 2 passed 0 failed

Verbose mode with unnamed tests uses file:line:col:

  $ use <<EOF
  > import ExpectTest
  > main :: IO ()
  > main = judge $ do
  >   test (1 + 2) (Is 3)
  >   test True (Is True)
  > EOF
  $ judge --verbose script.hs
  ! <dim># $PWD/script.hs</>
  ! running test: script.hs:4:3
  ! running test: script.hs:5:3
  ! 2 passed 0 failed
