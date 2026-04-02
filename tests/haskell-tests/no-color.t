  $ source $TESTDIR/scaffold

NO_COLOR disables ANSI codes:

  $ use <<EOF
  > import ExpectTest
  > main :: IO ()
  > main = judge $ do
  >   test (1 + 2) Pending
  > EOF
  $ NO_COLOR=1 judge script.hs
  ! # $PWD/script.hs
  !   test (1 + 2) Pending
  !   test (1 + 2) (Is 3)
  ! 0 passed 1 failed
  [1]
