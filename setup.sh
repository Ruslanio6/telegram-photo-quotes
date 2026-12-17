#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
base=f18d0180a72571df0ca29bf03fe062fe37dd2882
if [ -e Telegram-iOS ]; then
    echo "Telegram-iOS already exists. To protect local changes, use a fresh directory." >&2
    exit 1
fi
git clone --filter=blob:none --no-checkout https://github.com/mishanaer/telegram-playground.git Telegram-iOS
git -C Telegram-iOS checkout --detach "$base"
# Only initialize the dependencies used by the simulator build.
git -C Telegram-iOS submodule update --init --depth 1 -- build-system/bazel-rules submodules/LottieCpp/lottiecpp third-party
git -C Telegram-iOS apply --check ../changes.patch
git -C Telegram-iOS apply ../changes.patch
cp Feature/PhotoQuoteSelection.swift Telegram-iOS/submodules/TelegramUI/Sources/
cp Demo/PhotoQuoteLantern.png Telegram-iOS/Telegram/
echo "Photo Quotes is ready. Run python3 run.py to build the simulator app."
