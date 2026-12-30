#!/usr/bin/env bash

set -euo pipefail

cd "$(dirname "$0")/../.."
results=${1:?Expected an output directory for reports and diagnostics}
: "${APP_ID:?Expected the Locker app ID}"
: "${QA_OWNER_DEVICE:?Expected the signed-in owner Android device serial}"
: "${QA_RECIPIENT_DEVICE:?Expected the signed-in recipient Android device serial}"
: "${QA_RESHARE_COLLECTION:?Expected the name of the shared fixture collection}"
: "${QA_RESHARE_ITEM:?Expected the name of its one fixture item}"
: "${SHARE_EMAIL:?Expected the fixture recipient email}"

if [[ "$QA_OWNER_DEVICE" == "$QA_RECIPIENT_DEVICE" ]]; then
    echo "Use separate signed-in owner and recipient devices." >&2
    exit 1
fi

run_step() {
    local device=$1
    local step=$2
    MAESTRO_DEVICE="$device" scripts/run-maestro.sh \
        "$results/$step.xml" "$results/$step" \
        -e "RESHARE_STEP=$step" \
        -e "QA_RESHARE_COLLECTION=$QA_RESHARE_COLLECTION" \
        -e "QA_RESHARE_ITEM=$QA_RESHARE_ITEM" \
        -e "SHARE_EMAIL=$SHARE_EMAIL" \
        maestro/locker/online/sharing/reshared-collection-retains-items.yaml
}

run_step "$QA_RECIPIENT_DEVICE" initial
run_step "$QA_OWNER_DEVICE" remove
run_step "$QA_RECIPIENT_DEVICE" revoked
run_step "$QA_OWNER_DEVICE" reshare
run_step "$QA_RECIPIENT_DEVICE" restored
