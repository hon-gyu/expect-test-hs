  $ source $TESTDIR/scaffold

Fills in the blank:

  $ use <<EOF
  > import ExpectTest
  > main :: IO ()
  > main = judge $ do
  >   test (1 + 2) Pending
  > EOF
  $ judge script.hs
  ! <dim># $PWD/script.hs</>
  ! <red>  test (1 + 2) Pending</>
  ! <grn>  test (1 + 2) (Is 3)</>
  ! 0 passed 1 failed
  [1]

  $ show_tested
  import ExpectTest
  main :: IO ()
  main = judge $ do
    test (1 + 2) (Is 3)

Does not re-format correct results:

  $ use <<EOF
  > import ExpectTest
  > main :: IO ()
  > main = judge $ do
  >   test (1 + 2) (Is 3)
  > EOF
  $ judge script.hs
  ! 1 passed 0 failed

Corrects wrong results:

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

Multiple failures:

  $ use <<EOF
  > import ExpectTest
  > main :: IO ()
  > main = judge $ do
  >   test (1 + 2) Pending
  >   test (map (*2) [1,2,3]) Pending
  > EOF
  $ judge script.hs
  ! <dim># $PWD/script.hs</>
  ! <red>  test (1 + 2) Pending</>
  ! <grn>  test (1 + 2) (Is 3)</>
  ! <red>  test (map (*2) [1,2,3]) Pending</>
  ! <grn>  test (map (*2) [1,2,3]) (Is [2,4,6])</>
  ! 0 passed 2 failed
  [1]

  $ show_tested
  import ExpectTest
  main :: IO ()
  main = judge $ do
    test (1 + 2) (Is 3)
    test (map (*2) [1,2,3]) (Is [2,4,6])
