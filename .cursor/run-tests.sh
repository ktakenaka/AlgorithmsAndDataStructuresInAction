#!/usr/bin/env bash
#
# Convenience runner that executes the JavaScript, Python and Java test
# suites using the toolchains prepared by .cursor/install.sh.

set -uo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO_ROOT"

status=0

echo "############################################"
echo "# JavaScript tests (Node 16, mjs-mocha)"
echo "############################################"
export NVM_DIR="${NVM_DIR:-$HOME/.nvm}"
# shellcheck disable=SC1091
[ -s "$NVM_DIR/nvm.sh" ] && . "$NVM_DIR/nvm.sh"
nvm use 16 >/dev/null
(
  cd JavaScript
  for f in $(find test -name '*.js' | sort); do
    echo "---- $f ----"
    npm test --silent "$f" || exit 1
  done
) || status=1

echo
echo "############################################"
echo "# Python tests (unittest)"
echo "############################################"
(
  cd Python
  # shellcheck disable=SC1091
  . venv/bin/activate
  python -m unittest discover -s mlarocca/tests -p "*_tests.py" -v
) || status=1

echo
echo "############################################"
echo "# Java tests (JUnit 4)"
echo "############################################"
(
  cd Java
  test_classes="$(find tests -name '*Test.java' | sed 's#tests/##; s#/#.#g; s#.java##')"
  # Two graph toString() tests assert a comma decimal separator, so they only
  # pass under a locale like it_IT. Pass ADSA_JAVA_LOCALE=it to reproduce the
  # author's environment; the default uses the system locale.
  locale_opts=""
  if [ "${ADSA_JAVA_LOCALE:-}" = "it" ]; then
    locale_opts="-Duser.language=it -Duser.country=IT"
  fi
  # shellcheck disable=SC2086
  java $locale_opts -cp "out:lib/*" org.junit.runner.JUnitCore $test_classes
) || status=1

echo
if [ "$status" -eq 0 ]; then
  echo "All suites completed successfully."
else
  echo "One or more suites reported failures (see output above)."
fi
exit "$status"
