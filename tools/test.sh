#!/bin/bash
# All tests at the same time. `tools/test.sh ui` adds the interface and accessibility tests.
# Do not start it twice at once: both would install over each other's app.
cd "$(dirname "$0")/.." || exit 1
root=$PWD; mkdir -p app/build; cd app || exit 1
log() { echo "$root/app/build/test-$1.log"; }
only=() ; [ "$1" = ui ] || only=(-only-testing:LatihanBahuTests)
wonly=(-only-testing:"LatihanBahu Watch AppTests")      # the Watch scheme would run the iPhone tests a second time
[ "$1" = ui ] && wonly+=(-only-testing:"LatihanBahu Watch AppUITests")
flags=(-project LatihanBahu.xcodeproj -collect-test-diagnostics never -parallel-testing-enabled NO -enableCodeCoverage YES)

(cd "$root" && .venv/bin/python -m unittest discover ml) > "$(log python)" 2>&1 & p=$!
xcodebuild test "${flags[@]}" -scheme "LatihanBahu Watch App" -derivedDataPath build/watch "${wonly[@]}" \
  -destination "platform=watchOS Simulator,name=${WATCH:-Apple Watch Series 12 (46mm)}" > "$(log watch)" 2>&1 & w=$!
xcodebuild test "${flags[@]}" -scheme LatihanBahu -derivedDataPath build/ios "${only[@]}" \
  -destination "platform=iOS Simulator,name=${PHONE:-iPhone 18 Pro}" > "$(log iphone)" 2>&1 & i=$!

"$root/tools/check.sh"; bad=$?
for job in "python $p" "watch $w" "iphone $i"; do
  read -r name pid <<< "$job"
  if wait "$pid"; then echo "$name: lolos  $(grep -ahE '^Ran |Test run with|Executed [0-9]+ tests' "$(log "$name")" | tail -2 | tr -s '\t ' ' ' | paste -sd'|' -)"
  else bad=1; echo "$name: GAGAL, lihat $(log "$name")"; grep -aE '^(FAIL|ERROR)|error:|✘ Test' "$(log "$name")" | sort -u | head -15; fi
done
exit $bad
