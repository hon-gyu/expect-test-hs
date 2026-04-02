module ExpectTest.Runner
  ( runExpectTest
  , Options(..)
  ) where

import Control.Monad (forM_, when, unless)
import Data.Aeson (Value(..), decode)
import qualified Data.Aeson.KeyMap as KM
import qualified Data.ByteString.Lazy as BL
import qualified Data.Text as T
import qualified Data.Text.IO as TIO
import Data.Text (Text)
import qualified Data.Vector as V
import System.Directory (doesFileExist, doesDirectoryExist,
                         listDirectory, getPermissions, setPermissions,
                         makeAbsolute)
import System.Environment (getEnvironment)
import System.Exit (exitWith, ExitCode(..), exitFailure)
import System.FilePath ((</>), takeExtension)
import System.IO (hPutStrLn, stderr, hGetContents', hClose)
import System.IO.Temp (withSystemTempFile)
import System.Process (CreateProcess(..), proc, createProcess, waitForProcess,
                       StdStream(..))

import ExpectTest.Color (red, green, dim)
import ExpectTest.Rewriter (rewriteSource)

data Options = Options
  { optAccept  :: !Bool
  , optVerbose :: !Bool
  , optTargets :: ![FilePath]
  } deriving (Show)

-- | Main entry point: discover files, run tests, report results.
runExpectTest :: Options -> IO ()
runExpectTest opts = do
  files <- discoverFiles (optTargets opts)
  when (null files) $ do
    hPutStrLn stderr "no test files found"
    exitFailure

  (totalPassed, totalFailed) <- foldFiles opts files
  let summaryLine = show totalPassed ++ " passed " ++
                    show totalFailed ++ " failed"
  hPutStrLn stderr summaryLine

  when (totalFailed > 0) $
    exitWith (ExitFailure 1)

foldFiles :: Options -> [FilePath] -> IO (Int, Int)
foldFiles opts files = go files 0 0
  where
    go [] passed failed = return (passed, failed)
    go (f:fs) passed failed = do
      (p, fl) <- runOneFile opts f
      go fs (passed + p) (failed + fl)

-- | Discover .hs files from targets (files or directories).
discoverFiles :: [FilePath] -> IO [FilePath]
discoverFiles targets
  | null targets = discoverInDir "."
  | otherwise    = concat <$> mapM discoverTarget targets

discoverTarget :: FilePath -> IO [FilePath]
discoverTarget path = do
  isFile <- doesFileExist path
  isDir  <- doesDirectoryExist path
  if isFile then return [path]
  else if isDir then discoverInDir path
  else do
    hPutStrLn stderr $ "not found: " ++ path
    return []

discoverInDir :: FilePath -> IO [FilePath]
discoverInDir dir = do
  entries <- listDirectory dir
  let visible = filter (not . isHidden) entries
  fmap concat $ mapM (\e -> do
    let full = dir </> e
    isFile' <- doesFileExist full
    isDir'  <- doesDirectoryExist full
    if isFile' && takeExtension e == ".hs"
      then return [full]
    else if isDir'
      then discoverInDir full
    else return []
    ) visible
  where
    isHidden ('.':_) = True
    isHidden _       = False

-- | Run a single .hs file, return (passed, failed) counts.
runOneFile :: Options -> FilePath -> IO (Int, Int)
runOneFile opts file = do
  absFile <- makeAbsolute file

  exists <- doesFileExist absFile
  unless exists $ do
    hPutStrLn stderr $ "file not found: " ++ file
    exitWith (ExitFailure 1)

  src <- TIO.readFile absFile

  withSystemTempFile "expect-test-results.json" $ \tmpFile tmpHandle -> do
    hClose tmpHandle

    -- Build env with EXPECT_TEST_RESULT_FILE
    currentEnv <- getEnvironment
    let env' = currentEnv ++ [("EXPECT_TEST_RESULT_FILE", tmpFile)]

    -- Run with runghc via cabal exec to get the judge-hs package in scope
    let cp = (proc "runghc" [absFile])
              { env = Just env'
              , std_out = CreatePipe
              , std_err = CreatePipe
              }
    (_, mStdout, mStderr, ph) <- createProcess cp
    exitCode <- waitForProcess ph
    stdoutStr <- maybe (return "") hGetContents' mStdout
    stderrStr <- maybe (return "") hGetContents' mStderr

    case exitCode of
      ExitFailure _ -> do
        -- Could be compile error or runtime error
        let errOutput = if null stderrStr then stdoutStr else stderrStr
        unless (null errOutput) $
          hPutStrLn stderr errOutput
        exitWith (ExitFailure 1)
      ExitSuccess -> return ()

    -- Parse results JSON
    jsonBytes <- BL.readFile tmpFile
    case decode jsonBytes of
      Nothing -> return (0, 0)
      Just results ->
        processResults opts file absFile src results

-- | Process test results: show diffs, write .tested file, handle --accept.
processResults :: Options -> FilePath -> FilePath -> Text
               -> Value -> IO (Int, Int)
processResults opts _relFile absFile src (Array arr) = do
  let exps = V.toList arr
  if null exps then return (0, 0)
  else do
    let (passed, failed, corrections) = categorize src exps

    unless (null corrections) $ do
      TIO.hPutStrLn stderr (dim ("# " <> T.pack absFile))
      forM_ corrections $ \(_line, _col, _hasExp, _actual, oldLineText, newLineText) -> do
        TIO.hPutStrLn stderr (red oldLineText)
        TIO.hPutStrLn stderr (green newLineText)

    unless (null corrections) $ do
      let allCorrections = map (\(l, c, h, a, _, _) -> (l, c, h, a)) corrections
          rewritten = rewriteSource src allCorrections
      if optAccept opts
        then do
          perms <- getPermissions absFile
          TIO.writeFile absFile rewritten
          setPermissions absFile perms
        else do
          let testedFile = absFile ++ ".tested"
          TIO.writeFile testedFile rewritten

    return (passed, failed)
processResults _ _ _ _ _ = return (0, 0)

-- | Categorize expectations into passed/failed, collecting corrections for failures.
-- For each failure, compute both the old and new source lines for the diff display.
categorize :: Text -> [Value] -> (Int, Int, [(Int, Int, Bool, Text, Text, Text)])
categorize src = foldl go (0, 0, [])
  where
    srcLines = T.lines src

    go (p, f, cs) (Object obj) =
      let passed = lookupBool "passed" obj
          line = lookupInt "line" obj
          col = lookupInt "col" obj
          hasExp = lookupBool "hasExpected" obj
          actual = lookupText "actual" obj
          oldLine = if line - 1 < length srcLines
                    then T.stripEnd (srcLines !! (line - 1))
                    else ""
          -- Compute what the new line looks like after rewrite
          rewritten = rewriteSource src [(line, col, hasExp, actual)]
          newLines = T.lines rewritten
          newLine = if line - 1 < length newLines
                    then T.stripEnd (newLines !! (line - 1))
                    else ""
      in if passed
         then (p + 1, f, cs)
         else (p, f + 1, cs ++ [(line, col, hasExp, actual, oldLine, newLine)])
    go acc _ = acc

    lookupBool key obj = case KM.lookup key obj of
      Just (Bool b) -> b
      _             -> False
    lookupInt key obj = case KM.lookup key obj of
      Just (Number n) -> round n
      _               -> 0
    lookupText key obj = case KM.lookup key obj of
      Just (String t) -> t
      _               -> ""
