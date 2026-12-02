#!/usr/bin/env bash
# Fetch the exact speech engine and on-device ASR model used by KothaNote.
#
# The AAR and model are large binary files, so they are not committed to git.
# This script is used by CI and can be run locally before the first build:
#
#   bash scripts/fetch-speech.sh
#
# Every download is SHA-256 verified. Existing files with the right hash are
# left untouched, so repeated runs are cheap.

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

AAR_URL="https://github.com/k2-fsa/sherpa-onnx/releases/download/v2.0.2/sherpa-onnx-2.0.2.aar"
AAR_SHA256="6420cfb86c2ef8462dadd77b2202b7430487bdfb2bc715e9ce2864871209a80e"

# Omnilingual ASR 300M CTC int8 (Meta) — one model for 1600+ languages,
# including Bengali in Bengali script. About 348 MB.
MODEL_REPO="https://huggingface.co/csukuangfj/sherpa-onnx-omnilingual-asr-1600-languages-300M-ctc-int8-2025-11-12/resolve/main"
MODEL_URL="$MODEL_REPO/model.int8.onnx"
MODEL_SHA256="e7c4e54ee4c4c47829cc6667d5d00ed8ea7bef1dcfeef0fce766f77752a2726c"
TOKENS_URL="$MODEL_REPO/tokens.txt"
TOKENS_SHA256="a7a044c52cb29cbe8b0dc1953e92cefd4ca16b0ed968177b6beab21f9a7d0b31"

AAR="$ROOT/app/libs/sherpa-onnx-2.0.2.aar"
MODEL_DIR="$ROOT/app/src/main/assets/asr"

hash_file() {
    if command -v sha256sum >/dev/null 2>&1; then
        sha256sum "$1" | awk '{print $1}'
    elif command -v shasum >/dev/null 2>&1; then
        shasum -a 256 "$1" | awk '{print $1}'
    else
        echo "Neither sha256sum nor shasum is available." >&2
        exit 1
    fi
}

verify() {
    local file="$1" expected="$2" label="$3"
    if [ ! -f "$file" ]; then
        echo "$label is missing: $file" >&2
        return 1
    fi
    local actual
    actual="$(hash_file "$file")"
    if [ "$actual" != "$expected" ]; then
        echo "$label has the wrong SHA-256." >&2
        echo "  file:     $file" >&2
        echo "  expected: $expected" >&2
        echo "  actual:   $actual" >&2
        return 1
    fi
    return 0
}

download() {
    local url="$1" destination="$2"
    echo "Downloading $url"
    curl -fL --retry 5 --retry-delay 3 --connect-timeout 20 \
        --output "$destination" "$url"
}

model_ready() {
    verify "$MODEL_DIR/model.int8.onnx" "$MODEL_SHA256" "Omnilingual model" &&
        verify "$MODEL_DIR/tokens.txt" "$TOKENS_SHA256" "Omnilingual tokens"
}

aar_ready() {
    verify "$AAR" "$AAR_SHA256" "sherpa-onnx AAR"
}

if ! command -v curl >/dev/null 2>&1; then
    echo "curl is required to download the speech engine." >&2
    exit 1
fi

if aar_ready && model_ready; then
    echo "Speech engine and Omnilingual ASR model are already present and verified."
    exit 0
fi

TMP="$(mktemp -d "${TMPDIR:-/tmp}/kotha-speech.XXXXXX")"
cleanup() {
    rm -rf "$TMP"
}
trap cleanup EXIT

mkdir -p "$ROOT/app/libs" "$MODEL_DIR"

if ! aar_ready; then
    download "$AAR_URL" "$TMP/sherpa-onnx-2.0.2.aar"
    verify "$TMP/sherpa-onnx-2.0.2.aar" "$AAR_SHA256" "sherpa-onnx AAR"
    mv "$TMP/sherpa-onnx-2.0.2.aar" "$AAR"
    verify "$AAR" "$AAR_SHA256" "sherpa-onnx AAR"
    echo "Installed $AAR"
fi

if ! verify "$MODEL_DIR/model.int8.onnx" "$MODEL_SHA256" "Omnilingual model"; then
    download "$MODEL_URL" "$TMP/model.int8.onnx"
    verify "$TMP/model.int8.onnx" "$MODEL_SHA256" "Omnilingual model"
    mv "$TMP/model.int8.onnx" "$MODEL_DIR/model.int8.onnx"
    echo "Installed the Omnilingual ASR model in $MODEL_DIR"
fi

if ! verify "$MODEL_DIR/tokens.txt" "$TOKENS_SHA256" "Omnilingual tokens"; then
    download "$TOKENS_URL" "$TMP/tokens.txt"
    verify "$TMP/tokens.txt" "$TOKENS_SHA256" "Omnilingual tokens"
    mv "$TMP/tokens.txt" "$MODEL_DIR/tokens.txt"
    echo "Installed the Omnilingual ASR tokens in $MODEL_DIR"
fi

model_ready
echo "Speech assets are ready."
