  $ source $TESTDIR/scaffold

Failing tests exit 1:

  $ use <<EOF
  > import ExpectTest
  > main :: IO ()
  > main = judge $ do
  >   test (1 + 2) (Is 99)
  > EOF
  $ judge script.hs
  ! <dim># $PWD/script.hs</>
  ! <red>  test (1 + 2) (Is 99)</>
  ! <grn>  test (1 + 2) (Is 3)</>
  ! 0 passed 1 failed
  [1]

Passing tests exit 0:

  $ use <<EOF
  > import ExpectTest
  > main :: IO ()
  > main = judge $ do
  >   test (1 + 2) (Is 3)
  > EOF
  $ judge script.hs
  ! 1 passed 0 failed
