#!/bin/sh
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
cd "$ROOT"

cmake --preset godot
cmake --build --preset stage-godot -j2

cmake --preset godot-android
cmake --build --preset stage-android -j2

if [ -n "${EMSDK:-}" ]; then
    cmake --preset godot-web
    cmake --build --preset stage-web -j2
else
    printf '%s\n' 'Skipping WebAssembly staging because EMSDK is not set.'
fi

printf '%s\n' 'Godot extension builds and staging completed.'
