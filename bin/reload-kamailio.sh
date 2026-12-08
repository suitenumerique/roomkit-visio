#!/usr/bin/env bash
# Reload kamailio's address whitelist and dispatcher tables from the DB.
set -euo pipefail
cd "$(dirname "$0")/.."

kamcmd() {
    docker compose exec kamailio sh -c 'kamcmd -s tcp:$MY_IP_ADDR:$CTL_BINRPC "$@"' kamcmd "$@"
}

kamcmd permissions.addressReload
kamcmd dispatcher.reload
echo "Reloaded address + dispatcher."
