enum ValidationMode {
  onSubmit('onSubmit'),
  onChange('onChange'),
  onBlur('onBlur'),
  onTouched('onTouched');

  const ValidationMode(this.value);
  final String value;
}

enum SubmitButtonType {
  book('book'),
  buy('buy'),
  checkout('checkout'),
  donate('donate'),
  order('order'),
  pay('pay'),
  subscribe('subscribe'),
  topUp('topUp'),
  deposit('deposit');

  const SubmitButtonType(this.value);
  final String value;
}

/// Host color scheme. [automatic] follows the system setting.
enum ColorSchemePreference {
  automatic('automatic'),
  light('light'),
  dark('dark');

  const ColorSchemePreference(this.value);
  final String value;
}

enum CardGrouping {
  condensed('condensed'),
  spaced('spaced');

  const CardGrouping(this.value);
  final String value;
}

enum CardHolderMatchStatus {
  matched('Matched'),
  notMatched('NotMatched'),
  notVerified('NotVerified'),
  partialMatched('PartialMatched'),
  notSupported('NotSupported');

  const CardHolderMatchStatus(this.value);
  final String value;

  static CardHolderMatchStatus? tryParse(String? raw) {
    if (raw == null) return null;
    for (final status in values) {
      if (status.value == raw) return status;
    }
    return null;
  }
}

class CardHolderVerificationResult {
  const CardHolderVerificationResult({
    required this.status,
    this.firstNameStatus,
    this.middleNameStatus,
    this.lastNameStatus,
  });

  final CardHolderMatchStatus status;
  final CardHolderMatchStatus? firstNameStatus;
  final CardHolderMatchStatus? middleNameStatus;
  final CardHolderMatchStatus? lastNameStatus;
}

/// Interim events from Payment Sheet and wallet present flows.
sealed class PaymentSheetEvent {
  const PaymentSheetEvent();
}

/// The native surface has drawn and can be shown.
///
/// Fires once per mounted surface, after the first draw, and not on a failure
/// screen. A failed first load does not emit this event.
final class PaymentSheetReadyEvent extends PaymentSheetEvent {
  const PaymentSheetReadyEvent();
}

/// Charge lifecycle for imperative present APIs.
final class PaymentSheetProcessingEvent extends PaymentSheetEvent {
  const PaymentSheetProcessingEvent(this.isProcessing);

  final bool isProcessing;
}

/// Binding a new order failed after an order was already bound.
///
/// Pay stays locked on the previous order until a later update succeeds.
final class PaymentSheetUpdateFailedEvent extends PaymentSheetEvent {
  /// A failed rebind. [code] and [message] are SDK-authored.
  const PaymentSheetUpdateFailedEvent({
    required this.code,
    required this.message,
  });

  /// Stable error code, such as `LOAD_ERROR`.
  final String code;

  /// SDK-authored message. Safe to display.
  final String message;
}

typedef EmbeddedEvent = PaymentSheetEvent;
typedef ApplePayEvent = PaymentSheetEvent;
typedef GooglePayEvent = PaymentSheetEvent;

/// Interim events from embedded wallet buttons.
sealed class WalletPayEvent {
  const WalletPayEvent();
}

final class WalletPayReadyEvent extends WalletPayEvent {
  const WalletPayReadyEvent();
}

final class WalletPayProcessingEvent extends WalletPayEvent {
  const WalletPayProcessingEvent(this.isProcessing);

  final bool isProcessing;
}

/// Binding a new order failed after an order was already bound.
///
/// Pay stays locked on the previous order until a later update succeeds.
final class WalletPayUpdateFailedEvent extends WalletPayEvent {
  /// A failed rebind. [code] and [message] are SDK-authored.
  const WalletPayUpdateFailedEvent({required this.code, required this.message});

  /// Stable error code, such as `LOAD_ERROR`.
  final String code;

  /// SDK-authored message. Safe to display.
  final String message;
}

final class WalletPayAvailabilityEvent extends WalletPayEvent {
  const WalletPayAvailabilityEvent({
    required this.isAvailable,
    required this.isReady,
    required this.isOrderConsumed,
    required this.isInteractionEnabled,
  });

  final bool isAvailable;
  final bool isReady;
  final bool isOrderConsumed;
  final bool isInteractionEnabled;
}

enum WalletButtonColor {
  white('white'),
  black('black'),

  /// Apple Pay only. Android's parser returns null for this value.
  whiteOutline('white-outline');

  const WalletButtonColor(this.value);
  final String value;
}

enum WalletButtonType {
  plain('plain'),
  pay('pay'),
  buy('buy'),
  book('book'),
  checkout('checkout'),
  donate('donate'),
  order('order'),
  subscribe('subscribe'),

  /// Apple Pay only. Android's parser returns null for this value.
  topUp('topUp');

  const WalletButtonType(this.value);
  final String value;
}

/// One color, or a light and dark pair. `#RRGGBB` or `#AARRGGBB`.
///
/// [ThemeColor.new] paints the same color in both schemes.
class ThemeColor {
  const ThemeColor(this.value) : light = null, dark = null;

  const ThemeColor.pair({required String this.light, required String this.dark})
    : value = null;

  final String? value;
  final String? light;
  final String? dark;

  Object toJson() {
    if (value != null) return value!;
    return {'light': light, 'dark': dark};
  }
}

/// Corner scale 0...24, or a named stop.
///
/// [Corners.sharp] is 0, [Corners.standard] is 16 (`default`), and
/// [Corners.rounded] is 24.
class Corners {
  const Corners.sharp() : _json = 'sharp';

  const Corners.standard() : _json = 'default';

  const Corners.rounded() : _json = 'rounded';

  const Corners.radius(double radius) : _json = radius;

  final Object _json;

  Object toJson() => _json;
}

/// Exact semantic colors. Each one replaces only the role it names.
class AppearanceOverrides {
  const AppearanceOverrides({
    this.onBrandColor,
    this.textColor,
    this.linkColor,
    this.borderColor,
    this.componentColor,
    this.selectedColor,
    this.secondaryButtonColor,
  });

  final ThemeColor? onBrandColor;
  final ThemeColor? textColor;
  final ThemeColor? linkColor;
  final ThemeColor? borderColor;
  final ThemeColor? componentColor;
  final ThemeColor? selectedColor;
  final ThemeColor? secondaryButtonColor;

  Map<String, dynamic> toJson() => {
    if (onBrandColor != null) 'onBrandColor': onBrandColor!.toJson(),
    if (textColor != null) 'textColor': textColor!.toJson(),
    if (linkColor != null) 'linkColor': linkColor!.toJson(),
    if (borderColor != null) 'borderColor': borderColor!.toJson(),
    if (componentColor != null) 'componentColor': componentColor!.toJson(),
    if (selectedColor != null) 'selectedColor': selectedColor!.toJson(),
    if (secondaryButtonColor != null)
      'secondaryButtonColor': secondaryButtonColor!.toJson(),
  };
}

/// Type family. The system font scale applies.
class AppearanceTypography {
  const AppearanceTypography({this.fontFamily});

  final String? fontFamily;

  Map<String, dynamic> toJson() => {
    if (fontFamily != null) 'fontFamily': fontFamily,
  };
}

/// Idle field stroke, in points, clamped to 0...4 by the native SDK.
class AppearanceBorders {
  const AppearanceBorders({this.width});

  final double? width;

  Map<String, dynamic> toJson() => {if (width != null) 'width': width};
}

/// Control geometry. [AppearanceShape.pillButtons] defaults to a pill when omitted.
class AppearanceShape {
  const AppearanceShape({this.corners, this.pillButtons});

  final Corners? corners;
  final bool? pillButtons;

  Map<String, dynamic> toJson() => {
    if (corners != null) 'corners': corners!.toJson(),
    if (pillButtons != null) 'pillButtons': pillButtons,
  };
}

/// Merchant theme. An empty value is the built-in light and dark themes.
///
/// Native `Appearance.from` reads these keys. Overrides are painted as sent.
class Appearance {
  const Appearance({
    this.colorScheme,
    this.brandColor,
    this.accentColor,
    this.backgroundColor,
    this.neutralTint,
    this.overrides,
    this.typography,
    this.borders,
    this.shape,
  });

  final ColorSchemePreference? colorScheme;
  final ThemeColor? brandColor;
  final ThemeColor? accentColor;
  final ThemeColor? backgroundColor;
  final ThemeColor? neutralTint;
  final AppearanceOverrides? overrides;
  final AppearanceTypography? typography;
  final AppearanceBorders? borders;
  final AppearanceShape? shape;

  Appearance copyWith({
    ColorSchemePreference? colorScheme,
    ThemeColor? brandColor,
    ThemeColor? accentColor,
    ThemeColor? backgroundColor,
    ThemeColor? neutralTint,
    AppearanceOverrides? overrides,
    AppearanceTypography? typography,
    AppearanceBorders? borders,
    AppearanceShape? shape,
  }) {
    return Appearance(
      colorScheme: colorScheme ?? this.colorScheme,
      brandColor: brandColor ?? this.brandColor,
      accentColor: accentColor ?? this.accentColor,
      backgroundColor: backgroundColor ?? this.backgroundColor,
      neutralTint: neutralTint ?? this.neutralTint,
      overrides: overrides ?? this.overrides,
      typography: typography ?? this.typography,
      borders: borders ?? this.borders,
      shape: shape ?? this.shape,
    );
  }

  Map<String, dynamic> toJson() {
    final overrideJson = overrides?.toJson();
    final typographyJson = typography?.toJson();
    final borderJson = borders?.toJson();
    final shapeJson = shape?.toJson();
    return {
      if (colorScheme != null) 'colorScheme': colorScheme!.value,
      if (brandColor != null) 'brandColor': brandColor!.toJson(),
      if (accentColor != null) 'accentColor': accentColor!.toJson(),
      if (backgroundColor != null) 'backgroundColor': backgroundColor!.toJson(),
      if (neutralTint != null) 'neutralTint': neutralTint!.toJson(),
      if (overrideJson != null && overrideJson.isNotEmpty)
        'overrides': overrideJson,
      if (typographyJson != null && typographyJson.isNotEmpty)
        'typography': typographyJson,
      if (borderJson != null && borderJson.isNotEmpty) 'borders': borderJson,
      if (shapeJson != null && shapeJson.isNotEmpty) 'shape': shapeJson,
    };
  }
}

class SavedCardsConfig {
  const SavedCardsConfig({this.enabled, this.optInVisible});

  final bool? enabled;
  final bool? optInVisible;

  Map<String, dynamic> toJson() => {
    if (enabled != null) 'enabled': enabled,
    if (optInVisible != null) 'optInVisible': optInVisible,
  };
}

class CardHolderName {
  const CardHolderName({
    required this.firstName,
    this.middleName,
    required this.lastName,
  });

  final String firstName;
  final String? middleName;
  final String lastName;
}

class CardHolderVerification {
  const CardHolderVerification({
    required this.name,
    required this.onCardHolderVerification,
  });

  final CardHolderName name;
  final bool Function(CardHolderVerificationResult result)
  onCardHolderVerification;
}

class CardInputsConfig {
  const CardInputsConfig({this.grouping});

  final CardGrouping? grouping;

  Map<String, dynamic> toJson() => {
    if (grouping != null) 'grouping': grouping!.value,
  };
}

class SubmitButtonConfig {
  const SubmitButtonConfig({this.visible, this.type});

  final bool? visible;
  final SubmitButtonType? type;

  Map<String, dynamic> toJson() => {
    if (visible != null) 'visible': visible,
    if (type != null) 'type': type!.value,
  };
}

class CardConfig {
  const CardConfig({
    this.savedCards,
    this.cardHolderVerification,
    this.inputs,
    this.validationMode,
    this.submitButton,
  });

  final SavedCardsConfig? savedCards;
  final CardHolderVerification? cardHolderVerification;
  final CardInputsConfig? inputs;
  final ValidationMode? validationMode;
  final SubmitButtonConfig? submitButton;

  Map<String, dynamic> toJson() => {
    if (savedCards != null) 'savedCards': savedCards!.toJson(),
    if (inputs != null) 'inputs': inputs!.toJson(),
    if (validationMode != null) 'validationMode': validationMode!.value,
    if (submitButton != null) 'submitButton': submitButton!.toJson(),
  };
}

class WalletAppearance {
  const WalletAppearance({this.color, this.radius, this.type});

  final WalletButtonColor? color;
  final double? radius;
  final WalletButtonType? type;

  Map<String, dynamic> toJson() => {
    if (color != null) 'color': color!.value,
    if (radius != null) 'radius': radius,
    if (type != null) 'type': type!.value,
  };
}

class ApplePayConfig {
  const ApplePayConfig({this.enabled, this.appearance});

  final bool? enabled;
  final WalletAppearance? appearance;

  Map<String, dynamic> toJson() => {
    if (enabled != null) 'enabled': enabled,
    if (appearance != null) 'appearance': appearance!.toJson(),
  };
}

class GooglePayConfig {
  const GooglePayConfig({this.enabled, this.appearance});

  final bool? enabled;
  final WalletAppearance? appearance;

  Map<String, dynamic> toJson() => {
    if (enabled != null) 'enabled': enabled,
    if (appearance != null) 'appearance': appearance!.toJson(),
  };
}

/// Shows "Pay with crypto". Continue opens the hosted crypto page. Off unless enabled.
class CryptoConfig {
  const CryptoConfig({this.enabled});

  final bool? enabled;

  Map<String, dynamic> toJson() => {if (enabled != null) 'enabled': enabled};
}

class PaymentMethodsConfig {
  const PaymentMethodsConfig({this.applePay, this.googlePay, this.crypto});

  final ApplePayConfig? applePay;
  final GooglePayConfig? googlePay;
  final CryptoConfig? crypto;

  Map<String, dynamic> toJson() => {
    if (applePay != null) 'applePay': applePay!.toJson(),
    if (googlePay != null) 'googlePay': googlePay!.toJson(),
    if (crypto != null) 'crypto': crypto!.toJson(),
  };
}

/// Which blocks to collect. A flag left off is not collected.
///
/// When set, this replaces the account field list. It is not merged with it.
class CustomerDetailsFields {
  const CustomerDetailsFields({
    this.fullName,
    this.email,
    this.phone,
    this.address,
  });

  final bool? fullName;
  final bool? email;
  final bool? phone;
  final bool? address;

  Map<String, dynamic> toJson() => {
    if (fullName != null) 'fullName': fullName,
    if (email != null) 'email': email,
    if (phone != null) 'phone': phone,
    if (address != null) 'address': address,
  };
}

/// Prefills the card form. Wallets do not use these values.
class CustomerDetailsDefaults {
  const CustomerDetailsDefaults({
    this.fullName,
    this.email,
    this.phone,
    this.country,
    this.region,
    this.city,
    this.postalCode,
    this.address,
  });

  final String? fullName;
  final String? email;
  final String? phone;
  final String? country;
  final String? region;
  final String? city;
  final String? postalCode;
  final String? address;

  Map<String, dynamic> toJson() => {
    if (fullName != null) 'fullName': fullName,
    if (email != null) 'email': email,
    if (phone != null) 'phone': phone,
    if (country != null) 'country': country,
    if (region != null) 'region': region,
    if (city != null) 'city': city,
    if (postalCode != null) 'postalCode': postalCode,
    if (address != null) 'address': address,
  };
}

/// Which payment methods collect shopper details.
///
/// The field list comes from the account, unless [fields] is set.
class CustomerDetailsConfig {
  const CustomerDetailsConfig({
    this.card,
    this.applePay,
    this.googlePay,
    this.fields,
    this.defaultValues,
  });

  /// Collect details before card, saved-card, and crypto pay.
  final bool? card;

  /// iOS. Apple Pay asks Wallet for the same sections.
  final bool? applePay;

  /// Android. Google Pay requests the billing contact.
  final bool? googlePay;

  final CustomerDetailsFields? fields;

  final CustomerDetailsDefaults? defaultValues;

  Map<String, dynamic> toJson() => {
    if (card != null) 'card': card,
    if (applePay != null) 'applePay': applePay,
    if (googlePay != null) 'googlePay': googlePay,
    if (fields != null) 'fields': fields!.toJson(),
    if (defaultValues != null) 'defaultValues': defaultValues!.toJson(),
  };
}

class OptionsConfig {
  const OptionsConfig({this.locale, this.appearance});

  final String? locale;
  final Appearance? appearance;

  Map<String, dynamic> toJson() => {
    if (locale != null) 'locale': locale,
    if (appearance != null) 'appearance': appearance!.toJson(),
  };
}

class PaymentConfig {
  const PaymentConfig({
    required this.publicKey,
    this.card,
    this.paymentMethods,
    this.customerDetails,
    this.options,
  });

  final String publicKey;
  final CardConfig? card;
  final PaymentMethodsConfig? paymentMethods;
  final CustomerDetailsConfig? customerDetails;
  final OptionsConfig? options;

  Map<String, dynamic> toJson() => {
    'publicKey': publicKey,
    if (card != null) 'card': card!.toJson(),
    if (paymentMethods != null) 'paymentMethods': paymentMethods!.toJson(),
    if (customerDetails != null) 'customerDetails': customerDetails!.toJson(),
    if (options != null) 'options': options!.toJson(),
  };
}

class PaymentIntent {
  const PaymentIntent({
    required this.orderPayload,
    required this.orderChecksum,
  });

  final String orderPayload;
  final String orderChecksum;

  Map<String, dynamic> toJson() => {
    'orderPayload': orderPayload,
    'orderChecksum': orderChecksum,
  };
}

class TransactionCustomer {
  const TransactionCustomer({
    this.id,
    this.siteId,
    this.identifier,
    this.firstName,
    this.lastName,
    this.country,
    this.state,
    this.city,
    this.zipCode,
    this.address,
    this.phone,
    this.email,
    this.isWhitelisted,
    this.isWhitelistedUntil,
    this.creationDate,
    this.creationTimestamp,
  });

  final String? id;
  final String? siteId;
  final String? identifier;
  final String? firstName;
  final String? lastName;
  final String? country;
  final String? state;
  final String? city;
  final String? zipCode;
  final String? address;
  final String? phone;
  final String? email;
  final bool? isWhitelisted;
  final String? isWhitelistedUntil;
  final String? creationDate;
  final int? creationTimestamp;
}

/// Status of the provider payment behind a crypto transaction.
///
/// Omitted when the API leaves it out or sends an unknown value.
enum TransactionCryptoStatus {
  requiresPaymentMethod('requires_payment_method'),
  requiresConfirmation('requires_confirmation'),
  requiresAction('requires_action'),
  processing('processing'),
  succeeded('succeeded'),
  canceled('canceled');

  const TransactionCryptoStatus(this.value);
  final String value;

  static TransactionCryptoStatus? tryParse(String? raw) {
    if (raw == null) return null;
    for (final status in values) {
      if (status.value == raw) return status;
    }
    return null;
  }
}

class Transaction {
  const Transaction({
    this.id,
    this.status,
    this.amount,
    this.currencyKey,
    this.amountInEuro,
    this.externalOrderId,
    this.description,
    this.customerData,
    this.cryptoTransactionStatus,
  });

  final String? id;
  final String? status;
  final String? amount;
  final String? currencyKey;
  final String? amountInEuro;
  final String? externalOrderId;
  final String? description;
  final TransactionCustomer? customerData;

  /// Set for crypto payments only.
  final TransactionCryptoStatus? cryptoTransactionStatus;
}

class PaymentError {
  const PaymentError({required this.code, required this.message});

  final String code;
  final String message;
}

sealed class PaymentResult {
  const PaymentResult();
}

class PaymentResultComplete extends PaymentResult {
  const PaymentResultComplete(this.transaction);

  final Transaction transaction;
}

class PaymentResultFailed extends PaymentResult {
  const PaymentResultFailed(this.error);

  final PaymentError error;
}

class PaymentResultCanceled extends PaymentResult {
  const PaymentResultCanceled();
}

/// Crypto transfer is on-chain and waiting for confirmation.
///
/// The order is consumed. Do not offer a retry. Poll the transaction from
/// your backend, or wait for the webhook.
class PaymentResultProcessing extends PaymentResult {
  const PaymentResultProcessing(this.transaction);

  final Transaction transaction;
}

class WalletState {
  const WalletState({
    required this.isAvailable,
    required this.isReady,
    required this.isOrderConsumed,
    required this.isInteractionEnabled,
  });

  final bool isAvailable;
  final bool isReady;
  final bool isOrderConsumed;
  final bool isInteractionEnabled;
}
