#!/usr/bin/env bash

set -euo pipefail

artifacts_dir=${1:?Expected the Locker artifacts directory}
fixture_dir=${AUTH_FIXTURE_DIR:-museum/fixtures}
credentials="$fixture_dir/public-test-credentials.json"
project=${AUTH_FIXTURE_COMPOSE_PROJECT:?Expected a dedicated Locker fixture project}
compose=(docker compose --project-name "$project" --file museum/compose.yaml)
device=(adb)
if [[ -n ${MAESTRO_DEVICE:-} ]]; then
    device+=(-s "$MAESTRO_DEVICE")
fi

user_email=$(jq -er '.accounts.basic.email' "$credentials")
user_password=$(jq -er '.accounts.basic.password' "$credentials")
share_email=$(jq -er '.accounts.recovery.email' "$credentials")

status=0
for flow in maestro/locker/online/*.yaml; do
    test -f "$flow"
    name=${flow##*/}
    name=${name%.yaml}
    echo "Restoring the Locker test account for $name"

    # Stop the previous session before resetting the account and object storage.
    "${device[@]}" shell am force-stop "${APP_ID:?}"
    museum/restore-fixture.sh
    "${compose[@]}" up --wait --wait-timeout 60 silo socat

    if ! scripts/run-maestro.sh "$artifacts_dir/results/$name.xml" "$artifacts_dir/debug/$name"         -e ONLINE_ENDPOINT=http://127.0.0.1:8080         -e USER_EMAIL="$user_email"         -e USER_PASSWORD="$user_password"         -e SHARE_EMAIL="$share_email"         "$flow"; then
        status=1
    fi
done

exit "$status"
