# Changelog

All notable changes to the xMoney Flutter SDK are documented here.

The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and versioning follows [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [1.2.0] - 2026-12-10

Pins native SDKs to Swift package `xmoney-ios` **1.2.0** and Maven `com.xmoney:*` **1.2.0**.

CocoaPods Trunk stopped accepting new versions on 2026-12-02, so the iOS SDK is no longer published there. Flutter resolves it as a Swift package. Apps that still use CocoaPods must depend on git tag `1.2.0`.

### Breaking changes

- `AppearanceConfig`, `AppearanceColors`, `PrimaryButtonConfig`, `PrimaryButtonColors`, `UserInterfaceStyle`, `OptionsConfig.style`, and `PaymentElementController.updateStyle` are removed.
- Appearance is `Appearance`: `colorScheme`, `brandColor`, `accentColor`, `backgroundColor`, `neutralTint`, `overrides`, `typography.fontFamily`, `borders.width`, and `shape` (`corners`, `pillButtons`).
- `PaymentResult` has `PaymentResultProcessing`. Add it to any exhaustive switch.
- `customerDetails` and `paymentMethods.crypto` are new configuration. Changing them prepares the native view again.

### Migration

| 1.1 | 1.2 |
| --- | --- |
| `options.style` / `updateStyle` | `appearance.colorScheme` (`automatic`, `light`, or `dark`) and `updateAppearance` |
| `colors` / `colorsLight` / `colorsDark` | `brandColor`, `accentColor`, `backgroundColor`, `neutralTint`, `overrides`. A color is one hex string, or `ThemeColor.pair` for light and dark. |
| `borderRadius` | `shape.corners` (`Corners.sharp`, `Corners.standard`, `Corners.rounded`, or `Corners.radius` from 0 to 24) |
| `borderWidth` | `borders.width` |
| `primaryButton` | `brandColor`, `shape.pillButtons`, `overrides.onBrandColor` |
| `font.scale` | Removed. The system font scale applies. |
| `font.family` | `typography.fontFamily` |

Handle `PaymentResultProcessing`: the crypto transfer is on-chain and waiting for confirmation. The order is consumed. Do not offer a retry. Poll the transaction from your backend, or wait for the webhook. `transaction.cryptoTransactionStatus` is set for crypto payments.

Handle `CUSTOMER_DETAILS_INVALID`: the order is not consumed. `METHOD_UNAVAILABLE` is a method that does not apply to this site or order. The order is not consumed. Other failures still consume the order.

Closing the crypto page can still return canceled after the transfer has started. Confirm that order from your backend.

### Added

- `PaymentConfig.customerDetails` (`card`, `applePay`, `googlePay`, `fields`, `defaultValues`).
- `PaymentConfig.paymentMethods.crypto`.
- `PaymentResultProcessing` and `Transaction.cryptoTransactionStatus`.

## [1.0.0] - 2026-10-22

First stable release.

### Changed

- Pins native SDKs to CocoaPods `XMoneyPaymentSheet` **1.1.0** and Maven `com.xmoney:*` **1.1.0**.
- `Ready` fires once per mounted surface, after the form or wallet button has drawn. It is not emitted when the first load fails. The Apple Pay button waits for its mount order to bind as well.
- Set the widget's `intent` to the order `updateOrderWith` returns. A configuration change rebinds `widget.intent` on both platforms, so an order left only on the controller is replaced by the previous one. Changing wallet appearance or whether the button is enabled does not.
- Changing the widget's `intent` during a charge does not throw. That order is bound when the charge ends.

### Added

- `PaymentElementController.updateOrderWith` locks Pay before your callback creates the next order, matching native `updateOrder(createOrder:)`.
- `PaymentElementController.isUpdateCurrent`, so a debounced callback can stop before calling your server once a newer update has replaced it.
- `WalletPayButtonController.updateOrderWith` and `isUpdateCurrent` lock a standalone Apple Pay or Google Pay button while your server creates the next order.
- `PaymentElementUpdateFailedEvent`, `PaymentSheetUpdateFailedEvent`, and `WalletPayUpdateFailedEvent` when binding a new order fails after one was already bound. Pay stays locked until a later `updateOrder` succeeds.
- `XMoneyPaymentError` code `PAYMENT_IN_PROGRESS` when `updateOrder` asks for a different order during a charge.

### Breaking changes

- Exhaustive switches on `PaymentSheetEvent`, `PaymentElementEvent`, and `WalletPayEvent` must handle the new update-failed event.
- On iOS, a failed Apple Pay button `updateOrder` matches Google Pay: before any update has bound it sends a failed `onResult`; after one has, it sends `onUpdateFailed` and no `onResult`. `PAYMENT_IN_PROGRESS` sends neither. The button no longer emits `processing` during `updateOrder`.
- `updateOrderWith` throws `PAYMENT_IN_PROGRESS` during a charge, rather than `SUPERSEDED_UPDATE_ORDER`.

### Fixed

- The example keeps the Payment Element mounted when checkout becomes ready, so the native loader does not start a second time.
- If `updateOrderWith` throws before the first ready event, the surface binds the order the widget was mounted with and then sends ready.
- A widget-relayed intent rejected as `PAYMENT_IN_PROGRESS` is bound when the charge ends.
- `isUpdateCurrent` is per-controller, so a nested `updateOrderWith` on another controller does not steal the sequence.
- Passing an order the controller already sent no longer binds it again.
- A superseded `updateOrderWith` no longer reports an unhandled error while your callback is still running.
- The Apple Pay button binds its mount order, so a failed cart update locks the button instead of charging the previous order.
- A new intent on a wallet button with no controller now reaches the native button.
- Android: appearance-only Google Pay updates apply without recreating the native button.
- iOS: a rejected `updateOrderWith` before Ready rebinds the mount order. Appearance-only Apple Pay updates no longer tear down the button.

### Migration

- End merchant loading on a failed `onResult` as well as `Ready`. A failed first load no longer emits `Ready`.

## [0.0.2] - 2026-10-13

### Fixed

- Android: `GooglePayButton` no longer stays loading forever, and no longer reports Google Pay as unavailable before the order has loaded.

## [0.0.1] - 2026-09-28

First public release.

Pins native SDKs to CocoaPods `XMoneyPaymentSheet` **1.0.1** and Maven `com.xmoney:*` **1.0.0**.

### Added

- Payment Sheet, Payment Element, Apple Pay, and Google Pay
