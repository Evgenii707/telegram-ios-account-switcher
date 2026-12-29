# Double-tap to switch accounts

Switch between two Telegram accounts without losing your place in the tab bar. If you start in **News**, you land in the other account’s **News** feed.

[Watch the 13-second demo](https://raw.githubusercontent.com/Evgenii707/telegram-ios-account-switcher/main/Demo.mp4)

A single tap on the **Settings** avatar opens Settings immediately. If the second tap starts within 250 ms of lifting your finger, releasing it switches accounts. The tab highlight moves back to the tab you started on as the new account slides in. With **Reduce Motion** enabled, the screens switch without sliding.

## Run in Simulator

Use an Apple silicon Mac with Xcode 27, the Metal toolchain, an iOS Simulator runtime, Git and Python 3. Open one iPhone simulator, then run these commands in Terminal.

```sh
git clone https://github.com/Evgenii707/telegram-ios-account-switcher.git
cd telegram-ios-account-switcher
python3 preview.py
```

The repository includes the full [Telegram-iOS source tree](https://github.com/TelegramMessenger/Telegram-iOS/tree/4334a025cfdfcbf10ed5d98d5f07914797e7c19f) with the changes already integrated. The script fetches Git submodules, builds with Bazel and launches the app in Simulator. The first build needs internet access, time and disk space. If several simulators are running, use `xcrun simctl list devices booted` to find the desired iPhone, then run `python3 preview.py --udid <simulator-uuid>`.

**Telega Preview** is an unofficial, offline build with its own bundle ID. Both accounts, chats and feeds are local. No sign-in, API keys or signing profiles are required. Sending messages to Telegram and syncing are disabled.

## Try it

1. From **Chats**, open **News**. Scroll down a little, then back up.
2. Double-tap the avatar in the bottom-right corner.
3. Scroll through **Nimble Fox**’s feed. Double-tap again to switch back.

## Source

- [TabBarComponent](submodules/TelegramUI/Components/TabBarComponent/Sources/TabBarComponent.swift) handles the first tap immediately and recognizes the second tap.
- [SharedAccountContext](submodules/TelegramUI/Sources/SharedAccountContext.swift) switches the active account. [TelegramRootController](submodules/TelegramUI/Sources/TelegramRootController.swift) restores the original tab or falls back to Chats if it is unavailable.
- [AccountSwitchTransition](submodules/TelegramUI/Sources/AccountSwitchTransition.swift) coordinates the outgoing and incoming screens.
- [OfflinePreview](submodules/TelegramCore/Sources/Account/OfflinePreview.swift) supplies local data only in the dedicated simulator app. The gesture and account switch use the regular Telegram UI and account manager.

Run `python3 preview.py --prepare-only` to fetch the Git submodules without building or installing the app.
