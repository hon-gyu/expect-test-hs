module ExpectTest
  ( -- * Test API
    test
  , deftest
  , judge
    -- * Expect type
  , Expect(..)
    -- * Re-exports
  , ExpectTest
  ) where

import ExpectTest.Types (Expect(..), ExpectTest)
import ExpectTest.Test (test, deftest, judge)
