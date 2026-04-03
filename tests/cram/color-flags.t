  $ source $TESTDIR/scaffold

Explicit --color flag overrides NO_COLOR env var:

  $ use <<EOF
  > import ExpectTest
  > main :: IO ()
  > main = judge $ do
  >   test (1 + 2) Pending
  > EOF
  $ NO_COLOR=1 judge --color script.hs
  ! <dim># $PWD/script.hs</>
  ! <red>  test (1 + 2) Pending</>
  ! <grn>  test (1 + 2) (Is 3)</>
  ! 0 passed 1 failed
  [1]

Explicit --no-color flag disables color even without NO_COLOR:

  $ judge --no-color script.hs
  ! # $PWD/script.hs
  !   test (1 + 2) Pending
  !   test (1 + 2) (Is 3)
  ! 0 passed 1 failed
  [1]
