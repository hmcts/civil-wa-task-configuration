#!/usr/bin/env bash

# civil-ccd-definition branch for the test code. An empty value, from a civilDefinitionBranch: label with nothing
# after it, means master.
branchName=${1:-master}
# The civil-service ref the CCD definitions come from. Branch, tag, full commit SHA, or pr-N for the head of
# pull request N.
civilServiceRef=${2:-master}

# Fails if the clone or the checkout fails, so a deleted or misspelt branch can't quietly run the default
# branch's tests. The clone is removed first, so a Jenkins retry starts fresh.
fail_clone() {
  echo "ERROR: $1" >&2
  cd "${startDir}"
  rm -rf ./civil-ccd-definition
  exit 1
}
startDir=$(pwd)

#Checkout specific branch of civil ccd definition
git clone https://github.com/hmcts/civil-ccd-definition.git || fail_clone "could not clone civil-ccd-definition."
cd civil-ccd-definition

echo "Switch to ${branchName} branch on civil-ccd-definition"
git checkout "${branchName}" || fail_clone "could not check out ${branchName} in civil-ccd-definition."
cd ..

#Clear previous files before we pull latest
rm -rf e2e playwright-e2e wa plugins package.json yarn.lock codecept.conf.js playwright.config.ts playwright-categories.json tsconfig.json

# The Civil CCD definitions live in civil-service (since 2026-12-10). civil-service's
# bin/shared/pull-ccd-definitions.sh copies ccd-definition/civil and ccd-definition/generalapplication from
# civil-service at civilServiceRef; "-" tells it never to fall back to civil-ccd-definition, which has none.
# The copy in ./bin/shared, which bin/pull-latest-civil-shared.sh pulls from the civilShared: ref, is used when
# it is there, so a change to it can be tried out with that label. Otherwise (the AAT stage, which doesn't pull
# bin/shared, or a civilShared: ref from before the script existed) it is fetched from civil-service master.
# If anything fails this script fails rather than carry on without definitions.
# The test code below still comes from civil-ccd-definition at branchName.
pullScript=$(mktemp)
pullScriptReady=false
if [ -f ./bin/shared/pull-ccd-definitions.sh ]; then
  echo "Using ./bin/shared/pull-ccd-definitions.sh, pulled from civil-service by bin/pull-latest-civil-shared.sh."
  cp ./bin/shared/pull-ccd-definitions.sh "${pullScript}" && pullScriptReady=true
else
  echo "No ./bin/shared/pull-ccd-definitions.sh; fetching it from civil-service master."
  curl -fsSL --retry 3 "https://raw.githubusercontent.com/hmcts/civil-service/master/bin/shared/pull-ccd-definitions.sh" \
    -o "${pullScript}" && pullScriptReady=true
fi
if [ "${pullScriptReady}" != true ] || ! bash "${pullScript}" "${civilServiceRef}" - ./ccd-definition; then
  echo "ERROR: could not copy the CCD definitions." >&2
  rm -f "${pullScript}"
  rm -rf ./civil-ccd-definition
  exit 1
fi
rm -f "${pullScript}"
# Nothing is copied from a civil-service ref that predates the definitions (an old civilServicePr: PR).
if [ ! -d ./ccd-definition/civil ] || [ ! -d ./ccd-definition/generalapplication ]; then
  echo "ERROR: civil-service ${civilServiceRef} gave no CCD definitions. Merge civil-service master into that branch." >&2
  rm -rf ./civil-ccd-definition
  exit 1
fi

cp -r ./civil-ccd-definition/e2e .
cp -r ./civil-ccd-definition/wa .
cp -r ./civil-ccd-definition/playwright-e2e .
cp -r ./civil-ccd-definition/playwright-categories.json .
cp -r ./civil-ccd-definition/tsconfig.json .
cp -r ./civil-ccd-definition/plugins .
cp -r ./civil-ccd-definition/package.json .
cp -r ./civil-ccd-definition/bin/run-commands-series.sh ./bin/run-commands-series.sh
cp -r ./civil-ccd-definition/yarn.lock .
cp -r ./civil-ccd-definition/.yarnrc.yml .
cp -r ./civil-ccd-definition/.yarn .
cp -r ./civil-ccd-definition/codecept.conf.js .
cp -r ./civil-ccd-definition/playwright.config.ts .
cp -r ./civil-ccd-definition/saucelabs.conf.js .
echo *
rm -rf ./civil-ccd-definition
