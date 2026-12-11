import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:xmoney/xmoney.dart';

typedef DemoOption<T> = ({String label, T value});

enum PlaygroundMode { sheet, wallet, embedded }

const playgroundAmountStep = 500;
const playgroundAmountMin = 499;
const playgroundAmountMinor = 499;

const playgroundLocaleOptions = <DemoOption<String>>[
  (label: 'English', value: 'en-US'),
  (label: 'Greek', value: 'el-GR'),
  (label: 'Romanian', value: 'ro-RO'),
  (label: 'Bulgarian', value: 'bg-BG'),
  (label: 'Hungarian', value: 'hu-HU'),
  (label: 'Polish', value: 'pl-PL'),
];

const playgroundColorSchemeOptions = <DemoOption<ColorSchemePreference>>[
  (label: 'Auto', value: ColorSchemePreference.automatic),
  (label: 'Light', value: ColorSchemePreference.light),
  (label: 'Dark', value: ColorSchemePreference.dark),
];

const playgroundButtonTypeOptions = <DemoOption<SubmitButtonType>>[
  (label: 'Pay', value: SubmitButtonType.pay),
  (label: 'Book', value: SubmitButtonType.book),
  (label: 'Buy', value: SubmitButtonType.buy),
  (label: 'Checkout', value: SubmitButtonType.checkout),
  (label: 'Donate', value: SubmitButtonType.donate),
  (label: 'Order', value: SubmitButtonType.order),
  (label: 'Subscribe', value: SubmitButtonType.subscribe),
  (label: 'Top up', value: SubmitButtonType.topUp),
  (label: 'Deposit', value: SubmitButtonType.deposit),
];

const playgroundValidationOptions = <DemoOption<ValidationMode>>[
  (label: 'On touched', value: ValidationMode.onTouched),
  (label: 'On change', value: ValidationMode.onChange),
  (label: 'On blur', value: ValidationMode.onBlur),
  (label: 'On submit', value: ValidationMode.onSubmit),
];

const playgroundGroupingOptions = <DemoOption<CardGrouping>>[
  (label: 'Condensed', value: CardGrouping.condensed),
  (label: 'Spaced', value: CardGrouping.spaced),
];

const playgroundWalletTypeOptions = <DemoOption<WalletButtonType>>[
  (label: 'Pay', value: WalletButtonType.pay),
  (label: 'Plain', value: WalletButtonType.plain),
  (label: 'Buy', value: WalletButtonType.buy),
  (label: 'Book', value: WalletButtonType.book),
  (label: 'Checkout', value: WalletButtonType.checkout),
  (label: 'Donate', value: WalletButtonType.donate),
  (label: 'Order', value: WalletButtonType.order),
  (label: 'Subscribe', value: WalletButtonType.subscribe),
];

enum CornerChoice { sharp, standard, rounded }

const playgroundCornerOptions = <DemoOption<CornerChoice>>[
  (label: 'Sharp', value: CornerChoice.sharp),
  (label: 'Default', value: CornerChoice.standard),
  (label: 'Rounded', value: CornerChoice.rounded),
];

class WalletRadiusRange {
  const WalletRadiusRange({
    required this.min,
    required this.max,
    required this.initial,
  });

  final double min;
  final double max;
  final double initial;
}

/// iOS standalone buttons are 56pt. Android Google Pay is 52dp, slider to 32.
WalletRadiusRange playgroundWalletRadiusRange() {
  if (defaultTargetPlatform == TargetPlatform.android) {
    return const WalletRadiusRange(min: 0, max: 32, initial: 26);
  }
  return const WalletRadiusRange(min: 0, max: 28, initial: 28);
}

String playgroundWalletLabel() {
  return defaultTargetPlatform == TargetPlatform.iOS
      ? 'Apple Pay'
      : 'Google Pay';
}

List<DemoOption<String>> playgroundWalletColorOptions() {
  const base = <DemoOption<String>>[
    (label: 'Auto', value: 'auto'),
    (label: 'Black', value: 'black'),
    (label: 'White', value: 'white'),
  ];
  if (defaultTargetPlatform == TargetPlatform.iOS) {
    return [...base, (label: 'White outline', value: 'white-outline')];
  }
  return base;
}

List<DemoOption<String>> playgroundFontFamilyOptions() {
  if (defaultTargetPlatform == TargetPlatform.android) {
    return const [
      (label: 'Default (Roobert)', value: ''),
      (label: 'Sans serif', value: 'sans-serif'),
      (label: 'Sans serif medium', value: 'sans-serif-medium'),
      (label: 'Sans serif light', value: 'sans-serif-light'),
      (label: 'Serif', value: 'serif'),
      (label: 'Monospace', value: 'monospace'),
      (label: 'Casual', value: 'casual'),
      (label: 'Cursive', value: 'cursive'),
    ];
  }
  return const [
    (label: 'Default (Roobert)', value: ''),
    (label: 'Georgia', value: 'Georgia'),
    (label: 'Courier New', value: 'Courier New'),
    (label: 'Avenir Next', value: 'Avenir Next'),
    (label: 'Helvetica Neue', value: 'Helvetica Neue'),
  ];
}

String playgroundSheetLabel(SubmitButtonType type, {required bool canceled}) {
  if (defaultTargetPlatform == TargetPlatform.android) {
    final verb = switch (type) {
      SubmitButtonType.book => 'Book',
      SubmitButtonType.buy => 'Buy',
      SubmitButtonType.checkout => 'Checkout',
      SubmitButtonType.donate => 'Donate',
      SubmitButtonType.order => 'Order',
      SubmitButtonType.subscribe => 'Subscribe',
      SubmitButtonType.topUp => 'Top up',
      SubmitButtonType.deposit => 'Deposit',
      SubmitButtonType.pay => 'Pay',
    };
    return '$verb with xMoney';
  }
  return canceled ? 'Continue' : 'Pay';
}

DemoOption<T> playgroundOption<T>(List<DemoOption<T>> options, T value) {
  for (final option in options) {
    if (option.value == value) return option;
  }
  return options.first;
}

class PlaygroundCustomerDefaults {
  const PlaygroundCustomerDefaults({
    this.fullName = 'Jane Doe',
    this.email = 'jane@example.com',
    this.phone = '+14155550100',
    this.country = 'US',
    this.region = 'CA',
    this.city = 'San Francisco',
    this.postalCode = '94105',
    this.address = '1 Market St',
  });

  final String fullName;
  final String email;
  final String phone;
  final String country;
  final String region;
  final String city;
  final String postalCode;
  final String address;

  static const sample = PlaygroundCustomerDefaults();

  static const fields = <({String key, String label})>[
    (key: 'fullName', label: 'Full name'),
    (key: 'email', label: 'Email'),
    (key: 'phone', label: 'Phone'),
    (key: 'country', label: 'Country'),
    (key: 'region', label: 'Region'),
    (key: 'city', label: 'City'),
    (key: 'postalCode', label: 'Postal code'),
    (key: 'address', label: 'Address'),
  ];

  String valueFor(String key) {
    return switch (key) {
      'fullName' => fullName,
      'email' => email,
      'phone' => phone,
      'country' => country,
      'region' => region,
      'city' => city,
      'postalCode' => postalCode,
      'address' => address,
      _ => '',
    };
  }

  PlaygroundCustomerDefaults copyWithKey(String key, String value) {
    return PlaygroundCustomerDefaults(
      fullName: key == 'fullName' ? value : fullName,
      email: key == 'email' ? value : email,
      phone: key == 'phone' ? value : phone,
      country: key == 'country' ? value : country,
      region: key == 'region' ? value : region,
      city: key == 'city' ? value : city,
      postalCode: key == 'postalCode' ? value : postalCode,
      address: key == 'address' ? value : address,
    );
  }

  CustomerDetailsDefaults toConfig() {
    return CustomerDetailsDefaults(
      fullName: fullName,
      email: email,
      phone: phone,
      country: country,
      region: region,
      city: city,
      postalCode: postalCode,
      address: address,
    );
  }
}

class AppearancePreset {
  const AppearancePreset({
    required this.id,
    required this.label,
    required this.description,
    required this.appearance,
  });

  final String id;
  final String label;
  final String description;
  final Appearance appearance;
}

const appearancePresets = <AppearancePreset>[
  AppearancePreset(
    id: 'default',
    label: 'xMoney',
    description: 'Built-in light and dark',
    appearance: Appearance(),
  ),
  AppearancePreset(
    id: 'sharp_blue',
    label: 'Sharp blue',
    description: 'Square corners, blue brand in both modes',
    appearance: Appearance(
      brandColor: ThemeColor.pair(light: '#1D4ED8', dark: '#436CDF'),
      shape: AppearanceShape(corners: Corners.sharp(), pillButtons: false),
    ),
  ),
  AppearancePreset(
    id: 'rounded_teal',
    label: 'Rounded teal',
    description: 'Rounded corners, teal brand in both modes',
    appearance: Appearance(
      brandColor: ThemeColor.pair(light: '#0F766E', dark: '#0F766E'),
      shape: AppearanceShape(corners: Corners.rounded()),
    ),
  ),
  AppearancePreset(
    id: 'yellow',
    label: 'Yellow',
    description: 'Yellow brand in both modes',
    appearance: Appearance(
      brandColor: ThemeColor.pair(light: '#FACC15', dark: '#FACC15'),
    ),
  ),
  AppearancePreset(
    id: 'black',
    label: 'Black',
    description: 'Black on a light sheet, white on the lifted black sheet',
    appearance: Appearance(
      brandColor: ThemeColor.pair(light: '#111111', dark: '#FFFFFF'),
      backgroundColor: ThemeColor.pair(light: '#F4F4F5', dark: '#000000'),
      neutralTint: ThemeColor.pair(light: '#6B7280', dark: '#7B909A'),
    ),
  ),
  AppearancePreset(
    id: 'warm_cream',
    label: 'Warm cream',
    description: 'Terracotta on cream, warm brown in dark',
    appearance: Appearance(
      brandColor: ThemeColor.pair(light: '#B4532A', dark: '#F0B090'),
      backgroundColor: ThemeColor.pair(light: '#FBF5EA', dark: '#140E0A'),
      neutralTint: ThemeColor.pair(light: '#8A7560', dark: '#CDB59A'),
    ),
  ),
];

String? themeColorLight(ThemeColor? color) {
  if (color == null) return null;
  return color.value ?? color.light;
}

/// `#RRGGBB` / `#AARRGGBB`, expanding a 3-digit shorthand. Blank or invalid returns null.
String? normalizeDemoHex(String raw) {
  var value = raw.trim().replaceFirst(RegExp(r'^#'), '').toUpperCase();
  if (value.isEmpty || !RegExp(r'^[0-9A-F]+$').hasMatch(value)) return null;
  if (value.length == 3) {
    value = value.split('').map((char) => '$char$char').join();
  }
  if (value.length != 6 && value.length != 8) return null;
  return '#$value';
}

String brandHex(Appearance appearance) {
  return themeColorLight(appearance.brandColor)?.toUpperCase() ?? '';
}

Appearance withBrand(Appearance appearance, String raw) {
  if (raw.trim().isEmpty) {
    return Appearance(
      colorScheme: appearance.colorScheme,
      accentColor: appearance.accentColor,
      backgroundColor: appearance.backgroundColor,
      neutralTint: appearance.neutralTint,
      overrides: appearance.overrides,
      typography: appearance.typography,
      borders: appearance.borders,
      shape: appearance.shape,
    );
  }
  final hex = normalizeDemoHex(raw);
  if (hex == null) return appearance;
  return appearance.copyWith(brandColor: ThemeColor(hex));
}

CornerChoice cornerChoiceOf(Appearance appearance) {
  final value = appearance.shape?.corners?.toJson();
  if (value == 'sharp' || value == 0 || value == 0.0) return CornerChoice.sharp;
  if (value == 'rounded' || value == 24 || value == 24.0) {
    return CornerChoice.rounded;
  }
  return CornerChoice.standard;
}

Appearance withCorners(Appearance appearance, CornerChoice choice) {
  final corners = switch (choice) {
    CornerChoice.sharp => const Corners.sharp(),
    CornerChoice.standard => const Corners.standard(),
    CornerChoice.rounded => const Corners.rounded(),
  };
  return appearance.copyWith(
    shape: AppearanceShape(
      corners: corners,
      pillButtons: appearance.shape?.pillButtons,
    ),
  );
}

Appearance withPillButtons(Appearance appearance, bool enabled) {
  return appearance.copyWith(
    shape: AppearanceShape(
      corners: appearance.shape?.corners,
      pillButtons: enabled,
    ),
  );
}

Appearance styledPlaygroundAppearance({
  required Appearance appearance,
  required String fontFamily,
  required ColorSchemePreference colorScheme,
}) {
  final next = fontFamily.isEmpty
      ? appearance
      : appearance.copyWith(
          typography: AppearanceTypography(fontFamily: fontFamily),
        );
  return next.copyWith(colorScheme: colorScheme);
}

Color colorFromDemoHex(String hex, {Color fallback = const Color(0xFF7C4DFF)}) {
  final normalized = normalizeDemoHex(hex);
  if (normalized == null) return fallback;
  final digits = normalized.substring(1);
  final argb = digits.length == 6 ? 'FF$digits' : digits;
  return Color(int.parse(argb, radix: 16));
}

/// Brand mixed over white. Weight matches the native preset swatches (0.18).
Color mixOverWhite(String hex, double weight) {
  final normalized = normalizeDemoHex(hex);
  if (normalized == null) return const Color(0xFFFFFFFF);
  var digits = normalized.substring(1);
  if (digits.length == 8) digits = digits.substring(2);
  final channels = [
    0,
    2,
    4,
  ].map((index) => int.parse(digits.substring(index, index + 2), radix: 16));
  int mix(int channel) => (channel * weight + 255 * (1 - weight)).round();
  final mixed = channels.map(mix).toList();
  return Color.fromARGB(255, mixed[0], mixed[1], mixed[2]);
}

bool acceptMatchedCardHolder(CardHolderVerificationResult result) {
  return result.status == CardHolderMatchStatus.matched;
}
