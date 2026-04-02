module Main (main) where

import Options.Applicative

import ExpectTest.Runner (runExpectTest, Options(..))

main :: IO ()
main = do
  opts <- execParser optsParser
  runExpectTest opts

optsParser :: ParserInfo Options
optsParser = info (optionsP <**> helper)
  ( fullDesc
  <> progDesc "Run snapshot tests and rewrite source files"
  <> header "expect-test — inline snapshot testing for Haskell"
  )

optionsP :: Parser Options
optionsP = Options
  <$> switch
      ( long "accept"
     <> short 'a'
     <> help "Accept all corrections (rewrite source in-place)"
      )
  <*> switch
      ( long "verbose"
     <> short 'v'
     <> help "Show test names"
      )
  <*> many (argument str (metavar "FILES/DIRS..."))
