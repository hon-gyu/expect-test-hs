  $ source $TESTDIR/scaffold

Long values wrap to multiple lines:

  $ use <<EOF
  > import ExpectTest
  > main :: IO ()
  > main = judge $ do
  >   test (replicate 20 "hello") Pending
  > EOF
  $ judge --accept script.hs
  ! <dim># $PWD/script.hs</>
  ! <red>  test (replicate 20 "hello") Pending</>
  ! <grn>  test (replicate 20 "hello")</>
  ! <grn>       (Is ["hello"</>
  ! <grn>           ,"hello"</>
  ! <grn>           ,"hello"</>
  ! <grn>           ,"hello"</>
  ! <grn>           ,"hello"</>
  ! <grn>           ,"hello"</>
  ! <grn>           ,"hello"</>
  ! <grn>           ,"hello"</>
  ! <grn>           ,"hello"</>
  ! <grn>           ,"hello"</>
  ! <grn>           ,"hello"</>
  ! <grn>           ,"hello"</>
  ! <grn>           ,"hello"</>
  ! <grn>           ,"hello"</>
  ! <grn>           ,"hello"</>
  ! <grn>           ,"hello"</>
  ! <grn>           ,"hello"</>
  ! <grn>           ,"hello"</>
  ! <grn>           ,"hello"</>
  ! <grn>           ,"hello"])</>
  ! 0 passed 1 failed
  [1]

  $ cat script.hs
  import ExpectTest
  main :: IO ()
  main = judge $ do
    test (replicate 20 "hello")
         (Is ["hello"
             ,"hello"
             ,"hello"
             ,"hello"
             ,"hello"
             ,"hello"
             ,"hello"
             ,"hello"
             ,"hello"
             ,"hello"
             ,"hello"
             ,"hello"
             ,"hello"
             ,"hello"
             ,"hello"
             ,"hello"
             ,"hello"
             ,"hello"
             ,"hello"
             ,"hello"])

Accepted multi-line value round-trips:

  $ judge script.hs
  ! 1 passed 0 failed

Large nested data structure renders across multiple lines:

  $ use <<EOF
  > import ExpectTest
  > import qualified Data.Map as Map
  > main :: IO ()
  > main = judge $ do
  >   test (Map.fromList [("clipboard", "Hello"), ("cx", "0"), ("cy", "0"), ("dirty", "0"), ("filename", ""), ("filetype", ""), ("leftmargin", "4"), ("linenumbers", "true")]) Pending
  > EOF
  $ judge --accept script.hs
  ! <dim># $PWD/script.hs</>
  ! <red>  test (Map.fromList [("clipboard", "Hello"), ("cx", "0"), ("cy", "0"), ("dirty", "0"), ("filename", ""), ("filetype", ""), ("leftmargin", "4"), ("linenumbers", "true")]) Pending</>
  ! <grn>  test (Map.fromList [("clipboard", "Hello"), ("cx", "0"), ("cy", "0"), ("dirty", "0"), ("filename", ""), ("filetype", ""), ("leftmargin", "4"), ("linenumbers", "true")])</>
  ! <grn>       (Is (fromList [ ("clipboard","Hello")</>
  ! <grn>                     , ("cx","0")</>
  ! <grn>                     , ("cy","0")</>
  ! <grn>                     , ("dirty","0")</>
  ! <grn>                     , ("filename","")</>
  ! <grn>                     , ("filetype","")</>
  ! <grn>                     , ("leftmargin","4")</>
  ! <grn>                     , ("linenumbers","true")]))</>
  ! 0 passed 1 failed
  [1]

  $ judge script.hs
  ! 1 passed 0 failed

Short values stay on one line:

  $ use <<EOF
  > import ExpectTest
  > main :: IO ()
  > main = judge $ do
  >   test [1, 2, 3 :: Int] Pending
  > EOF
  $ judge --accept script.hs
  ! <dim># $PWD/script.hs</>
  ! <red>  test [1, 2, 3 :: Int] Pending</>
  ! <grn>  test [1, 2, 3 :: Int] (Is [1,2,3])</>
  ! 0 passed 1 failed
  [1]

  $ cat script.hs
  import ExpectTest
  main :: IO ()
  main = judge $ do
    test [1, 2, 3 :: Int] (Is [1,2,3])
