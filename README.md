# xMoney Payments — Flutter SDK

Flutter SDK for [xMoney](https://xmoney.com) checkout. Three surfaces, one `PaymentConfig`, one `PaymentResult`. Card data never crosses the Dart platform channel.

| Surface             | API                                              | Use when                                                   |
| ------------------- | ------------------------------------------------ | ---------------------------------------------------------- |
| **Payment Sheet**   | `PaymentSheet`, `PaymentSheetController`         | Drop-in bottom sheet. SDK owns the UI and the Pay button. |
| **Payment Element** | `PaymentElement`, `PaymentElementController`     | Card, saved cards, and wallet **in your layout**.         |
| **Apple Pay**       | `ApplePay`, `ApplePayButton` (iOS)               | Standalone wallet button or `present()`.                  |
| **Google Pay**      | `GooglePay`, `GooglePayButton` (Android)         | Standalone wallet button or `present()`.                  |

## Requirements

- Flutter 3.44+
- Dart 3.10+
- iOS 15.0+
- Android `minSdk` 23

Native SDKs: Android `com.xmoney:*` **1.2.0**, iOS Swift package `xmoney-ios` **1.2.0**.

## Installation

Latest release: **`1.2.0`**

```yaml
dependencies:
  xmoney: ^1.2.0
```

```bash
flutter pub get
```

iOS resolves `xmoney-ios` **1.2.0** as a Swift package. CocoaPods Trunk stopped accepting new versions on 2026-12-02, so there is no `XMoneyPaymentSheet` **1.2.0** pod. If Swift Package Manager is off, add this to the Podfile before `flutter_install_all_ios_pods`:

```ruby
pod 'XMoneyPaymentSheet', :git => 'https://github.com/xMoney-Payments/xmoney-ios.git', :tag => '1.2.0'
```

Put only a **publishable** `publicKey` (`pk_test_…` / `pk_live_…`) in the app. Create orders on **your server**. Never ship a secret API key.

## Android setup

Payment Sheet, Payment Element, and Google Pay present from a `FragmentActivity`.

1. `MainActivity` extends `FlutterFragmentActivity`. A plain `FlutterActivity` fails with `NO_PRESENTER`.
2. Set the app `minSdk` to at least 23.
3. Set `android:windowSoftInputMode="adjustResize"` on that activity so card fields clear the keyboard.
4. In `android/settings.gradle.kts`, declare the Android library plugin and the Compose compiler at the same version as the app’s Kotlin plugin:

```kotlin
id("com.android.library") version "9.1.0" apply false
id("org.jetbrains.kotlin.plugin.compose") version "2.4.0" apply false
```

Match those versions to the app. The plugin compiles its Compose views with that compiler. If `android/gradle.properties` sets `android.builtInKotlin=false`, remove that line. AGP 9 compiles this plugin with built-in Kotlin, and that flag reapplies the Kotlin Gradle plugin.

5. Release builds that turn on R8 merge this plugin’s `consumer-rules.pro` (`-keep class com.xmoney.**`). Add extra `-dontwarn` rules only when the build asks for them.
6. Native plugin changes need a full rebuild. Hot reload does not pick them up.

## Checkout flow

1. Your backend creates an order and returns `payload` + `checksum`.
2. The app builds a `PaymentIntent` from those two values.
3. You present Sheet, mount Element, or show a wallet button.
4. The SDK fetches the session token, collects payment, and runs 3DS if needed.
5. You handle `PaymentResult`. Session tokens are never passed by the merchant.

```dart
final intent = PaymentIntent(
  orderPayload: payloadFromYourServer,
  orderChecksum: checksumFromYourServer,
);
```

## Payment result

Every surface delivers the same sealed type:

```dart
switch (result) {
  case PaymentResultComplete(:final transaction):    // paid
  case PaymentResultProcessing(:final transaction):  // crypto on-chain; do not retry
  case PaymentResultFailed(:final error):            // error.code / error.message
  case PaymentResultCanceled():                      // user dismissed; no error payload
}
```

`failed` messages are SDK-authored. Do not display raw server bodies.

Interim events (`PaymentSheetReadyEvent`, `PaymentSheetProcessingEvent`, `PaymentSheetUpdateFailedEvent`) are optional and do not replace the result. `ready` fires once per mounted surface, after the form or wallet button has drawn, and not when the first load fails — end merchant loading on a failed `onResult` as well as `ready`. `PaymentSheetProcessingEvent` is an in-flight charge only — `updateOrder` does not emit it. It is not `PaymentResultProcessing`, the terminal result when a crypto transfer is already on-chain. `PaymentSheetUpdateFailedEvent` means a later order bind failed; Pay stays locked on the previous order until `updateOrder` succeeds.

## Order lifecycle

Order checksums are **one-shot**. After a consumed result the bound order cannot be charged again.

| Outcome                                           | Consumes order? | What you do                                  |
| ------------------------------------------------- | --------------- | -------------------------------------------- |
| `PaymentResultComplete`                           | Yes             | New `PaymentIntent` for another payment      |
| `PaymentResultProcessing`                         | Yes             | Do not retry. Poll the transaction, or wait for the webhook |
| `PaymentResultFailed` with `CUSTOMER_DETAILS_INVALID` or `METHOD_UNAVAILABLE` | No | Correct the details, or do not offer that method. Use the **same** intent |
| Other `PaymentResultFailed`                       | Yes             | New `PaymentIntent`                          |
| `PaymentResultCanceled` **after** pay / 3DS started | Yes           | New `PaymentIntent`                          |
| Sheet closed **before** pay (header, drag, scrim) | No              | Present the **same** intent again            |
| Wallet dismissed **before** authorization         | No              | Present / tap again with the **same** intent |

Closing the crypto page can still return `PaymentResultCanceled` after the transfer has started. That result can settle later. Confirm the order from your backend. The webhook is the source of truth.

Embedded and wallet buttons stay mounted after a consumed result; Pay / wallet disable (`isOrderConsumed`). Unmount them, or pass a **new** `intent`.

Payment Sheet dismisses on terminal results (including post-submit cancel). Present again with a new intent.

Use `onEvent` `PaymentSheetProcessingEvent` (or `isOrderConsumed` on Element / wallet buttons) to tell pre-pay cancel apart from post-submit cancel.

## Payment Sheet

SDK owns the full checkout UI, including the Pay button (`card.submitButton.visible` is ignored).

**Controller**

```dart
import 'package:xmoney/xmoney.dart';

final sheet = PaymentSheetController();

await sheet.init(PaymentConfig(
  publicKey: 'pk_test_…',
  paymentMethods: PaymentMethodsConfig(
    applePay: ApplePayConfig(enabled: true),
    googlePay: GooglePayConfig(enabled: true),
  ),
  card: CardConfig(savedCards: SavedCardsConfig(enabled: true)),
));

final result = await sheet.present(
  intent,
  onEvent: (event) {
    if (event is PaymentSheetReadyEvent) {
      // hide merchant loading
    }
  },
);

if (result is PaymentResultComplete) {
  // result.transaction
}
```

`sheet.loading` is true while `init` is in flight.

**Imperative**

```dart
await PaymentSheet.init(PaymentConfig(publicKey: 'pk_test_…'));
final result = await PaymentSheet.present(intent);
PaymentSheet.dismiss(); // optional; idle close still cancels
```

While idle, the sheet can be dragged closed. Drag, back, and scrim lock while a charge is in flight. `dismiss()` waits for an in-flight charge; idle close still cancels. A second `present()` while a charge is in flight returns `PaymentResultCanceled` without opening another sheet.

Copy-paste sample: [`payment_sheet_sample.dart`](example/lib/samples/payment_sheet_sample.dart)

## Payment Element

Same form as the sheet, without the bottom-sheet chrome. Mount it in your layout. Embedded does not add outer content padding or a page fill — the host background shows through; supply your own page spacing. Keep merchant loading until `onEvent` `PaymentElementReadyEvent`, or until `onResult` `PaymentResultFailed` when the first load fails.

```dart
import 'package:xmoney/xmoney.dart';

PaymentElement(
  configuration: PaymentConfig(
    publicKey: 'pk_test_…',
    paymentMethods: PaymentMethodsConfig(
      applePay: ApplePayConfig(enabled: true),
      googlePay: GooglePayConfig(enabled: true),
    ),
  ),
  intent: intent,
  onEvent: (event) {
    switch (event) {
      case PaymentElementReadyEvent():
        // hide merchant loading
      case PaymentElementAvailabilityEvent(
          :final isOrderConsumed,
          :final isInteractionEnabled,
        ):
        // gate Pay / wallet
      case PaymentElementProcessingEvent():
        break;
      case PaymentElementUpdateFailedEvent():
        // Pay stays locked until updateOrder succeeds
        break;
    }
  },
  onResult: (result) {
    if (result is PaymentResultComplete) {
      // result.transaction
    }
  },
)
```

After `PaymentResultComplete` / `PaymentResultProcessing` / a consuming `PaymentResultFailed` / post-submit `PaymentResultCanceled`, hide the element (or pass a new `intent`). `CUSTOMER_DETAILS_INVALID` and `METHOD_UNAVAILABLE` do not consume — keep it mounted. Pre-pay cancel does not consume either.

### Update the order

`PaymentElementController.updateOrder` (or changing the `intent` passed to `PaymentElement`) rebinds a new signed `PaymentIntent` on the mounted Element. Pay, `confirm()`, and wallet buttons are disabled until bind finishes (`isInteractionEnabled` is false). A newer `updateOrder` cancels the in-flight one. The Pay button keeps its current title; it does not show “Processing...”.

```dart
await controller.updateOrder(nextIntent);
```

Keep the surface mounted; do not swap the form for a loader. Gate a merchant-owned Pay button with `isInteractionEnabled`.

`updateOrder` does not lock Pay while your server creates `nextIntent`. When the shopper changes the cart, pass the server call to `updateOrderWith` instead. Pay locks immediately and stays locked, including during a debounce, until the returned order is bound. If the callback throws, the previous order stays payable and that error is rethrown. If it throws before the first ready event, the surface binds the order the widget was mounted with and then sends ready.

Set the widget's `intent` to the intent `updateOrderWith` returns. A configuration change rebinds `widget.intent` on both platforms, so an order left only on the controller is replaced by the previous one. Changing the button appearance or whether it is enabled does not.

```dart
final next = await controller.updateOrderWith(() async {
  await Future<void>.delayed(const Duration(milliseconds: 300));
  if (!controller.isUpdateCurrent) throw StateError('superseded');
  return createOrderOnYourServer(cartTotal);
});
setState(() => intent = next);
```

- A newer update replaces this one and it throws `XMoneyPaymentError` `SUPERSEDED_UPDATE_ORDER`. Ignore it; the newer call owns the result. Check `isUpdateCurrent` after waiting so the replaced callback does not call your server, and keep the endpoint idempotent.
- During a charge it throws `PAYMENT_IN_PROGRESS`. Show it; the amount did not change. Changing the widget's `intent` during a charge does not throw. That order is bound when the charge ends.
- If a later bind fails, `PaymentElementUpdateFailedEvent` is emitted and Pay stays locked on the previous order until an update succeeds.

Copy-paste sample: [`update_order_sample.dart`](example/lib/advanced/update_order_sample.dart)

### Live appearance

Call `updateAppearance` / `updateLocale` / `updateWalletAppearance` on `PaymentElementController` instead of recreating `PaymentConfig` for style-only changes. Color scheme is `appearance.colorScheme`. Changing `publicKey`, `card`, `paymentMethods`, or `customerDetails` pushes a full native update.

Payment Sheet snapshots config at `present()` — pass appearance on `PaymentConfig` and present again to replace an idle sheet.

### Merchant-owned Pay button

Embedded only. Hide the SDK button and call `confirm()` after `PaymentElementReadyEvent`:

```dart
final controller = PaymentElementController();

PaymentElement(
  controller: controller,
  configuration: PaymentConfig(
    publicKey: 'pk_test_…',
    card: CardConfig(
      submitButton: SubmitButtonConfig(visible: false),
    ),
  ),
  intent: intent,
  onEvent: (event) {
    if (event is PaymentElementReadyEvent) {
      // enable your Pay button
    }
  },
  onResult: (result) { /* PaymentResult */ },
);

FilledButton(
  onPressed: () => controller.confirm(),
  child: const Text('Pay'),
);
```

`confirm()` submits the currently selected method (new card or saved card). Wallet buttons still use the native wallet UI. `isInteractionEnabled` is false during `updateOrder` and while a charge is in flight. `PaymentElementProcessingEvent` is the in-flight charge only.

Copy-paste sample: [`payment_element_sample.dart`](example/lib/samples/payment_element_sample.dart) · Merchant CTA: [`merchant_confirm_sample.dart`](example/lib/advanced/merchant_confirm_sample.dart)

## Apple Pay

**iOS only.** `ApplePayButton` renders nothing on Android. `ApplePay.present` on Android returns `PaymentResultFailed` with code `APPLE_PAY`.

```dart
import 'package:xmoney/xmoney.dart';

await ApplePay.init(PaymentConfig(publicKey: 'pk_test_…'));

final state = await ApplePay.getState();
if (state.isAvailable && state.isReady) {
  final result = await ApplePay.present(intent);
}

ApplePay.dismiss(); // closes PassKit before authorize; no-op during token submit / 3DS

ApplePayButton(
  configuration: PaymentConfig(publicKey: 'pk_test_…'),
  intent: intent,
  appearance: WalletAppearance(
    color: WalletButtonColor.black,
    type: WalletButtonType.buy,
  ),
  onResult: (result) { /* PaymentResult */ },
)
```

`ApplePay.updateOrder` rebinds a signed `PaymentIntent` on the session opened by `present`. Before that session exists it throws `XMoneyPaymentError` (`NOT_INITIALIZED`). After `getState` or wallet-button `onEvent` `WalletPayAvailabilityEvent`, gate your own chrome with `isAvailable`, `isReady`, `isOrderConsumed`, and `isInteractionEnabled`.

`ApplePayButton` binds the mount order before it is usable. `WalletPayReadyEvent` fires once that bind succeeds and the button has drawn. A failed mount bind sends `onResult` `PaymentResultFailed` and no ready event, so end a merchant loader on both.

`updateOrder` does not lock the button while your server creates the next order. On a cart change, pass that call to `WalletPayButtonController.updateOrderWith`. The button locks immediately, including during a debounce, so a fast tap cannot charge the previous order. Check `isUpdateCurrent` after waiting and stop when it is false. The errors match the element: `SUPERSEDED_UPDATE_ORDER` means a newer update replaced this one (ignore it), and `PAYMENT_IN_PROGRESS` means a charge is in flight (show it). A later bind failure emits `WalletPayUpdateFailedEvent` and the button stays locked until an update succeeds. Those update events follow the same contract on both platforms.

Pre-auth dismiss delivers `PaymentResultCanceled` and does **not** consume. Present or tap again with the same intent.

### Setup

1. Enable Apple Pay: `paymentMethods.applePay.enabled: true`.
2. Create a Merchant ID in [Apple Developer](https://developer.apple.com/account/resources/identifiers/list/merchant).
3. In Xcode: app target → **Signing & Capabilities** → **Apple Pay** → add that Merchant ID.
4. The Merchant ID must match xMoney wallet params.
5. Test on a **physical device** with a card in Wallet.

`getState` uses `canMakePayments()` and reports whether the device can use Apple Pay. A missing Apple Pay capability fails when the sheet opens, not in `getState`.

Copy-paste sample: [`wallet_pay_sample.dart`](example/lib/samples/wallet_pay_sample.dart)

## Google Pay

**Android only.** `GooglePayButton` renders nothing on iOS. `GooglePay.present` on iOS returns `PaymentResultFailed` with code `GOOGLE_PAY`.

```dart
import 'package:xmoney/xmoney.dart';

await GooglePay.init(PaymentConfig(publicKey: 'pk_test_…'));

final state = await GooglePay.getState(intent);
if (state.isAvailable && state.isReady) {
  final present = GooglePay.present(intent);
  await GooglePay.updateOrder(nextIntent); // while overlay is open
  final result = await present;
}

GooglePayButton(
  configuration: PaymentConfig(publicKey: 'pk_test_…'),
  intent: intent,
  appearance: WalletAppearance(
    color: WalletButtonColor.black,
    type: WalletButtonType.buy,
  ),
  onResult: (result) { /* PaymentResult */ },
)
```

`GooglePay.updateOrder` rebinds the open host — call **after** `present`, while the overlay is still open. Throws if no host is open. A second `present()` while one is in flight returns `PaymentResultCanceled` — `dismiss()` then `present()` to replace.

`GooglePayButton` uses the same `WalletPayButtonController.updateOrderWith` and `isUpdateCurrent` as the Apple Pay button. The button locks while your server creates the order, and a failed mount bind sends `PaymentResultFailed` with no ready event.

Pre-auth dismiss delivers `PaymentResultCanceled` and does **not** consume. Present or tap again with the same intent.

The device needs Google Play services. Test versus production comes from the order (`PRODUCTION` or test), not from a Flutter flag. The Play Wallet manifest entry is merged from the Google Pay SDK.

Copy-paste sample: [`wallet_pay_sample.dart`](example/lib/samples/wallet_pay_sample.dart)

## Configuration

```dart
PaymentConfig(
  publicKey: 'pk_test_…',
  paymentMethods: PaymentMethodsConfig(
    applePay: ApplePayConfig(
      enabled: true,
      appearance: WalletAppearance(
        color: WalletButtonColor.black, // white, whiteOutline
        radius: 12,
        type: WalletButtonType.pay, // book, buy, checkout, donate, topUp
      ),
    ),
    googlePay: GooglePayConfig(
      enabled: true,
      appearance: WalletAppearance(
        color: WalletButtonColor.black,
        radius: 12,
        type: WalletButtonType.pay,
      ),
    ),
  ),
  card: CardConfig(
    savedCards: SavedCardsConfig(enabled: true, optInVisible: true),
    validationMode: ValidationMode.onTouched,
    inputs: CardInputsConfig(grouping: CardGrouping.condensed),
    submitButton: SubmitButtonConfig(
      visible: true, // Embedded only
      type: SubmitButtonType.pay, // book, buy, checkout, donate, …
    ),
  ),
  customerDetails: CustomerDetailsConfig(
    card: true, // also saved cards and crypto
    applePay: true,
    googlePay: true,
  ),
  options: OptionsConfig(
    locale: 'en-US', // UI language + pay-button amount punctuation
    appearance: Appearance(
      colorScheme: ColorSchemePreference.automatic,
      brandColor: ThemeColor.pair(light: '#7C4DFF', dark: '#9F55FF'),
      shape: AppearanceShape(corners: Corners.radius(12), pillButtons: false),
    ),
  ),
)
```

**Card validation** (`card.validationMode`, default `ValidationMode.onTouched`):

| Mode       | When errors show                                                     |
| ---------- | -------------------------------------------------------------------- |
| `onTouched` | None while first typing; on blur; then live. After Pay, always live. |
| `onChange` | Live from the first keystroke                                        |
| `onBlur`   | On blur; frozen until the next blur (live after Pay)                 |
| `onSubmit` | On Pay (then live)                                                   |

Pay uses current field validity. Cardholder name is always collected.

**Appearance** — an empty `Appearance` is the built-in light and dark themes. Set `brandColor`, `accentColor`, `backgroundColor`, and `neutralTint`. A color is one hex string, or `ThemeColor.pair` for light and dark. `overrides` paint exact roles and are not adjusted. `shape.corners` is `Corners.sharp` (0), `Corners.standard` (16), `Corners.rounded` (24), or `Corners.radius` from 0 to 24. `shape.pillButtons` defaults to a pill. `borders.width` is the idle field stroke, clamped to 0...4. `colorScheme` is `automatic`, `light`, or `dark`. On a mounted Element, call `updateAppearance` / `updateWalletAppearance`. See [`exampleAppearance()`](example/lib/sample_helpers.dart) for a copy-paste palette.

**Customer details** — `customerDetails` collects shopper details before card, saved-card, and crypto pay when `card` is on. `applePay` and `googlePay` ask the wallet for the same sections. The field list comes from the account, unless `fields` replaces it. `defaultValues` prefills the card form. A missing required field fails with `CUSTOMER_DETAILS_INVALID` and does not consume the order.

**Crypto** — `paymentMethods.crypto` is off unless `enabled` is true. Continue opens the hosted page. Crypto is offered only for a purchase in auth-and-capture mode. Handle `PaymentResultProcessing` when the transfer is on-chain, and read `transaction.cryptoTransactionStatus`.

**Locale** — `options.locale` sets UI copy and pay-button amount punctuation. Supported languages: `en`, `el`, `ro`, `bg`, `hu`, `pl`. Region tags (`en-US`, `pl-PL`) work; unknown languages fall back to English.

## Card holder verification

Optional pre-pay name check. Requires the site to have name-check validation enabled.

```dart
card: CardConfig(
  cardHolderVerification: CardHolderVerification(
    name: CardHolderName(firstName: 'John', lastName: 'Doe'),
    onCardHolderVerification: (result) {
      return result.status == CardHolderMatchStatus.matched;
    },
  ),
),
```

Return `true` to continue pay, `false` to block. The callback must return immediately and must not do network or other async work. If it does not answer within 2 seconds, the SDK declines the check. Sample: [`card_holder_verification_sample.dart`](example/lib/advanced/card_holder_verification_sample.dart)

## Public API

Use only these merchant-facing exports from `package:xmoney/xmoney.dart`:

| Surface         | Types |
| --------------- | ----- |
| Config / models | `PaymentConfig` and nested options, `PaymentIntent`, `PaymentResult`, `PaymentError`, `Transaction`, `CardHolderVerificationResult` |
| Payment Sheet   | `PaymentSheet`, `PaymentSheetController`, `PaymentSheetEvent` (`PaymentSheetReadyEvent`, `PaymentSheetProcessingEvent`, `PaymentSheetUpdateFailedEvent`) |
| Payment Element | `PaymentElement`, `PaymentElementController` (`confirm`, `updateOrder`, `updateOrderWith`, `isUpdateCurrent`, `updateAppearance`, `updateLocale`, `updateWalletAppearance`), `PaymentElementEvent` (including `PaymentElementUpdateFailedEvent`) |
| Apple Pay       | `ApplePay` (`init`, `present`, `updateOrder`, `dismiss`, `getState`), `ApplePayButton`, `WalletPayButtonController` (`updateOrder`, `updateOrderWith`, `isUpdateCurrent`), `WalletPayEvent` (including `WalletPayUpdateFailedEvent`) |
| Google Pay      | `GooglePay` (`init`, `present`, `updateOrder`, `dismiss`, `getState`), `GooglePayButton`, `WalletPayButtonController` (`updateOrder`, `updateOrderWith`, `isUpdateCurrent`), `WalletPayEvent` (including `WalletPayUpdateFailedEvent`) |
| Errors          | `XMoneyPaymentError` (`NOT_LINKED` when the plugin is missing) |

## PCI scope

Card fields live entirely inside the native SDKs. This wrapper never receives raw PAN / CVV. Merchants should follow xMoney integration guidance and the SAQ attestation provided with native SDK certification.

## Example app

In-repo demo: copy-paste Integrations (Sheet / Element / Apple Pay or Google Pay), Lumen / Hearth / Pulse stores, merchant CTA / `updateOrder` / name-check, and an internal playground. See [`example/README.md`](example/README.md) for the launcher map, secrets, and consumption notes.

```bash
cp example/secrets.json.example example/secrets.json
# PUBLIC_KEY, API_KEY, API_BASE, CURRENCY, DESCRIPTION

cd example && flutter run
```

The example talks to a demo backend with `API_KEY` in the app. **Do not ship that pattern.** Production apps hold only `publicKey`; your server returns `payload` + `checksum`.

## Testing

```bash
flutter analyze packages/xmoney packages/xmoney_platform_interface
flutter test --directory packages/xmoney
```

## Support

- Releases: [CHANGELOG.md](CHANGELOG.md)
- Security: [SECURITY.md](SECURITY.md) — report vulnerabilities to **it-team@xmoney.com**, not a public issue
- License: [MIT](LICENSE)
