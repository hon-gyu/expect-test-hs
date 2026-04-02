module ExpectTest.Test
  ( test
  , deftest
  , judge
  ) where

import Control.Exception (SomeException, try)
import Control.Monad (when)
import Control.Monad.State
import Data.Text (Text)
import qualified Data.Text as T
import GHC.Stack (HasCallStack, callStack, getCallStack, SrcLoc(..))
import System.Environment (lookupEnv)

import ExpectTest.Fmt (prettyShow)
import ExpectTest.Types

-- | Extract the user's call site SrcLoc from the call stack.
-- The stack looks like: [getTestLoc call site, test call site, ...]
-- We want the test call site (where the user called @test@).
getTestLoc :: HasCallStack => Maybe SrcLoc
getTestLoc =
  case drop 1 (getCallStack callStack) of
    (_, loc) : _ -> Just loc
    []           -> -- Fallback to first frame if only one
      case getCallStack callStack of
        (_, loc) : _ -> Just loc
        []           -> Nothing

-- | Record a test expectation. Compares @show actual@ with the expected value.
test :: (HasCallStack, Show a) => a -> Expect a -> ExpectTest ()
test actual expected = do
  let loc = getTestLoc
  case loc of
    Nothing -> return ()
    Just srcLoc -> do
      let actualText = prettyShow actual
          (hasExp, expText, passed) = case expected of
            Pending -> (False, T.empty, False)
            Is e    -> let et = prettyShow e
                       in (True, et, actualText == et)
          info = ExpectationInfo
            { expFile        = srcLocFile srcLoc
            , expLine        = srcLocStartLine srcLoc
            , expCol         = srcLocStartCol srcLoc
            , expActual      = actualText
            , expHasExpected = hasExp
            , expExpected    = expText
            , expPassed      = passed
            }
      -- Set source file from first test call
      st <- get
      when (jsSourceFile st == Nothing) $
        modify' $ \s -> s { jsSourceFile = Just (srcLocFile srcLoc) }
      modify' $ \s -> s { jsExpectations = info : jsExpectations s }

-- | Group tests under a name.
deftest :: HasCallStack => String -> ExpectTest () -> ExpectTest ()
deftest _name body = body

-- | Run tests and write results as JSON to the file specified by
-- @EXPECT_TEST_RESULT_FILE@ env var.
judge :: ExpectTest () -> IO ()
judge action = do
  result <- try $ execStateT action initialState
  case result of
    Left (e :: SomeException) -> do
      -- Re-throw so the process exits with non-zero
      error (show e)
    Right st -> do
      writeResults st

writeResults :: ExpectTestState -> IO ()
writeResults st = do
  mResultFile <- lookupEnv "EXPECT_TEST_RESULT_FILE"
  case mResultFile of
    Nothing -> return ()
    Just fp -> do
      let exps = reverse (jsExpectations st)
          json = encodeResults exps
      writeFile fp (T.unpack json)

encodeResults :: [ExpectationInfo] -> Text
encodeResults exps = "[" <> T.intercalate "," (map encodeExp exps) <> "]"

encodeExp :: ExpectationInfo -> Text
encodeExp e = T.concat
  [ "{"
  , "\"file\":", jsonStr (T.pack (expFile e)), ","
  , "\"line\":", T.pack (show (expLine e)), ","
  , "\"col\":", T.pack (show (expCol e)), ","
  , "\"actual\":", jsonStr (expActual e), ","
  , "\"hasExpected\":", if expHasExpected e then "true" else "false", ","
  , "\"expected\":", jsonStr (expExpected e), ","
  , "\"passed\":", if expPassed e then "true" else "false"
  , "}"
  ]

-- | Encode a Text value as a JSON string.
jsonStr :: Text -> Text
jsonStr t = "\"" <> escape t <> "\""
  where
    escape = T.concatMap escChar
    escChar '"'  = "\\\""
    escChar '\\' = "\\\\"
    escChar '\n' = "\\n"
    escChar '\r' = "\\r"
    escChar '\t' = "\\t"
    escChar c    = T.singleton c
