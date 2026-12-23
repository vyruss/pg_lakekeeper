#!/bin/sh
# Everything CI runs, in the same order, with the same scripts.
set -eu

root=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
cd "$root"

ci/lint.sh
ci/check-parity.sh

for pg in 18 17 16 15; do
    ci/test.sh "$pg"
done

LAKEKEEPER_SCHEMA=LakeKeeper ci/test.sh 18

ci/restore-test.sh 18
LAKEKEEPER_SCHEMA=lakekeeper ci/restore-test.sh 18

for pg in 18 17 16 15; do
    ci/native-test.sh "$pg"
done

ci/openfga-test.sh 18
ci/upstream-test.sh 18

echo 'all checks passed'
