module ExpectTest.Rewriter
  ( rewriteSource
  , Splice(..)
  ) where

import Data.Char (isSpace)
import Data.List (sortBy)
import Data.Ord (comparing)
import Data.Text (Text)
import qualified Data.Text as T

-- | A splice describes a replacement in source text.
data Splice = Splice
  { spliceStart  :: !Int   -- ^ byte offset (0-based)
  , spliceLength :: !Int   -- ^ number of bytes to replace
  , spliceNew    :: !Text  -- ^ replacement text
  } deriving (Show)

-- | Apply non-overlapping splices to source text.
-- Splices are sorted by start position and applied right-to-left
-- so earlier offsets remain valid.
stringSplice :: Text -> [Splice] -> Text
stringSplice src splices =
  let sorted = sortBy (flip $ comparing spliceStart) splices
  in foldl applySplice src sorted
  where
    applySplice txt (Splice start len new) =
      let (before, rest) = T.splitAt start txt
          after = T.drop len rest
      in before <> new <> after

-- | Convert (1-based line, 1-based col) to a 0-based byte offset.
posToByteIndex :: Text -> Int -> Int -> Int
posToByteIndex src line col =
  let allLines = T.splitOn "\n" src
      -- sum of lengths of lines before target + newline chars
      lineOffset = sum [ T.length (allLines !! i) + 1 | i <- [0 .. line - 2] ]
  in lineOffset + col - 1

-- | Find the splice for a Pending token starting search from the given position.
-- Returns a Splice that replaces @Pending@ with @(Is <value>)@.
findPending :: Text -> Int -> Int -> Text -> Maybe Splice
findPending src line col actualText =
  let startIdx = posToByteIndex src line col
      afterStart = T.drop startIdx src
      -- Scan forward for "Pending" token
      mOffset = findToken "Pending" afterStart
  in case mOffset of
    Nothing -> Nothing
    Just offset ->
      let absStart = startIdx + offset
          replacement = "(Is " <> actualText <> ")"
      in Just (Splice absStart (T.length "Pending") replacement)

-- | Find the splice for an @(Is ...)@ form starting search from the given position.
-- Uses balanced-paren counting to find the end of the form.
findIs :: Text -> Int -> Int -> Text -> Maybe Splice
findIs src line col actualText =
  let startIdx = posToByteIndex src line col
      afterStart = T.drop startIdx src
      -- Scan forward for "(Is " token
      mOffset = findToken "(Is " afterStart
  in case mOffset of
    Nothing -> Nothing
    Just offset ->
      let absStart = startIdx + offset
          -- Find matching close paren using balanced counting
          formText = T.drop (startIdx + offset) src
          mLen = balancedParenLength formText
      in case mLen of
        Nothing  -> Nothing
        Just len ->
          let replacement = "(Is " <> actualText <> ")"
          in Just (Splice absStart len replacement)

-- | Find the byte offset of a token within text.
findToken :: Text -> Text -> Maybe Int
findToken token txt = go 0 txt
  where
    go _ remaining | T.null remaining = Nothing
    go idx remaining
      | token `T.isPrefixOf` remaining = Just idx
      | otherwise = go (idx + 1) (T.drop 1 remaining)

-- | Find the length of a balanced parenthesized form starting with @(@.
balancedParenLength :: Text -> Maybe Int
balancedParenLength txt
  | T.null txt = Nothing
  | T.head txt /= '(' = Nothing
  | otherwise = go 0 0 txt
  where
    go _ _ remaining | T.null remaining = Nothing
    go idx depth remaining =
      let c = T.head remaining
          depth' = case c of
            '(' -> depth + 1
            ')' -> depth - 1
            _   -> depth
          idx' = idx + 1
      in if depth' == 0
         then Just idx'
         else go idx' depth' (T.drop 1 remaining)

-- | Rewrite source text with test results.
-- Takes the source text and a list of (line, col, hasExpected, actualText)
-- and returns the rewritten source.
rewriteSource :: Text -> [(Int, Int, Bool, Text)] -> Text
rewriteSource src corrections =
  let splices = concatMap mkSplice corrections
  in stringSplice src splices
  where
    mkSplice (line, col, hasExpected, actualText) =
      let mSplice = if hasExpected
            then findIs src line col actualText
            else findPending src line col actualText
      in case mSplice of
        Nothing -> []
        Just s  -> [s]
