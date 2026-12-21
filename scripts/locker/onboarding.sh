#!/usr/bin/env bash

set -euo pipefail

artifacts_dir=${1:?Expected the Locker artifacts directory}
report="$artifacts_dir/results/onboarding.xml"
debug="$artifacts_dir/debug/onboarding"
flow=maestro/locker/onboarding/onboarding.yaml

if scripts/run-maestro.sh "$report" "$debug" "$flow"; then
    exit 0
fi

# A stuck emulator launcher can cover Locker before onboarding starts.
if ! grep -Fq "Pixel Launcher isn't responding" "$debug"/*/screen-hierarchy/*.json 2>/dev/null; then
    exit 1
fi

echo "Restarting Pixel Launcher and retrying Locker onboarding once"
device=(adb)
if [[ -n ${MAESTRO_DEVICE:-} ]]; then
    device+=(-s "$MAESTRO_DEVICE")
fi
"${device[@]}" shell am force-stop com.google.android.apps.nexuslauncher
timeout 45 "${device[@]}" shell am start -W -a android.intent.action.MAIN -c android.intent.category.HOME
scripts/run-maestro.sh "$report" "$artifacts_dir/debug/onboarding-retry" "$flow"
