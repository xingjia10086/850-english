# Basic 850 for iOS

Native SwiftUI app for learning Ogden Basic English. The Android project in the repository root is unchanged.

The iOS app keeps the same learning idea: a 15-level pathway, mixed quiz types, a 150-word starter dictionary, speech, streaks, and an optional tutor. It is a separate iOS product with StoreKit subscriptions, not a screen-for-screen port.

## What works offline

- Bundled `words.json` with the 150 starter words, IPA, Chinese glosses, and example sentences
- Level path with 10-question lessons covering every word in the level
- Daily spaced review, mistake practice, and flashcards after words enter the queue
- Word library details, bookmarks, slow speech, XP, coins, and streaks
- On-device speech with `AVSpeechSynthesizer`
- Offline Lily chat and grammar review when Gemini is not configured

Gemini is optional. The app never ships an API key. A user can paste their own key in **我的**; it is stored in the Keychain.

## Open and run

1. Open `ios/Basic850.xcodeproj` in Xcode 16 or later.
2. Select the **Basic850** scheme. Confirm **Product → Scheme → Edit Scheme → Run → Options → StoreKit Configuration** is `Products.storekit`. Run from Xcode so that configuration is attached. Launching the built `.app` with `simctl` alone will not load the local products.
3. Choose an iPhone simulator and run.

Command-line build:

```bash
xcodebuild -project ios/Basic850.xcodeproj -scheme Basic850 \
  -destination 'platform=iOS Simulator,name=iPhone 17' \
  -configuration Debug \
  CODE_SIGNING_ALLOWED=NO \
  build
```

Placeholder bundle ID: `com.basic850.english`. Change it to an ID registered on your Apple Developer team before signing for a device or App Store.

## Subscription model

- Free: levels 1–3, review and flashcards for those words, word library, offline practice
- Premium: all 15 levels, full-path daily review and mistake practice, plus Gemini chat and grammar check when a key is saved
- StoreKit 2 paywall with introductory free trial, purchase, and restore
- Local product IDs:
  - `com.basic850.english.premium.monthly`
  - `com.basic850.english.premium.yearly`

These IDs are placeholders. Create matching auto-renewable subscriptions in App Store Connect before listing.

## App Store Connect checklist

Listing copy, privacy pages, and screenshot specs are in `ios/AppStore/listing.md`. Privacy and support pages are in `docs/`.

Do this in your existing Apple Developer account. This repository does not create certificates or submit the app.

1. Enroll in the Apple Developer Program if the account is not already active, and accept the Paid Apps Agreement, tax, and banking.
2. Register an App ID / bundle ID. Replace `com.basic850.english` in the Xcode target if you use a different ID.
3. Create the app record in App Store Connect: name, primary language, SKU, and bundle ID.
4. Create a subscription group, for example `Basic 850 Premium`.
5. Create two auto-renewable subscriptions whose product IDs match the app, or update `SubscriptionStore.monthlyID` and `yearlyID` to the IDs you create.
6. Add a 7-day free introductory offer on each subscription, matching `Products.storekit`.
7. Add localized display names, descriptions, and prices from `ios/AppStore/listing.md`.
8. Enable GitHub Pages for `docs/` and use:
   - Privacy: `https://xingjia10086.github.io/850-english/privacy.html`
   - Support: `https://xingjia10086.github.io/850-english/support.html`
9. Fill in App Privacy, age rating, screenshots, description, and keywords.
10. In Xcode, set your Team, create an archive, and upload with Organizer.
11. Test purchases with a Sandbox Apple ID on a device, and with the StoreKit configuration file on Simulator.

## Signing

Simulator builds can run unsigned. Device and App Store builds need your Team selected in Signing & Capabilities. This project leaves `DEVELOPMENT_TEAM` empty on purpose.
