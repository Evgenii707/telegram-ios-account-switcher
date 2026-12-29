# Double-tap to switch accounts

Switch between two Telegram accounts without losing your place in the tab bar. If you start in **News**, you land in the other account’s **News** feed.

[Watch the 13-second demo](https://raw.githubusercontent.com/Evgenii707/Telegram-iOS/main/Demo.mp4)

A single tap on the **Settings** avatar opens Settings immediately. If the second tap starts within 250 ms of lifting your finger, releasing it switches accounts. The tab highlight moves back to the tab you started on as the new account slides in. With **Reduce Motion** enabled, the screens switch without sliding.

## Run in Simulator

Use an Apple silicon Mac with Xcode 27, the Metal toolchain, an iOS Simulator runtime, Git and Python 3. Open one iPhone simulator, then run these commands in Terminal.

```sh
git clone https://github.com/Evgenii707/Telegram-iOS.git
cd Telegram-iOS
python3 preview.py
```

The first run downloads [Telegram-iOS at `4334a02`](https://github.com/TelegramMessenger/Telegram-iOS/tree/4334a025cfdfcbf10ed5d98d5f07914797e7c19f) and its dependencies, applies the changes and builds the app with Bazel. Allow time and disk space for a full Telegram build. If several simulators are running, use `python3 preview.py --udid <simulator-uuid>`.

**Telega Preview** is an unofficial, offline build with its own bundle ID. Both accounts, chats and feeds are local. No sign-in, API keys or signing profiles are required. Sending messages to Telegram and syncing are disabled.

## Try it

1. From **Chats**, open **News**. Scroll down a little, then back up.
2. Double-tap the avatar in the bottom-right corner.
3. Scroll through **Nimble Fox**’s feed. Double-tap again to switch back.

## Source

- [Integration.patch](Source/Integration.patch) contains the gesture, tab selection, account switching and simulator integration.
- [AccountSwitchTransition.swift](Source/AccountSwitchTransition.swift) coordinates the outgoing and incoming screens.
- [Preview](Preview) contains the two sample accounts, offline data and simulator configuration.

Run `python3 preview.py --prepare-only` to inspect the complete source tree without building or installing the app. The script prints the checkout path.
