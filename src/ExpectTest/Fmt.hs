module ExpectTest.Fmt
  ( prettyShow
  ) where

import Data.Text (Text)
import qualified Data.Text as T

-- | Pretty-print a value for insertion into Haskell source.
-- For v1, this is just @show@. The result must be a valid Haskell expression.
prettyShow :: Show a => a -> Text
prettyShow = T.pack . show
