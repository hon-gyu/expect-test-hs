module ExpectTest.Color
  ( red
  , green
  , dim
  , colorize
  , isColorEnabled
  ) where

import Data.Text (Text)
import qualified Data.Text as T
import System.Environment (lookupEnv)
import System.IO.Unsafe (unsafePerformIO)

-- | Whether color output is enabled (checks NO_COLOR env var).
{-# NOINLINE isColorEnabled #-}
isColorEnabled :: Bool
isColorEnabled = unsafePerformIO $ do
  noColor <- lookupEnv "NO_COLOR"
  case noColor of
    Nothing -> return True
    Just _  -> return False

-- | Wrap text with an ANSI code if color is enabled.
colorize :: Text -> Text -> Text
colorize code txt
  | isColorEnabled = "\ESC[" <> code <> "m" <> txt <> "\ESC[0m"
  | otherwise      = txt

-- | Red text.
red :: Text -> Text
red = colorize "31"

-- | Green text.
green :: Text -> Text
green = colorize "32"

-- | Dim text.
dim :: Text -> Text
dim = colorize "2"
