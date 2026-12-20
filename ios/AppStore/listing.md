# Basic 850 App Store listing pack

Use this pack when creating the App Store Connect record. The App Store name is `Basic 850 Daily` because `Basic 850` is already taken. The home-screen name can stay `Basic 850`.

## App information

| Field | Value |
| --- | --- |
| Name | Basic 850 Daily |
| Subtitle (zh-Hans) | 850 核心词，每天几分钟 |
| Subtitle (en-US) | 850 core words, a few minutes a day |
| Bundle ID | `com.basic850.english` |
| SKU | `basic850-ios` |
| Primary language | Chinese (Simplified) |
| Category | Education |
| Version | 1.0 (1) |
| Price | Free, with auto-renewable subscriptions |
| Devices | iPhone and iPad |
| Copyright | 2026 Basic 850 |

## Subscriptions

Create one subscription group, for example `Basic 850 Premium`.

| Product ID | Duration | Suggested price | Intro offer |
| --- | --- | --- | --- |
| `com.basic850.english.premium.monthly` | 1 month | USD 4.99 | 7-day free trial |
| `com.basic850.english.premium.yearly` | 1 year | USD 39.99 | 7-day free trial |

If App Store Connect uses different product IDs, update `SubscriptionStore.monthlyID` and `yearlyID`.

Localized subscription names:

- Monthly: 月度会员 / Monthly Premium
- Yearly: 年度会员 / Yearly Premium

## Description (zh-Hans)

Basic 850 用 Ogden Basic English 的核心词汇，帮你每天花几分钟建立能开口的基础英语。

你可以：
- 按 15 关路径学习 150 个入门核心词
- 用听音、选择、拼写完成每关 10 题练习
- 在词库中查看音标、中文释义和例句，并收藏难词
- 和 Lily 用简单英语对话，或做语法评阅
- 免费学习前 3 关，并复习这些词

开通会员后：
- 解锁全部 15 关
- 每日间隔复习覆盖全部 150 词
- 错词加练和闪卡专攻容易忘的词

课程内容内置在应用中，没有网络也可以学。Gemini 为可选功能，需要你自己的 API Key。

订阅会自动续期。可随时在系统设置中管理或取消。新用户可先免费试用 7 天。

## Description (en-US)

Basic 850 teaches Ogden Basic English core vocabulary in a few minutes a day.

You can:
- Follow a 15-level path through 150 starter words
- Practice each level with listening, meaning, and spelling questions
- Browse IPA, Chinese glosses, and example sentences, and bookmark hard words
- Chat with Lily in simple English or review grammar
- Learn and review levels 1–3 for free

Premium unlocks:
- All 15 levels
- Daily spaced review for all 150 words
- Mistake practice and flashcards for words you miss

Lessons are bundled, so you can study offline. Gemini chat is optional and uses your own API key.

Subscriptions renew automatically. Manage or cancel anytime in Settings. New subscribers can start with a 7-day free trial.

## Keywords

zh-Hans: `英语,单词,基础英语,850,口语,复习,闪卡,Ogden`

en-US: `english,vocabulary,basic english,850,flashcards,speaking,ogden`

Keep each keyword field within 100 characters.

## Promotional text

zh-Hans: 先免费学 3 关。开通后，每日复习和闪卡会覆盖全部 150 个核心词。

en-US: Start with 3 free levels. Premium adds daily review and flashcards for all 150 core words.

## URLs

After GitHub Pages is enabled for this repository:

- Privacy Policy: https://xingjia10086.github.io/850-english/privacy.html
- Support: https://xingjia10086.github.io/850-english/support.html
- Terms of Use: https://www.apple.com/legal/internet-services/itunes/dev/stdeula/

The same pages live in `docs/` in this repository.

## App Privacy

- Tracking: No
- Data collected by the developer: none for accounts, analytics, or ads
- Optional Gemini: user-provided key stays in Keychain; practice text is sent to Google only when the user uses online chat or grammar review
- Purchases: handled by Apple
- Privacy manifest: `ios/Basic850/PrivacyInfo.xcprivacy` (UserDefaults, reason CA92.1)

Suggested nutrition label: Data Not Collected, with a note that optional third-party Gemini requests occur only if the user supplies a key.

## Age rating

Education app. No unrestricted web browser, no user-generated public feed, no gambling. Suggested rating: 4+.

## Export compliance

`ITSAppUsesNonExemptEncryption` is `NO`. The app uses only standard HTTPS for optional Gemini requests.

## Screenshots

Required:

- iPhone with Dynamic Island (medium): 1206 × 2622, files in `ios/AppStore/screenshots/iphone/`
- 13-inch iPad: 2048 × 2732, files in `ios/AppStore/screenshots/ipad/`

Capture the live app. Do not add device frames or marketing overlays that hide the UI.

## Review notes

```
Basic 850 is an Ogden Basic English vocabulary app.

Free: levels 1-3, word library, offline practice, and review of those words.
Premium: all 15 levels plus daily review, mistake practice, and flashcards for all 150 starter words.

Subscriptions:
- com.basic850.english.premium.monthly
- com.basic850.english.premium.yearly
Both include a 7-day free trial. Restore Purchases is on the paywall and on Profile.

No account is required. Gemini is optional; the reviewer can leave the API key empty and still complete lessons.

Please use a Sandbox Apple ID to test purchase, trial, and restore.
```

## Remaining Apple-account steps

These steps need the account holder’s Apple Developer and App Store Connect access. This repository cannot create certificates or submit the binary by itself.

1. Confirm Paid Apps Agreement, tax, and banking.
2. Bundle ID `com.basic850.english` is registered with In-App Purchase.
3. Create the app record with the unique App Store name `Basic 850 Daily`, then add the subscription group, products, prices, and 7-day trials.
4. Privacy and support pages are live at `https://xingjia10086.github.io/850-english/`.
5. In Xcode, select the Team, archive a Release build, and upload with Organizer.
6. Attach screenshots, metadata, privacy answers, and the uploaded build, then submit for review.
7. Test the uploaded build with a Sandbox Apple ID on a device.
