#!/bin/sh
set -eu

if [ -e /usr/bin/openssl ]; then
    mkdir -p "$HOME/.local/bin"
    ln -sfn /usr/bin/openssl "$HOME/.local/bin/openssl"
fi
