#!/bin/bash
set -e

echo "Installing GHCup..."
export BOOTSTRAP_HASKELL_NONINTERACTIVE=1
export BOOTSTRAP_HASKELL_GHC_VERSION=9.6.7
export BOOTSTRAP_HASKELL_CABAL_VERSION=latest
export BOOTSTRAP_HASKELL_INSTALL_HLS=1
curl --proto '=https' --tlsv1.2 -sSf https://get-ghcup.haskell.org | sh

# Source ghcup env
source ~/.ghcup/env

echo "Verifying installation..."
ghc --version
cabal --version
haskell-language-server-wrapper --version

echo "Setting up shell environment..."
echo '[ -f ~/.ghcup/env ] && source ~/.ghcup/env' >> ~/.bashrc
echo '[ -f ~/.ghcup/env ] && source ~/.ghcup/env' >> ~/.zshrc

echo "Haskell setup complete!"
