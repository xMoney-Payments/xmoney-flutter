import 'package:xmoney/xmoney.dart';

import 'backend/demo_checkout_backend.dart';
import 'theme/example_colors.dart';

const sampleAmountMinor = 1999;

/// A newer `updateOrder` replaced this one. The newer call owns the result.
bool isSupersededUpdate(Object error) {
  return error is XMoneyPaymentError && error.code == 'SUPERSEDED_UPDATE_ORDER';
}

/// The wallet or element view is not mounted yet, so the update had nothing to lock.
bool isNotInitialized(Object error) {
  return error is XMoneyPaymentError && error.code == 'NOT_INITIALIZED';
}

ColorSchemePreference exampleColorScheme(bool dark) {
  return dark ? ColorSchemePreference.dark : ColorSchemePreference.light;
}

Appearance applyExampleColorScheme(Appearance appearance, bool dark) {
  return appearance.copyWith(colorScheme: exampleColorScheme(dark));
}

WalletAppearance exampleWalletAppearance(bool dark) {
  return WalletAppearance(
    color: dark ? WalletButtonColor.white : WalletButtonColor.black,
  );
}

Appearance exampleAppearance({
  String? primary,
  String? primaryDark,
  String? buttonBackground,
  String? buttonText,
}) {
  final p = primary ?? '#7C4DFF';
  final pDark = primaryDark ?? p;
  final payBg = buttonBackground ?? p;
  final payDark = buttonBackground ?? pDark;
  final payText = buttonText ?? '#FFFFFF';
  return Appearance(
    brandColor: ThemeColor.pair(light: payBg, dark: payDark),
    accentColor: ThemeColor.pair(light: p, dark: pDark),
    backgroundColor: const ThemeColor.pair(light: '#F4F3FB', dark: '#09090B'),
    overrides: AppearanceOverrides(
      onBrandColor: ThemeColor.pair(light: payText, dark: payText),
      textColor: const ThemeColor.pair(light: '#16141A', dark: '#FAFAFA'),
      componentColor: const ThemeColor.pair(light: '#FFFFFF', dark: '#18181B'),
      borderColor: const ThemeColor.pair(
        light: AppearanceHex.lightHairline,
        dark: AppearanceHex.darkHairline,
      ),
    ),
    shape: const AppearanceShape(
      corners: Corners.radius(24),
      pillButtons: true,
    ),
  );
}

PaymentConfig defaultPaymentConfig(
  DemoSecrets secrets, {
  required bool dark,
  Appearance? appearance,
  bool applePayEnabled = true,
  bool googlePayEnabled = true,
  bool savedCardsEnabled = true,
}) {
  final wallet = exampleWalletAppearance(dark);
  return PaymentConfig(
    publicKey: secrets.publicKey,
    paymentMethods: PaymentMethodsConfig(
      applePay: ApplePayConfig(enabled: applePayEnabled, appearance: wallet),
      googlePay: GooglePayConfig(enabled: googlePayEnabled, appearance: wallet),
    ),
    card: CardConfig(savedCards: SavedCardsConfig(enabled: savedCardsEnabled)),
    options: OptionsConfig(
      appearance: applyExampleColorScheme(
        appearance ?? exampleAppearance(),
        dark,
      ),
    ),
  );
}

String formatMoney(int amountMinor, {String currency = 'EUR'}) {
  final amount = amountMinor / 100;
  final cur = currency.toUpperCase();
  final symbol = switch (cur) {
    'EUR' => '€',
    'USD' => '\$',
    'GBP' => '£',
    _ => '$cur ',
  };
  final fraction = amountMinor % 100 == 0 ? 0 : 2;
  return '$symbol${amount.toStringAsFixed(fraction)}';
}

bool isNativeBoundSheetEvent(PaymentSheetEvent event) {
  return event is PaymentSheetReadyEvent;
}

bool isNativeBoundElementEvent(PaymentElementEvent event) {
  return event is PaymentElementReadyEvent;
}

bool isNativeBoundWalletEvent(WalletPayEvent event) {
  return event is WalletPayReadyEvent;
}

String? bindFailureMessage(PaymentResult result) {
  if (result is! PaymentResultFailed) return null;
  return result.error.message.isNotEmpty
      ? result.error.message
      : result.error.code;
}

bool orderConsumed(PaymentResult result, bool didProcess) {
  return switch (result) {
    PaymentResultComplete() || PaymentResultProcessing() => true,
    PaymentResultFailed(:final error) =>
      error.code != 'CUSTOMER_DETAILS_INVALID' &&
          error.code != 'METHOD_UNAVAILABLE',
    PaymentResultCanceled() => didProcess,
  };
}

String resultMessage(PaymentResult result) {
  return switch (result) {
    PaymentResultComplete(:final transaction) =>
      (transaction.id?.isNotEmpty ?? false)
          ? 'Paid · ${transaction.id}'
          : 'Payment complete',
    PaymentResultProcessing(:final transaction) =>
      (transaction.id?.isNotEmpty ?? false)
          ? 'Processing · ${transaction.id}'
          : 'Payment processing',
    PaymentResultFailed(:final error) =>
      error.message.isNotEmpty ? error.message : error.code,
    PaymentResultCanceled() => 'Canceled',
  };
}
