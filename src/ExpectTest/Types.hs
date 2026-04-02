module ExpectTest.Types
  ( Expect(..)
  , TestResult(..)
  , ExpectationInfo(..)
  , TestInfo(..)
  , ExpectTestState(..)
  , ExpectTest
  , initialState
  ) where

import Control.Monad.State
import Data.Text (Text)

-- | The expectation type used in test assertions.
-- @Pending@ means no expected value yet (will be filled in by the rewriter).
-- @Is a@ means the expected value is @a@.
data Expect a = Pending | Is a

-- | Information about a single expectation (one @test@ call).
data ExpectationInfo = ExpectationInfo
  { expFile       :: !FilePath
  , expLine       :: !Int
  , expCol        :: !Int
  , expActual     :: !Text      -- ^ show of actual value
  , expHasExpected :: !Bool     -- ^ True if Is, False if Pending
  , expExpected   :: !Text      -- ^ show of expected value (empty if Pending)
  , expPassed     :: !Bool      -- ^ did actual match expected?
  } deriving (Show)

-- | Information about a deftest group.
data TestInfo = TestInfo
  { testName         :: !Text
  , testExpectations :: ![ExpectationInfo]
  , testError        :: !(Maybe Text)
  } deriving (Show)

-- | Result of running all tests in a file.
data TestResult = TestResult
  { resultFile    :: !FilePath
  , resultTests   :: ![TestInfo]
  } deriving (Show)

-- | State carried through the ExpectTest monad.
data ExpectTestState = ExpectTestState
  { jsExpectations :: ![ExpectationInfo]  -- ^ accumulated expectations (reversed)
  , jsCurrentTest  :: !(Maybe Text)       -- ^ name of current deftest group
  , jsSourceFile   :: !(Maybe FilePath)   -- ^ source file (from first callstack)
  } deriving (Show)

-- | The ExpectTest monad: IO with mutable state.
type ExpectTest = StateT ExpectTestState IO

-- | Initial empty state.
initialState :: ExpectTestState
initialState = ExpectTestState
  { jsExpectations = []
  , jsCurrentTest  = Nothing
  , jsSourceFile   = Nothing
  }
