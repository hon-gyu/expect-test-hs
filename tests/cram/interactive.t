  $ source $TESTDIR/scaffold

Interactive mode allows you to select which tests to patch:

  $ use <<EOF
  > import ExpectTest
  > main :: IO ()
  > main = judge $ do
  >   test (1 :: Int) Pending
  >   test (2 :: Int) Pending
  > EOF

  $ (echo n; echo y) | judge -i script.hs
  ! <dim># $PWD/script.hs</>
  ! <red>  test (1 :: Int) Pending</>
  ! <grn>  test (1 :: Int) (Is 1)</>
  ! Verdict? <dim>[y]naAdqQ?</>
  ! <red>  test (2 :: Int) Pending</>
  ! <grn>  test (2 :: Int) (Is 2)</>
  ! Verdict? <dim>[y]naAdqQ?</>
  ! 0 passed 2 failed
  [1]

  $ cat script.hs
  import ExpectTest
  main :: IO ()
  main = judge $ do
    test (1 :: Int) Pending
    test (2 :: Int) (Is 2)

Default interactive response is yes:

  $ use <<EOF
  > import ExpectTest
  > main :: IO ()
  > main = judge $ do
  >   test (1 :: Int) Pending
  >   test (2 :: Int) Pending
  > EOF

  $ (echo; echo) | judge -i script.hs
  ! <dim># $PWD/script.hs</>
  ! <red>  test (1 :: Int) Pending</>
  ! <grn>  test (1 :: Int) (Is 1)</>
  ! Verdict? <dim>[y]naAdqQ?</>
  ! <red>  test (2 :: Int) Pending</>
  ! <grn>  test (2 :: Int) (Is 2)</>
  ! Verdict? <dim>[y]naAdqQ?</>
  ! 0 passed 2 failed
  [1]

  $ cat script.hs
  import ExpectTest
  main :: IO ()
  main = judge $ do
    test (1 :: Int) (Is 1)
    test (2 :: Int) (Is 2)

Interactive mode prompts for each deftest group, not each expectation:

  $ use <<EOF
  > import ExpectTest
  > main :: IO ()
  > main = judge $ do
  >   deftest "group one" $ do
  >     test (1 :: Int) Pending
  >     test (2 :: Int) Pending
  >   deftest "group two" $ do
  >     test (3 :: Int) Pending
  >     test (4 :: Int) Pending
  > EOF

  $ (echo n; echo y) | judge -i script.hs
  ! <dim># $PWD/script.hs</>
  ! deftest "group one"
  !   <red>    test (1 :: Int) Pending</>
  !   <grn>    test (1 :: Int) (Is 1)</>
  !   <red>    test (2 :: Int) Pending</>
  !   <grn>    test (2 :: Int) (Is 2)</>
  ! Verdict? <dim>[y]naAdqQ?</>
  ! deftest "group two"
  !   <red>    test (3 :: Int) Pending</>
  !   <grn>    test (3 :: Int) (Is 3)</>
  !   <red>    test (4 :: Int) Pending</>
  !   <grn>    test (4 :: Int) (Is 4)</>
  ! Verdict? <dim>[y]naAdqQ?</>
  ! 0 passed 4 failed
  [1]

  $ cat script.hs
  import ExpectTest
  main :: IO ()
  main = judge $ do
    deftest "group one" $ do
      test (1 :: Int) Pending
      test (2 :: Int) Pending
    deftest "group two" $ do
      test (3 :: Int) (Is 3)
      test (4 :: Int) (Is 4)

Interactive help:

  $ use <<EOF
  > import ExpectTest
  > main :: IO ()
  > main = judge $ do
  >   test (1 :: Int) Pending
  > EOF

  $ (echo "?"; echo y) | judge -i script.hs
  ! <dim># $PWD/script.hs</>
  ! <red>  test (1 :: Int) Pending</>
  ! <grn>  test (1 :: Int) (Is 1)</>
  ! Verdict? <dim>[y]naAdqQ?</>
  ! y - patch this test
  ! n - do not patch this test
  ! a - patch this and all subsequent tests in this file
  ! A - patch this and all subsequent tests in all files
  ! d - don't patch this or any subsequent tests in this file
  ! q - quit, patching any selected tests
  ! Q - abort: exit immediately without patching any files
  ! ? - print help
  ! Verdict? <dim>[y]naAdqQ?</>
  ! 0 passed 1 failed
  [1]

Interactive [a] stops prompting for the current file only:

  $ use one.hs <<EOF
  > import ExpectTest
  > main :: IO ()
  > main = judge $ do
  >   test (1 :: Int) Pending
  >   test (2 :: Int) Pending
  > EOF
  $ use two.hs <<EOF
  > import ExpectTest
  > main :: IO ()
  > main = judge $ do
  >   test (1 :: Int) Pending
  >   test (2 :: Int) Pending
  >   test (3 :: Int) Pending
  > EOF

  $ (echo a; echo n; echo a) | judge -i one.hs two.hs
  ! <dim># $PWD/one.hs</>
  ! <red>  test (1 :: Int) Pending</>
  ! <grn>  test (1 :: Int) (Is 1)</>
  ! Verdict? <dim>[y]naAdqQ?</>
  ! <red>  test (2 :: Int) Pending</>
  ! <grn>  test (2 :: Int) (Is 2)</>
  ! <dim># $PWD/two.hs</>
  ! <red>  test (1 :: Int) Pending</>
  ! <grn>  test (1 :: Int) (Is 1)</>
  ! Verdict? <dim>[y]naAdqQ?</>
  ! <red>  test (2 :: Int) Pending</>
  ! <grn>  test (2 :: Int) (Is 2)</>
  ! Verdict? <dim>[y]naAdqQ?</>
  ! <red>  test (3 :: Int) Pending</>
  ! <grn>  test (3 :: Int) (Is 3)</>
  ! 0 passed 5 failed
  [1]

  $ cat one.hs
  import ExpectTest
  main :: IO ()
  main = judge $ do
    test (1 :: Int) (Is 1)
    test (2 :: Int) (Is 2)
  $ cat two.hs
  import ExpectTest
  main :: IO ()
  main = judge $ do
    test (1 :: Int) Pending
    test (2 :: Int) (Is 2)
    test (3 :: Int) (Is 3)

Interactive [A] stops prompting for all files:

  $ use one.hs <<EOF
  > import ExpectTest
  > main :: IO ()
  > main = judge $ do
  >   test (1 :: Int) Pending
  >   test (2 :: Int) Pending
  > EOF
  $ use two.hs <<EOF
  > import ExpectTest
  > main :: IO ()
  > main = judge $ do
  >   test (1 :: Int) Pending
  >   test (2 :: Int) Pending
  >   test (3 :: Int) Pending
  > EOF

  $ (echo A) | judge -i one.hs two.hs
  ! <dim># $PWD/one.hs</>
  ! <red>  test (1 :: Int) Pending</>
  ! <grn>  test (1 :: Int) (Is 1)</>
  ! Verdict? <dim>[y]naAdqQ?</>
  ! <red>  test (2 :: Int) Pending</>
  ! <grn>  test (2 :: Int) (Is 2)</>
  ! <dim># $PWD/two.hs</>
  ! <red>  test (1 :: Int) Pending</>
  ! <grn>  test (1 :: Int) (Is 1)</>
  ! <red>  test (2 :: Int) Pending</>
  ! <grn>  test (2 :: Int) (Is 2)</>
  ! <red>  test (3 :: Int) Pending</>
  ! <grn>  test (3 :: Int) (Is 3)</>
  ! 0 passed 5 failed
  [1]

  $ cat one.hs
  import ExpectTest
  main :: IO ()
  main = judge $ do
    test (1 :: Int) (Is 1)
    test (2 :: Int) (Is 2)
  $ cat two.hs
  import ExpectTest
  main :: IO ()
  main = judge $ do
    test (1 :: Int) (Is 1)
    test (2 :: Int) (Is 2)
    test (3 :: Int) (Is 3)

Interactive [q] writes any staged corrections then exits:

  $ use one.hs <<EOF
  > import ExpectTest
  > main :: IO ()
  > main = judge $ do
  >   test (1 :: Int) Pending
  >   test (2 :: Int) Pending
  > EOF
  $ use two.hs <<EOF
  > import ExpectTest
  > main :: IO ()
  > main = judge $ do
  >   test (1 :: Int) Pending
  >   test (2 :: Int) Pending
  >   test (3 :: Int) Pending
  > EOF

  $ (echo y; echo q) | judge -i one.hs two.hs
  ! <dim># $PWD/one.hs</>
  ! <red>  test (1 :: Int) Pending</>
  ! <grn>  test (1 :: Int) (Is 1)</>
  ! Verdict? <dim>[y]naAdqQ?</>
  ! <red>  test (2 :: Int) Pending</>
  ! <grn>  test (2 :: Int) (Is 2)</>
  ! Verdict? <dim>[y]naAdqQ?</>
  ! 0 passed 2 failed
  [1]

  $ cat one.hs
  import ExpectTest
  main :: IO ()
  main = judge $ do
    test (1 :: Int) (Is 1)
    test (2 :: Int) Pending
  $ cat two.hs
  import ExpectTest
  main :: IO ()
  main = judge $ do
    test (1 :: Int) Pending
    test (2 :: Int) Pending
    test (3 :: Int) Pending

Interactive [Q] aborts without writing anything:

  $ use one.hs <<EOF
  > import ExpectTest
  > main :: IO ()
  > main = judge $ do
  >   test (1 :: Int) Pending
  >   test (2 :: Int) Pending
  > EOF
  $ use two.hs <<EOF
  > import ExpectTest
  > main :: IO ()
  > main = judge $ do
  >   test (1 :: Int) Pending
  >   test (2 :: Int) Pending
  >   test (3 :: Int) Pending
  > EOF

  $ (echo y; echo Q) | judge -i one.hs two.hs
  ! <dim># $PWD/one.hs</>
  ! <red>  test (1 :: Int) Pending</>
  ! <grn>  test (1 :: Int) (Is 1)</>
  ! Verdict? <dim>[y]naAdqQ?</>
  ! <red>  test (2 :: Int) Pending</>
  ! <grn>  test (2 :: Int) (Is 2)</>
  ! Verdict? <dim>[y]naAdqQ?</>
  [1]

  $ cat one.hs
  import ExpectTest
  main :: IO ()
  main = judge $ do
    test (1 :: Int) Pending
    test (2 :: Int) Pending
  $ cat two.hs
  import ExpectTest
  main :: IO ()
  main = judge $ do
    test (1 :: Int) Pending
    test (2 :: Int) Pending
    test (3 :: Int) Pending

Interactive [d] skips rest of current file:

  $ use one.hs <<EOF
  > import ExpectTest
  > main :: IO ()
  > main = judge $ do
  >   test (1 :: Int) Pending
  >   test (2 :: Int) Pending
  >   test (3 :: Int) Pending
  > EOF
  $ use two.hs <<EOF
  > import ExpectTest
  > main :: IO ()
  > main = judge $ do
  >   test (1 :: Int) Pending
  >   test (2 :: Int) Pending
  >   test (3 :: Int) Pending
  > EOF

  $ (echo y; echo d; echo d) | judge -i one.hs two.hs
  ! <dim># $PWD/one.hs</>
  ! <red>  test (1 :: Int) Pending</>
  ! <grn>  test (1 :: Int) (Is 1)</>
  ! Verdict? <dim>[y]naAdqQ?</>
  ! <red>  test (2 :: Int) Pending</>
  ! <grn>  test (2 :: Int) (Is 2)</>
  ! Verdict? <dim>[y]naAdqQ?</>
  ! <red>  test (3 :: Int) Pending</>
  ! <grn>  test (3 :: Int) (Is 3)</>
  ! <dim># $PWD/two.hs</>
  ! <red>  test (1 :: Int) Pending</>
  ! <grn>  test (1 :: Int) (Is 1)</>
  ! Verdict? <dim>[y]naAdqQ?</>
  ! <red>  test (2 :: Int) Pending</>
  ! <grn>  test (2 :: Int) (Is 2)</>
  ! <red>  test (3 :: Int) Pending</>
  ! <grn>  test (3 :: Int) (Is 3)</>
  ! 0 passed 6 failed
  [1]

  $ cat one.hs
  import ExpectTest
  main :: IO ()
  main = judge $ do
    test (1 :: Int) (Is 1)
    test (2 :: Int) Pending
    test (3 :: Int) Pending
  $ cat two.hs
  import ExpectTest
  main :: IO ()
  main = judge $ do
    test (1 :: Int) Pending
    test (2 :: Int) Pending
    test (3 :: Int) Pending
