#!/bin/bash
set -euo pipefail

if ! command -v pi >/dev/null 2>&1; then
    echo "pi is not installed. Skipping Pi package installation."
    exit 0
fi

cd "${HOME}"
pi update --extensions --no-approve
