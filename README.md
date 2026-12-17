# Photo Quotes for Telegram iOS

**Quote part of a photo just like you’d quote a line of text.** Tap the quote to see the exact spot light up in the original message, right in the chat.

<a href="https://github.com/Ruslanio6/telegram-photo-quotes/releases/download/v1.0.0/PhotoQuotes-HQ.mp4">
  <img src="Demo/preview.webp" width="560" alt="Swipe to reply, select the fish lantern and reveal it in the original photo">
</a>

**18-second demo · 60 fps**<br>
[Download HQ · 3048 × 3048 · 169 MB](https://github.com/Ruslanio6/telegram-photo-quotes/releases/download/v1.0.0/PhotoQuotes-HQ.mp4) · [Smaller MP4 · 1920 × 1920 · 64 MB](https://github.com/Ruslanio6/telegram-photo-quotes/releases/download/v1.0.0/PhotoQuotes.mp4)

[Selection code](Feature/PhotoQuoteSelection.swift) · [Integration patch](changes.patch)

## Try it

1. Swipe left on the photo in Anya’s chat.
2. Tap the reply preview above the composer and choose **Select Photo Area**.
3. Drag from one corner of the fish lantern to the opposite corner. Lift your finger to confirm. The reply preview shows the crop.
4. Type a message and send it. Tap the quoted thumbnail to see the highlight narrow from the whole message to the fish.

The demo chat also includes a ready-made reply so you can try the reveal immediately.

## Run in Simulator

This native Swift prototype builds on [Telegram Playground at f18d018](https://github.com/mishanaer/telegram-playground/tree/f18d0180a72571df0ca29bf03fe062fe37dd2882), a fork of [Telegram iOS](https://github.com/TelegramMessenger/Telegram-iOS). It uses a local demo account. No Telegram sign-in is needed.

Use an Apple silicon Mac with Xcode 27 in /Applications, an available iPhone 17 Pro simulator, Git, Python 3 and rsync. The first build downloads the client dependencies and compiles the full app. Keep the build cache path free of spaces.

```sh
git clone https://github.com/Ruslanio6/telegram-photo-quotes.git
cd telegram-photo-quotes
bash setup.sh
python3 run.py
```

[Setup](setup.sh) checks out the pinned base, applies the patch and copies in the gesture code and demo photo. The [launcher](run.py) stages the simulator build under ~/Library/Caches/PhotoQuotes, applies Xcode compatibility settings there and opens the demo chat.

## How it works

- **Selection.** [PhotoQuoteSelection.swift](Feature/PhotoQuoteSelection.swift) clips the drag to the visible photo. It stores a rectangle in normalized coordinates relative to the full rendered image. Drags smaller than 8 points on either axis reset the selection.
- **Preview.** The client crops a local thumbnail and stores it in Postbox. Both the composer and the sent reply use it. The existing text quote action stays available.
- **Reveal.** Tapping a photo quote scrolls to the source message if needed and animates the bubble highlight into the selected region. The photo stays inline.

## Scope and recording

The [patch](changes.patch) targets a single photo in the seeded conversation. The quote region is stored locally. Syncing quotes across accounts and devices would require protocol and server support.

Run `python3 run.py --film` for the scripted simulator walkthrough. [Recording](Recording) drives the gestures and message timing for capture. The published edit adds camera moves, a floating menu callout, touch effects and the device frame in post-production. The interactive build works independently of these effects.

Concept and demo by **Ruslan Khashimov**. Thanks to [mishanaer](https://github.com/mishanaer/telegram-playground) for the playground and the Telegram iOS contributors for the client.
