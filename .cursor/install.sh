#!/usr/bin/env bash
#
# Cloud Agent bootstrap for "Algorithms and Data Structures in Action".
# Sets up the JavaScript, Python and Java toolchains so their test suites
# can be run. Safe to run repeatedly (idempotent).

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO_ROOT"

echo "==> Installing system packages (python venv, maven)"
if command -v sudo >/dev/null 2>&1; then
  SUDO="sudo"
else
  SUDO=""
fi
export DEBIAN_FRONTEND=noninteractive
$SUDO apt-get update -qq
$SUDO apt-get install -y --no-install-recommends python3-venv maven >/dev/null

# ---------------------------------------------------------------------------
# JavaScript
#
# The test files use extension-less ESM imports that rely on Node's legacy
# `--es-module-specifier-resolution=node` flag (see JavaScript/package.json).
# That flag was removed in modern Node, so we pin Node 16 via nvm.
# ---------------------------------------------------------------------------
echo "==> Setting up JavaScript (Node 16 via nvm)"
export NVM_DIR="${NVM_DIR:-$HOME/.nvm}"
# shellcheck disable=SC1091
[ -s "$NVM_DIR/nvm.sh" ] && . "$NVM_DIR/nvm.sh"
nvm install 16
nvm alias default 16
nvm use 16
( cd JavaScript && npm install )

# ---------------------------------------------------------------------------
# Python
# ---------------------------------------------------------------------------
echo "==> Setting up Python (virtualenv + scientific stack)"
(
  cd Python
  python3 -m venv venv
  # shellcheck disable=SC1091
  . venv/bin/activate
  pip install --upgrade pip -q
  pip install -q numpy scipy matplotlib jupyter
)

# ---------------------------------------------------------------------------
# Java
#
# There is no Maven/Gradle project file checked in; dependencies (and the
# compiled output) live under the git-ignored Java/lib and Java/out folders.
# We resolve the third-party jars with a throwaway pom, then compile.
# ---------------------------------------------------------------------------
echo "==> Setting up Java (resolving dependencies into Java/lib)"
mkdir -p Java/lib Java/out
mvn -q -f .cursor/java-deps.pom.xml \
    dependency:copy-dependencies \
    -DoutputDirectory="$REPO_ROOT/Java/lib"

echo "==> Compiling Java sources and tests"
(
  cd Java
  find src tests -name "*.java" > /tmp/adsa-java-sources.txt
  javac -d out -cp "lib/*" @/tmp/adsa-java-sources.txt
)

echo "==> Environment setup complete."
