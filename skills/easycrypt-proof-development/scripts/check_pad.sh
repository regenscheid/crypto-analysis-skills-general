#!/bin/sh
# Preserve the single-pair replay entry point.
set -eu
if [ "$#" -ne 1 ]; then
    echo 'Usage: sh check_pad.sh DIRECTORY_CONTAINING_PADHOP_AND_CHECKPAD' >&2
    exit 2
fi
exec sh "$(dirname "$0")/check_games.sh" --pad "$1"
