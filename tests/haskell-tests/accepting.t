  $ source $TESTDIR/scaffold

Accept rewrites source in-place:

  $ use <<EOF
  > import ExpectTest
  > main :: IO ()
  > main = judge $ do
  >   test (1 + 2) Pending
  > EOF
  $ judge --accept script.hs
  ! <dim># $PWD/script.hs</>
  ! <red>  test (1 + 2) Pending</>
  ! <grn>  test (1 + 2) (Is 3)</>
  ! 0 passed 1 failed
  [1]

  $ cat script.hs
  import ExpectTest
  main :: IO ()
  main = judge $ do
    test (1 + 2) (Is 3)

Accepted file now passes:

  $ judge script.hs
  ! 1 passed 0 failed

Accept preserves file permissions:

  $ use <<EOF
  > import ExpectTest
  > main :: IO ()
  > main = judge $ do
  >   test (1 + 2) Pending
  > EOF
  $ chmod 755 script.hs
  $ judge --accept script.hs
  ! <dim># $PWD/script.hs</>
  ! <red>  test (1 + 2) Pending</>
  ! <grn>  test (1 + 2) (Is 3)</>
  ! 0 passed 1 failed
  [1]

  $ stat -c %a script.hs
  755
