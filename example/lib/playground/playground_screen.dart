import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:xmoney/xmoney.dart';

import '../backend/demo_checkout_backend.dart';
import '../sample_helpers.dart';
import '../theme/example_colors.dart';
import '../theme/example_theme.dart';
import '../ui/example_components.dart';
import 'appearance_playground_screen.dart';
import 'playground_models.dart';

class PlaygroundScreen extends StatefulWidget {
  const PlaygroundScreen({
    required this.secrets,
    required this.onBack,
    super.key,
  });

  final DemoSecrets secrets;
  final VoidCallback onBack;

  @override
  State<PlaygroundScreen> createState() => _PlaygroundScreenState();
}

class _PlaygroundScreenState extends State<PlaygroundScreen> {
  PlaygroundMode _mode = PlaygroundMode.sheet;
  var _amountMinor = playgroundAmountMinor;
  var _savedCards = true;
  var _optInVisible = true;
  var _submitVisible = true;
  var _validation = ValidationMode.onTouched;
  var _grouping = CardGrouping.condensed;
  var _locale = playgroundLocaleOptions.first.value;
  var _walletEnabled = true;
  var _crypto = false;
  var _buttonType = SubmitButtonType.pay;
  var _customerDetailsCard = false;
  var _customerDetailsWallet = false;
  var _fieldsOverride = false;
  var _fieldFullName = true;
  var _fieldEmail = true;
  var _fieldPhone = false;
  var _fieldAddress = true;
  var _prefill = false;
  var _prefillDraft = PlaygroundCustomerDefaults.sample;
  var _appliedDefaults = PlaygroundCustomerDefaults.sample;
  var _defaultsRevision = 0;
  var _nameCheck = false;
  var _walletColor = 'auto';
  var _walletType = WalletButtonType.pay;
  final _walletRadius = playgroundWalletRadiusRange();
  late double _walletRadiusValue = _walletRadius.initial;
  var _colorScheme = ColorSchemePreference.automatic;
  var _appearance = exampleAppearance();
  var _fontFamily = '';
  String? _selectedPresetId;
  var _showAppearance = false;

  PaymentIntent? _intent;
  int? _intentAmount;
  PaymentResult? _lastResult;
  String? _error;
  var _loading = false;
  var _ready = false;
  var _consumed = false;
  var _didProcess = false;
  var _session = 0;
  var _orderRequest = 0;
  var _chromeGen = 0;
  bool? _lastDark;

  /// Snapshot handed to the native view at mount. Later appearance, locale,
  /// and wallet edits go through the controller so the element does not
  /// receive `updateAll`.
  PaymentConfig? _mountedConfig;
  String? _mountedChrome;
  String? _pushedLocale;

  final _elementController = PaymentElementController();
  final _walletController = WalletPayButtonController();
  final _sheet = PaymentSheetController();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final dark = context.exampleDark;
    final changed = _lastDark != null && _lastDark != dark;
    _lastDark = dark;
    _mountedConfig ??= _liveConfiguration(dark);
    _mountedChrome ??= _chromeSignature(dark);
    _pushedLocale ??= _locale;
    if (changed && _colorScheme == ColorSchemePreference.automatic) {
      unawaited(_pushChrome());
    }
  }

  @override
  void dispose() {
    _orderRequest++;
    _chromeGen++;
    _sheet.dispose();
    super.dispose();
  }

  String get _walletLabel => playgroundWalletLabel();

  String get _structuralKey => [
    _walletEnabled,
    _crypto,
    _savedCards,
    _optInVisible,
    _grouping.value,
    _nameCheck,
    _customerDetailsCard,
    _customerDetailsWallet,
    _fieldsOverride,
    _fieldFullName,
    _fieldEmail,
    _fieldPhone,
    _fieldAddress,
    _prefill,
    _defaultsRevision,
    _buttonType.value,
    _validation.value,
    _submitVisible,
  ].join('|');

  String get _surfaceKey => '$_mode|$_structuralKey|$_session';

  bool get _amountLocked => _mode == PlaygroundMode.sheet
      ? _lastResult != null && orderConsumed(_lastResult!, _didProcess)
      : _consumed;

  bool get _showResult {
    if (_mode == PlaygroundMode.sheet) {
      return _lastResult != null && orderConsumed(_lastResult!, _didProcess);
    }
    return _consumed;
  }

  String get _preparingMessage {
    if (_mode == PlaygroundMode.wallet) return 'Preparing $_walletLabel…';
    if (defaultTargetPlatform == TargetPlatform.android &&
        _mode == PlaygroundMode.embedded) {
      return 'Preparing embedded element…';
    }
    return 'Preparing checkout…';
  }

  ColorSchemePreference _resolvedScheme(bool dark) {
    if (_colorScheme == ColorSchemePreference.automatic) {
      return exampleColorScheme(dark);
    }
    return _colorScheme;
  }

  Appearance _resolvedAppearance(bool dark) {
    return styledPlaygroundAppearance(
      appearance: _appearance,
      fontFamily: _fontFamily,
      colorScheme: _resolvedScheme(dark),
    );
  }

  WalletAppearance _walletAppearance() {
    final color = switch (_walletColor) {
      'black' => WalletButtonColor.black,
      'white' => WalletButtonColor.white,
      'white-outline' => WalletButtonColor.whiteOutline,
      _ => null,
    };
    return WalletAppearance(
      color: color,
      radius: _walletRadiusValue,
      type: _walletType,
    );
  }

  String _chromeSignature(bool dark) {
    return jsonEncode({
      'appearance': _resolvedAppearance(dark).toJson(),
      'locale': _locale,
      'wallet': _walletAppearance().toJson(),
    });
  }

  PaymentConfig _liveConfiguration(bool dark) {
    final wallet = _walletAppearance();
    return PaymentConfig(
      publicKey: widget.secrets.publicKey,
      paymentMethods: PaymentMethodsConfig(
        applePay: ApplePayConfig(enabled: _walletEnabled, appearance: wallet),
        googlePay: GooglePayConfig(enabled: _walletEnabled, appearance: wallet),
        crypto: CryptoConfig(enabled: _crypto),
      ),
      customerDetails: CustomerDetailsConfig(
        card: _customerDetailsCard,
        applePay: _customerDetailsWallet,
        googlePay: _customerDetailsWallet,
        fields: _fieldsOverride
            ? CustomerDetailsFields(
                fullName: _fieldFullName,
                email: _fieldEmail,
                phone: _fieldPhone,
                address: _fieldAddress,
              )
            : null,
        defaultValues: _prefill ? _appliedDefaults.toConfig() : null,
      ),
      card: CardConfig(
        savedCards: SavedCardsConfig(
          enabled: _savedCards,
          optInVisible: _optInVisible,
        ),
        cardHolderVerification: _nameCheck
            ? CardHolderVerification(
                name: const CardHolderName(firstName: 'John', lastName: 'Doe'),
                onCardHolderVerification: acceptMatchedCardHolder,
              )
            : null,
        inputs: CardInputsConfig(grouping: _grouping),
        validationMode: _validation,
        submitButton: SubmitButtonConfig(
          visible: _submitVisible,
          type: _buttonType,
        ),
      ),
      options: OptionsConfig(
        locale: _locale,
        appearance: _resolvedAppearance(dark),
      ),
    );
  }

  void _captureMount(bool dark) {
    _mountedConfig = _liveConfiguration(dark);
    _mountedChrome = _chromeSignature(dark);
    _pushedLocale = _locale;
  }

  void _clearInline() {
    _lastResult = null;
    _consumed = false;
    _ready = false;
    _didProcess = false;
    _error = null;
    _intent = null;
    _intentAmount = null;
    _loading = false;
  }

  PaymentConfig _sheetConfiguration(bool dark) {
    final config = _liveConfiguration(dark);
    final card = config.card;
    final button = card?.submitButton;
    if (button?.visible != false) return config;
    return PaymentConfig(
      publicKey: config.publicKey,
      paymentMethods: config.paymentMethods,
      customerDetails: config.customerDetails,
      options: config.options,
      card: CardConfig(
        savedCards: card?.savedCards,
        cardHolderVerification: card?.cardHolderVerification,
        inputs: card?.inputs,
        validationMode: card?.validationMode,
        submitButton: SubmitButtonConfig(visible: true, type: button?.type),
      ),
    );
  }

  bool _sheetPresentStillCurrent(int request, int amount) {
    return mounted &&
        request == _orderRequest &&
        _amountMinor == amount &&
        _mode == PlaygroundMode.sheet;
  }

  void _abandonSheetPresent() {
    if (!mounted || _mode != PlaygroundMode.sheet) return;
    setState(() => _loading = false);
  }

  void _setChrome(VoidCallback change) {
    setState(change);
    unawaited(_pushChrome());
  }

  void _setStructural(VoidCallback change) {
    final inline = _mode != PlaygroundMode.sheet;
    setState(() {
      change();
      if (inline) {
        _clearInline();
        _loading = true;
      }
      _captureMount(context.exampleDark);
    });
    if (inline) unawaited(_loadInlineOrder());
  }

  Future<void> _pushChrome() async {
    if (!mounted || _mode == PlaygroundMode.sheet) return;
    final dark = context.exampleDark;
    final signature = _chromeSignature(dark);
    if (signature == _mountedChrome) return;
    final generation = ++_chromeGen;
    final appearance = _resolvedAppearance(dark);
    final locale = _locale;
    final wallet = _walletAppearance();
    final mode = _mode;
    try {
      if (mode == PlaygroundMode.embedded) {
        await _elementController.updateAppearance(appearance);
        if (!mounted || generation != _chromeGen) return;
        await _elementController.updateLocale(locale);
        if (!mounted || generation != _chromeGen) return;
        await _elementController.updateWalletAppearance(
          applePay: ApplePayConfig(appearance: wallet),
          googlePay: GooglePayConfig(appearance: wallet),
        );
      } else if (mode == PlaygroundMode.wallet) {
        await _walletController.updateAppearance(wallet);
        if (!mounted || generation != _chromeGen) return;
        if (_pushedLocale != locale) {
          if (defaultTargetPlatform == TargetPlatform.iOS) {
            setState(() => _ready = false);
          }
          await _walletController.updateLocale(locale);
          if (!mounted || generation != _chromeGen) return;
          _pushedLocale = locale;
        }
      }
      if (!mounted || generation != _chromeGen) return;
      _mountedChrome = signature;
    } catch (error) {
      if (!mounted || generation != _chromeGen || isNotInitialized(error)) {
        return;
      }
      setState(() => _error = _errorText(error));
    }
  }

  Future<void> _loadInlineOrder() async {
    if (_mode == PlaygroundMode.sheet) return;
    final request = ++_orderRequest;
    final amount = _amountMinor;
    if (mounted) setState(() => _loading = true);
    try {
      final next = await DemoCheckoutBackend(
        widget.secrets,
      ).createPaymentIntent(amountMinor: amount);
      if (!mounted || request != _orderRequest) return;
      setState(() {
        _intent = next;
        _intentAmount = amount;
        _loading = false;
      });
    } catch (error) {
      if (!mounted || request != _orderRequest) return;
      setState(() {
        _error = _errorText(error);
        _loading = false;
      });
    }
  }

  void _onMode(PlaygroundMode mode) {
    if (mode == _mode) return;
    _orderRequest++;
    final keepResult =
        _lastResult != null && orderConsumed(_lastResult!, _didProcess);
    setState(() {
      _mode = mode;
      if (!keepResult) _lastResult = null;
      // An in-flight inline prepare exits on the bumped request id and never
      // clears these, so the Sheet button would keep spinning.
      if (mode == PlaygroundMode.sheet) {
        _loading = false;
        _error = null;
      }
    });
    if (mode == PlaygroundMode.sheet) return;
    setState(() {
      _clearInline();
      _loading = true;
      _captureMount(context.exampleDark);
    });
    unawaited(_loadInlineOrder());
  }

  void _changeAmount(int next) {
    if (_amountLocked) return;
    _orderRequest++;
    setState(() {
      _amountMinor = next;
      if (_mode == PlaygroundMode.sheet) {
        _intent = null;
        _intentAmount = null;
      }
    });
    if (_mode == PlaygroundMode.sheet || _consumed) return;
    if (_intent == null) {
      unawaited(_loadInlineOrder());
      return;
    }
    unawaited(_replaceOrder());
  }

  Future<void> _replaceOrder() async {
    final request = ++_orderRequest;
    final amount = _amountMinor;
    final wallet = _mode == PlaygroundMode.wallet;
    try {
      Future<PaymentIntent> create() async {
        await Future<void>.delayed(const Duration(milliseconds: 300));
        final current = wallet
            ? _walletController.isUpdateCurrent
            : _elementController.isUpdateCurrent;
        if (!current || request != _orderRequest) {
          throw StateError('superseded');
        }
        return DemoCheckoutBackend(
          widget.secrets,
        ).createPaymentIntent(amountMinor: amount);
      }

      final next = wallet
          ? await _walletController.updateOrderWith(create)
          : await _elementController.updateOrderWith(create);
      if (!mounted ||
          request != _orderRequest ||
          _mode == PlaygroundMode.sheet) {
        return;
      }
      setState(() {
        _intent = next;
        _intentAmount = amount;
      });
    } catch (error) {
      if (!mounted || request != _orderRequest || isSupersededUpdate(error)) {
        return;
      }
      if (error is StateError && error.message == 'superseded') return;
      if (isNotInitialized(error)) {
        await _loadInlineOrder();
        return;
      }
      setState(() => _error = _errorText(error));
    }
  }

  void _applyPreset(AppearancePreset preset) {
    _setChrome(() {
      _appearance = preset.appearance;
      _fontFamily = preset.appearance.typography?.fontFamily ?? '';
      _selectedPresetId = preset.id;
    });
  }

  void _newPayment() {
    _session++;
    setState(() {
      _clearInline();
      _captureMount(context.exampleDark);
    });
    if (_mode != PlaygroundMode.sheet) {
      setState(() => _loading = true);
      unawaited(_loadInlineOrder());
    }
  }

  Future<void> _presentSheet() async {
    final dark = context.exampleDark;
    final request = _orderRequest;
    final amount = _amountMinor;
    setState(() {
      _loading = true;
      _error = null;
      _didProcess = false;
    });
    try {
      final cached = _intentAmount == amount ? _intent : null;
      final next =
          cached ??
          await DemoCheckoutBackend(
            widget.secrets,
          ).createPaymentIntent(amountMinor: amount);
      if (!_sheetPresentStillCurrent(request, amount)) {
        _abandonSheetPresent();
        return;
      }
      setState(() {
        _intent = next;
        _intentAmount = amount;
      });
      await _sheet.init(_sheetConfiguration(dark));
      if (!_sheetPresentStillCurrent(request, amount)) {
        _abandonSheetPresent();
        return;
      }
      var processed = false;
      final result = await _sheet.present(
        next,
        onEvent: (event) {
          if (event is PaymentSheetReadyEvent && mounted) {
            setState(() => _loading = false);
          }
          if (event is PaymentSheetProcessingEvent && event.isProcessing) {
            processed = true;
            _didProcess = true;
            if (mounted) setState(() {});
          }
        },
      );
      if (!mounted) return;
      final consumed = orderConsumed(result, processed);
      setState(() {
        _lastResult = result;
        _loading = false;
        _didProcess = processed;
        _consumed = consumed;
        if (consumed) {
          _intent = null;
          _intentAmount = null;
        }
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = _errorText(error);
        _loading = false;
      });
    }
  }

  void _onElementEvent(PaymentElementEvent event) {
    if (event is PaymentElementProcessingEvent && event.isProcessing) {
      _didProcess = true;
    }
    if (event is PaymentElementAvailabilityEvent && event.isOrderConsumed) {
      _consumed = true;
    }
    final bound = isNativeBoundElementEvent(event);
    if (bound) _ready = true;
    if (bound ||
        event is PaymentElementProcessingEvent ||
        event is PaymentElementAvailabilityEvent) {
      setState(() {});
      if (bound) unawaited(_pushChrome());
    }
  }

  void _onWalletEvent(WalletPayEvent event) {
    if (event is WalletPayProcessingEvent && event.isProcessing) {
      _didProcess = true;
    }
    if (event is WalletPayAvailabilityEvent && event.isOrderConsumed) {
      _consumed = true;
    }
    final bound = isNativeBoundWalletEvent(event);
    if (bound) _ready = true;
    if (bound ||
        event is WalletPayProcessingEvent ||
        event is WalletPayAvailabilityEvent) {
      setState(() {});
      if (bound) unawaited(_pushChrome());
    }
  }

  void _onInlineResult(PaymentResult result) {
    final bindError = bindFailureMessage(result);
    setState(() {
      if (bindError != null) {
        _error = bindError;
        _ready = true;
      }
      _lastResult = result;
      if (orderConsumed(result, _didProcess)) _consumed = true;
    });
  }

  String _sheetButtonLabel() {
    final canceled =
        _lastResult is PaymentResultCanceled &&
        !orderConsumed(_lastResult!, _didProcess);
    return playgroundSheetLabel(_buttonType, canceled: canceled);
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        _checkout(context),
        if (_showAppearance)
          Positioned.fill(
            child: AppearancePlaygroundScreen(
              secrets: widget.secrets,
              appearance: _appearance,
              fontFamily: _fontFamily,
              selectedPresetId: _selectedPresetId,
              colorScheme: _colorScheme,
              onBack: () => setState(() => _showAppearance = false),
              onChangeAppearance: (appearance) =>
                  _setChrome(() => _appearance = appearance),
              onChangeFont: (font) => _setChrome(() => _fontFamily = font),
              onSelectPreset: _applyPreset,
            ),
          ),
      ],
    );
  }

  Widget _checkout(BuildContext context) {
    final colors = context.exampleColors;
    final currency = widget.secrets.currency;
    final walletColors = playgroundWalletColorOptions();

    return Scaffold(
      backgroundColor: colors.bg,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: Column(
          children: [
            ExampleTopBar(title: 'Playground', onBack: widget.onBack),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: ExampleSegmentedRow<PlaygroundMode>(
                options: [
                  (label: 'Sheet', value: PlaygroundMode.sheet),
                  (label: _walletLabel, value: PlaygroundMode.wallet),
                  (label: 'Embedded', value: PlaygroundMode.embedded),
                ],
                value: _mode,
                onChanged: _onMode,
              ),
            ),
            Expanded(
              child: ListView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                children: [
                  ExampleSection(
                    title: 'Amount',
                    children: [
                      _AmountRow(
                        amountLabel: formatMoney(
                          _amountMinor,
                          currency: currency,
                        ),
                        stepLabel: formatMoney(
                          playgroundAmountStep,
                          currency: currency,
                        ),
                        minusEnabled:
                            !_amountLocked &&
                            _amountMinor > playgroundAmountMin,
                        plusEnabled: !_amountLocked,
                        onMinus: () => _changeAmount(
                          (_amountMinor - playgroundAmountStep)
                              .clamp(playgroundAmountMin, _amountMinor)
                              .toInt(),
                        ),
                        onPlus: () =>
                            _changeAmount(_amountMinor + playgroundAmountStep),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  ExampleSection(
                    title: 'Theme',
                    children: [
                      _LabeledSegment<ColorSchemePreference>(
                        label: 'Style',
                        options: playgroundColorSchemeOptions,
                        value: _colorScheme,
                        onChanged: (value) =>
                            _setChrome(() => _colorScheme = value),
                      ),
                      PlaygroundPresetSwatches(
                        selectedId: _selectedPresetId,
                        onSelect: _applyPreset,
                      ),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                          child: TextButton(
                            onPressed: () =>
                                setState(() => _showAppearance = true),
                            child: Text(
                              'Customize',
                              style: TextStyle(
                                color: colors.accent,
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  ExampleSection(
                    title: 'Payment methods',
                    children: [
                      ExampleSwitchRow(
                        title: _walletLabel,
                        subtitle: '',
                        value: _walletEnabled,
                        onChanged: (value) =>
                            _setStructural(() => _walletEnabled = value),
                      ),
                      ExampleSwitchRow(
                        title: 'Crypto',
                        subtitle: '',
                        value: _crypto,
                        showDivider: true,
                        onChanged: (value) =>
                            _setStructural(() => _crypto = value),
                      ),
                      ExampleSwitchRow(
                        title: 'Saved cards',
                        subtitle: '',
                        value: _savedCards,
                        showDivider: true,
                        onChanged: (value) =>
                            _setStructural(() => _savedCards = value),
                      ),
                      if (_savedCards)
                        ExampleSwitchRow(
                          title: 'Save card',
                          subtitle: '',
                          value: _optInVisible,
                          showDivider: true,
                          onChanged: (value) =>
                              _setStructural(() => _optInVisible = value),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  ExampleSection(
                    title: 'Card',
                    children: [
                      ExampleOptionRow<String>(
                        title: 'Language',
                        options: playgroundLocaleOptions,
                        value: playgroundOption(
                          playgroundLocaleOptions,
                          _locale,
                        ),
                        onChanged: (option) =>
                            _setChrome(() => _locale = option.value),
                      ),
                      _LabeledSegment<CardGrouping>(
                        label: 'Grouping',
                        options: playgroundGroupingOptions,
                        value: _grouping,
                        onChanged: (value) =>
                            _setStructural(() => _grouping = value),
                      ),
                      ExampleOptionRow<ValidationMode>(
                        title: 'Validation',
                        options: playgroundValidationOptions,
                        value: playgroundOption(
                          playgroundValidationOptions,
                          _validation,
                        ),
                        showDivider: true,
                        onChanged: (option) =>
                            _setStructural(() => _validation = option.value),
                      ),
                      ExampleOptionRow<SubmitButtonType>(
                        title: 'Pay button',
                        options: playgroundButtonTypeOptions,
                        value: playgroundOption(
                          playgroundButtonTypeOptions,
                          _buttonType,
                        ),
                        showDivider: true,
                        onChanged: (option) =>
                            _setStructural(() => _buttonType = option.value),
                      ),
                      ExampleSwitchRow(
                        title: 'Show Pay button',
                        subtitle: _mode == PlaygroundMode.embedded
                            ? ''
                            : 'Sheet always shows it',
                        value: _mode == PlaygroundMode.embedded
                            ? _submitVisible
                            : true,
                        enabled: _mode == PlaygroundMode.embedded,
                        showDivider: true,
                        onChanged: (value) =>
                            _setStructural(() => _submitVisible = value),
                      ),
                      ExampleSwitchRow(
                        title: 'Name check',
                        subtitle: '',
                        value: _nameCheck,
                        showDivider: true,
                        onChanged: (value) =>
                            _setStructural(() => _nameCheck = value),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  ExampleSection(
                    title: 'Customer',
                    children: [
                      ExampleSwitchRow(
                        title: 'Card details',
                        subtitle: '',
                        value: _customerDetailsCard,
                        onChanged: (value) =>
                            _setStructural(() => _customerDetailsCard = value),
                      ),
                      ExampleSwitchRow(
                        title: '$_walletLabel details',
                        subtitle: '',
                        value: _customerDetailsWallet,
                        enabled: _walletEnabled,
                        showDivider: true,
                        onChanged: (value) => _setStructural(
                          () => _customerDetailsWallet = value,
                        ),
                      ),
                      ExampleSwitchRow(
                        title: 'Custom field list',
                        subtitle: '',
                        value: _fieldsOverride,
                        showDivider: true,
                        onChanged: (value) =>
                            _setStructural(() => _fieldsOverride = value),
                      ),
                      if (_fieldsOverride) ...[
                        ExampleSwitchRow(
                          title: 'Name',
                          subtitle: '',
                          value: _fieldFullName,
                          showDivider: true,
                          onChanged: (value) =>
                              _setStructural(() => _fieldFullName = value),
                        ),
                        ExampleSwitchRow(
                          title: 'Email',
                          subtitle: '',
                          value: _fieldEmail,
                          showDivider: true,
                          onChanged: (value) =>
                              _setStructural(() => _fieldEmail = value),
                        ),
                        ExampleSwitchRow(
                          title: 'Phone',
                          subtitle: '',
                          value: _fieldPhone,
                          showDivider: true,
                          onChanged: (value) =>
                              _setStructural(() => _fieldPhone = value),
                        ),
                        ExampleSwitchRow(
                          title: 'Address',
                          subtitle: '',
                          value: _fieldAddress,
                          showDivider: true,
                          onChanged: (value) =>
                              _setStructural(() => _fieldAddress = value),
                        ),
                      ],
                      ExampleSwitchRow(
                        title: 'Prefill card form',
                        subtitle: '',
                        value: _prefill,
                        showDivider: true,
                        onChanged: (value) =>
                            _setStructural(() => _prefill = value),
                      ),
                      if (_prefill)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                          child: Column(
                            children: [
                              for (final field
                                  in PlaygroundCustomerDefaults.fields) ...[
                                _PrefillField(
                                  key: ValueKey(field.key),
                                  title: field.label,
                                  value: _prefillDraft.valueFor(field.key),
                                  onChanged: (value) => setState(() {
                                    _prefillDraft = _prefillDraft.copyWithKey(
                                      field.key,
                                      value,
                                    );
                                  }),
                                ),
                                const SizedBox(height: 10),
                              ],
                              ExampleButton(
                                label: 'Apply prefill',
                                variant: ExampleButtonVariant.secondary,
                                onPressed: () => _setStructural(() {
                                  _appliedDefaults = _prefillDraft;
                                  _defaultsRevision++;
                                }),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                  if (_walletEnabled) ...[
                    const SizedBox(height: 16),
                    ExampleSection(
                      title: 'Wallet button',
                      children: [
                        _LabeledSegment<String>(
                          label: 'Color',
                          options: walletColors,
                          value: _walletColor,
                          onChanged: (value) =>
                              _setChrome(() => _walletColor = value),
                        ),
                        ExampleOptionRow<WalletButtonType>(
                          title: 'Type',
                          options: playgroundWalletTypeOptions,
                          value: playgroundOption(
                            playgroundWalletTypeOptions,
                            _walletType,
                          ),
                          onChanged: (option) =>
                              _setChrome(() => _walletType = option.value),
                        ),
                        _RadiusSlider(
                          value: _walletRadiusValue,
                          min: _walletRadius.min,
                          max: _walletRadius.max,
                          onChanged: (value) =>
                              _setChrome(() => _walletRadiusValue = value),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 16),
                  Text(
                    'Checkout',
                    style: TextStyle(
                      color: colors.text,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (!_showResult) _checkoutSurface(),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    ExampleStatusChip(
                      text: _error!,
                      kind: ExampleStatusKind.error,
                    ),
                  ],
                  if (_showResult && _lastResult != null) ...[
                    const SizedBox(height: 12),
                    ExampleResultPanel(result: _lastResult!),
                    const SizedBox(height: 12),
                    ExampleButton(
                      label: 'New payment',
                      variant: ExampleButtonVariant.secondary,
                      onPressed: _newPayment,
                    ),
                  ],
                  if (_mode == PlaygroundMode.wallet &&
                      defaultTargetPlatform == TargetPlatform.iOS) ...[
                    const SizedBox(height: 12),
                    const ExampleStatusChip(
                      text: 'Apple Pay needs a physical device.',
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _checkoutSurface() {
    final intent = _intent;
    final config = _mountedConfig;
    if (_mode == PlaygroundMode.sheet) {
      return ExampleButton(
        label: _sheetButtonLabel(),
        loading: _loading,
        onPressed: () => unawaited(_presentSheet()),
      );
    }
    if (intent == null || config == null) {
      return _loading
          ? ExampleLoader(message: _preparingMessage)
          : const SizedBox.shrink();
    }
    if (_mode == PlaygroundMode.wallet) {
      return MerchantReadyGate(
        key: ValueKey(_surfaceKey),
        ready: _ready,
        message: _preparingMessage,
        minHeight: 56,
        child: SizedBox(
          height: 56,
          child: defaultTargetPlatform == TargetPlatform.iOS
              ? ApplePayButton(
                  configuration: config,
                  intent: intent,
                  controller: _walletController,
                  appearance: _walletAppearance(),
                  onEvent: _onWalletEvent,
                  onResult: _onInlineResult,
                )
              : GooglePayButton(
                  configuration: config,
                  intent: intent,
                  controller: _walletController,
                  appearance: _walletAppearance(),
                  onEvent: _onWalletEvent,
                  onResult: _onInlineResult,
                ),
        ),
      );
    }
    return MerchantReadyGate(
      key: ValueKey(_surfaceKey),
      ready: _ready,
      message: _preparingMessage,
      child: PaymentElement(
        controller: _elementController,
        configuration: config,
        intent: intent,
        onEvent: _onElementEvent,
        onResult: _onInlineResult,
      ),
    );
  }
}

String _errorText(Object error) {
  if (error is StateError) return error.message;
  return error.toString();
}

class _LabeledSegment<T extends Object> extends StatelessWidget {
  const _LabeledSegment({
    required this.label,
    required this.options,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final List<DemoOption<T>> options;
  final T value;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: context.exampleColors.muted,
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.4,
            ),
          ),
          const SizedBox(height: 8),
          ExampleSegmentedRow<T>(
            options: options,
            value: value,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

class _AmountRow extends StatelessWidget {
  const _AmountRow({
    required this.amountLabel,
    required this.stepLabel,
    required this.minusEnabled,
    required this.plusEnabled,
    required this.onMinus,
    required this.onPlus,
  });

  final String amountLabel;
  final String stepLabel;
  final bool minusEnabled;
  final bool plusEnabled;
  final VoidCallback onMinus;
  final VoidCallback onPlus;

  @override
  Widget build(BuildContext context) {
    final colors = context.exampleColors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      child: Row(
        children: [
          Expanded(
            child: Text(
              amountLabel,
              style: TextStyle(
                color: colors.text,
                fontSize: 24,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              border: Border.all(color: colors.hairline),
              borderRadius: BorderRadius.circular(ExampleRadii.pill),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _AmountStep(
                  icon: Icons.remove,
                  enabled: minusEnabled,
                  onPressed: onMinus,
                ),
                SizedBox(
                  width: 44,
                  child: Text(
                    stepLabel,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: colors.muted,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                _AmountStep(
                  icon: Icons.add,
                  enabled: plusEnabled,
                  onPressed: onPlus,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AmountStep extends StatelessWidget {
  const _AmountStep({
    required this.icon,
    required this.enabled,
    required this.onPressed,
  });

  final IconData icon;
  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.exampleColors;
    return Opacity(
      opacity: enabled ? 1 : 0.35,
      child: IconButton(
        onPressed: enabled ? onPressed : null,
        icon: Icon(icon, size: 16, color: colors.text),
        visualDensity: VisualDensity.compact,
      ),
    );
  }
}

class _RadiusSlider extends StatelessWidget {
  const _RadiusSlider({
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.exampleColors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
      child: Column(
        children: [
          Row(
            children: [
              Text(
                'Radius',
                style: TextStyle(
                  color: colors.text,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              Text(
                '${value.round()}',
                style: TextStyle(
                  color: colors.muted,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          Slider(
            value: value.clamp(min, max),
            min: min,
            max: max,
            divisions: (max - min).round(),
            activeColor: ExampleColors.purple,
            onChanged: (next) => onChanged(next.roundToDouble()),
          ),
        ],
      ),
    );
  }
}

class _PrefillField extends StatelessWidget {
  const _PrefillField({
    required this.title,
    required this.value,
    required this.onChanged,
    super.key,
  });

  final String title;
  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.exampleColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            color: colors.muted,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 4),
        TextFormField(
          initialValue: value,
          onChanged: onChanged,
          autocorrect: false,
          style: TextStyle(color: colors.text, fontSize: 16),
          decoration: InputDecoration(
            isDense: true,
            filled: true,
            fillColor: colors.elevated,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 10,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: colors.hairline),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: ExampleColors.purple),
            ),
          ),
        ),
      ],
    );
  }
}
