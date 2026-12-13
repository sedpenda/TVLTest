#!/usr/bin/env bash
set -e
cd "$(dirname "$0")"
if [ ! -f ./tvltest ]; then
    make
fi
./tvltest "$@"
