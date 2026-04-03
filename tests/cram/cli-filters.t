  $ source $TESTDIR/scaffold

  $ use <<EOF
  > import ExpectTest
  > main :: IO ()
  > main = judge $ do
  >   deftest "first" $ do
  >     test (1 :: Int) (Is 1)
  >   deftest "second" $ do
  >     test (2 :: Int) (Is 2)
  >   deftest "first-extra" $ do
  >     test (3 :: Int) (Is 3)
  > EOF

Runs everything by default:

  $ judge --verbose script.hs
  ! <dim># $PWD/script.hs</>
  ! running test: first
  ! running test: second
  ! running test: first-extra
  ! 3 passed 0 failed

Name matches prefix:

  $ judge --name fir --verbose script.hs
  ! <dim># $PWD/script.hs</>
  ! running test: first
  ! running test: first-extra
  ! 2 passed 0 failed 1 skipped

Name exact does not match prefix:

  $ judge --name-exact fir --verbose script.hs
  ! 0 passed 3 skipped
  [1]

Name exact matches full name:

  $ judge --name-exact first --verbose script.hs
  ! <dim># $PWD/script.hs</>
  ! running test: first
  ! 1 passed 0 failed 2 skipped

Exclude by name prefix:

  $ judge --not-name first --verbose script.hs
  ! <dim># $PWD/script.hs</>
  ! running test: second
  ! 1 passed 0 failed 2 skipped

Exclude by exact name:

  $ judge --not-name-exact first --verbose script.hs
  ! <dim># $PWD/script.hs</>
  ! running test: second
  ! running test: first-extra
  ! 2 passed 0 failed 1 skipped

Exclude a file:

  $ use other.hs <<EOF
  > import ExpectTest
  > main :: IO ()
  > main = judge $ do
  >   test (99 :: Int) (Is 99)
  > EOF
  $ judge --not script.hs --verbose script.hs other.hs
  ! <dim># $PWD/other.hs</>
  ! running test: other.hs:4:3
  ! 1 passed 0 failed

FILE:LINE:COL targeting for editor integration:

  $ judge --verbose script.hs:5:5
  ! <dim># $PWD/script.hs</>
  ! running test: first
  ! 1 passed 0 failed 2 skipped

  $ judge --verbose script.hs:7:5
  ! <dim># $PWD/script.hs</>
  ! running test: second
  ! 1 passed 0 failed 2 skipped
