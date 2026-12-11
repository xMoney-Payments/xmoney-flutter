import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:xmoney/xmoney.dart';

import '../backend/demo_checkout_backend.dart';
import '../sample_helpers.dart';
import '../theme/example_colors.dart';
import '../theme/example_theme.dart';
import '../ui/example_components.dart';
import 'playground_models.dart';

class AppearancePlaygroundScreen extends StatefulWidget {
  const AppearancePlaygroundScreen({
    required this.secrets,
    required this.appearance,
    required this.fontFamily,
    required this.selectedPresetId,
    required this.colorScheme,
    required this.onBack,
    required this.onChangeAppearance,
    required this.onChangeFont,
    required this.onSelectPreset,
    super.key,
  });

  final DemoSecrets secrets;
  final Appearance appearance;
  final String fontFamily;
  final String? selectedPresetId;
  final ColorSchemePreference colorScheme;
  final VoidCallback onBack;
  final ValueChanged<Appearance> onChangeAppearance;
  final ValueChanged<String> onChangeFont;
  final ValueChanged<AppearancePreset> onSelectPreset;

  @override
  State<AppearancePlaygroundScreen> createState() =>
      _AppearancePlaygroundScreenState();
}

class _AppearancePlaygroundScreenState
    extends State<AppearancePlaygroundScreen> {
  final _controller = PaymentElementController();
  PaymentConfig? _config;
  PaymentIntent? _intent;
  String? _error;
  var _ready = false;
  String? _pushedAppearance;
  var _request = 0;
  var _appearanceGen = 0;
  var _applyingBrand = false;
  late final TextEditingController _brandController;

  @override
  void initState() {
    super.initState();
    _brandController = TextEditingController(text: brandHex(widget.appearance));
    unawaited(_loadOrder());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _config ??= _previewConfiguration(_resolvedAppearance());
    _pushAppearance();
  }

  @override
  void didUpdateWidget(covariant AppearancePlaygroundScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    final next = brandHex(widget.appearance);
    if (normalizeDemoHex(_brandController.text) != normalizeDemoHex(next)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (normalizeDemoHex(_brandController.text) == normalizeDemoHex(next)) {
          return;
        }
        _applyingBrand = true;
        _brandController.value = TextEditingValue(
          text: next,
          selection: TextSelection.collapsed(offset: next.length),
        );
        _applyingBrand = false;
      });
    }
    _pushAppearance();
  }

  @override
  void dispose() {
    _request++;
    _appearanceGen++;
    _brandController.dispose();
    super.dispose();
  }

  Appearance _resolvedAppearance() {
    final scheme = widget.colorScheme == ColorSchemePreference.automatic
        ? exampleColorScheme(context.exampleDark)
        : widget.colorScheme;
    return styledPlaygroundAppearance(
      appearance: widget.appearance,
      fontFamily: widget.fontFamily,
      colorScheme: scheme,
    );
  }

  PaymentConfig _previewConfiguration(Appearance appearance) {
    return PaymentConfig(
      publicKey: widget.secrets.publicKey,
      paymentMethods: const PaymentMethodsConfig(
        applePay: ApplePayConfig(enabled: false),
        googlePay: GooglePayConfig(enabled: false),
      ),
      card: const CardConfig(savedCards: SavedCardsConfig(enabled: false)),
      options: OptionsConfig(locale: 'en-US', appearance: appearance),
    );
  }

  Future<void> _loadOrder() async {
    final request = ++_request;
    try {
      final next = await DemoCheckoutBackend(
        widget.secrets,
      ).createPaymentIntent();
      if (!mounted || request != _request) return;
      setState(() => _intent = next);
    } catch (error) {
      if (!mounted || request != _request) return;
      setState(() {
        _error = error is StateError ? error.message : error.toString();
      });
    }
  }

  void _pushAppearance() {
    final appearance = _resolvedAppearance();
    final encoded = jsonEncode(appearance.toJson());
    if (encoded == _pushedAppearance) return;
    final generation = ++_appearanceGen;
    unawaited(_sendAppearance(appearance, encoded, generation));
  }

  Future<void> _sendAppearance(
    Appearance appearance,
    String encoded,
    int generation,
  ) async {
    try {
      await _controller.updateAppearance(appearance);
      if (!mounted || generation != _appearanceGen) return;
      _pushedAppearance = encoded;
    } catch (error) {
      if (!mounted || generation != _appearanceGen || isNotInitialized(error)) {
        return;
      }
      setState(() => _error = error.toString());
    }
  }

  void _onBrand(String raw) {
    if (_applyingBrand) return;
    final cleaned = raw.replaceAll(RegExp(r'[^0-9A-Fa-f#]'), '');
    final nextText = cleaned.length > 9 ? cleaned.substring(0, 9) : cleaned;
    if (nextText != raw) {
      _applyingBrand = true;
      _brandController.value = TextEditingValue(
        text: nextText,
        selection: TextSelection.collapsed(offset: nextText.length),
      );
      _applyingBrand = false;
    }
    setState(() {});
    final next = withBrand(widget.appearance, nextText);
    if (!identical(next, widget.appearance)) {
      widget.onChangeAppearance(next);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.exampleColors;
    final intent = _intent;
    final config = _config;
    final fontOptions = playgroundFontFamilyOptions();
    final font = playgroundOption(fontOptions, widget.fontFamily);
    final corners = cornerChoiceOf(widget.appearance);
    final brandColor = colorFromDemoHex(
      _brandController.text,
      fallback: colors.card,
    );

    return Scaffold(
      backgroundColor: colors.bg,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: Column(
          children: [
            ExampleTopBar(
              title: 'Appearance',
              onBack: widget.onBack,
              actions: TextButton(
                onPressed: widget.onBack,
                child: Text(
                  'Done',
                  style: TextStyle(
                    color: colors.accent,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(0, 8, 0, 32),
                children: [
                  _SectionTitle('Presets'),
                  PlaygroundPresetSwatches(
                    selectedId: widget.selectedPresetId,
                    onSelect: widget.onSelectPreset,
                  ),
                  const SizedBox(height: 16),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: _BrandField(
                      controller: _brandController,
                      swatch: normalizeDemoHex(_brandController.text) == null
                          ? colors.card
                          : brandColor,
                      onChanged: _onBrand,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: _LabeledBlock(
                      label: 'Corners',
                      child: ExampleSegmentedRow<CornerChoice>(
                        options: playgroundCornerOptions,
                        value: corners,
                        onChanged: (value) => widget.onChangeAppearance(
                          withCorners(widget.appearance, value),
                        ),
                      ),
                    ),
                  ),
                  ExampleSwitchRow(
                    title: 'Pill buttons',
                    subtitle: '',
                    value: widget.appearance.shape?.pillButtons ?? true,
                    onChanged: (value) => widget.onChangeAppearance(
                      withPillButtons(widget.appearance, value),
                    ),
                  ),
                  ExampleOptionRow<String>(
                    title: 'Font',
                    options: fontOptions,
                    value: font,
                    onChanged: (option) => widget.onChangeFont(option.value),
                  ),
                  const SizedBox(height: 8),
                  _SectionTitle('Preview'),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: _preview(intent, config),
                  ),
                  if (_error != null && intent != null) ...[
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: ExampleStatusChip(
                        text: _error!,
                        kind: ExampleStatusKind.error,
                      ),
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

  Widget _preview(PaymentIntent? intent, PaymentConfig? config) {
    if (_error != null && intent == null) {
      return ExampleStatusChip(text: _error!, kind: ExampleStatusKind.error);
    }
    if (intent == null || config == null) {
      return const ExampleLoader(message: 'Preparing checkout…');
    }
    return MerchantReadyGate(
      ready: _ready,
      message: 'Preparing checkout…',
      child: PaymentElement(
        controller: _controller,
        configuration: config,
        intent: intent,
        onEvent: (event) {
          if (!isNativeBoundElementEvent(event)) return;
          if (!mounted) return;
          setState(() => _ready = true);
          _pushAppearance();
        },
        onResult: (result) {
          final bindError = bindFailureMessage(result);
          if (bindError == null || !mounted) return;
          setState(() {
            _error = bindError;
            _ready = true;
          });
        },
      ),
    );
  }
}

class PlaygroundPresetSwatches extends StatelessWidget {
  const PlaygroundPresetSwatches({
    required this.selectedId,
    required this.onSelect,
    super.key,
  });

  final String? selectedId;
  final ValueChanged<AppearancePreset> onSelect;

  @override
  Widget build(BuildContext context) {
    final colors = context.exampleColors;
    return SizedBox(
      height: 84,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        // Room for the selection stroke, which is centered on the disc edge.
        padding: const EdgeInsets.fromLTRB(20, 2, 20, 0),
        itemCount: appearancePresets.length,
        separatorBuilder: (context, index) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final preset = appearancePresets[index];
          final selected = selectedId == preset.id;
          final brand =
              themeColorLight(preset.appearance.brandColor) ?? '#7C4DFF';
          final background = themeColorLight(preset.appearance.backgroundColor);
          final field = background == null
              ? mixOverWhite(brand, 0.18)
              : colorFromDemoHex(background);
          final ringWidth = selected ? 2.5 : 1.0;
          return InkWell(
            onTap: () => onSelect(preset),
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              width: 76,
              child: Column(
                children: [
                  SizedBox(
                    width: 36,
                    height: 36,
                    child: Stack(
                      clipBehavior: Clip.none,
                      alignment: Alignment.center,
                      children: [
                        ClipOval(
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Positioned.fill(child: ColoredBox(color: field)),
                              Transform.translate(
                                offset: const Offset(8, 9),
                                child: Container(
                                  width: 27,
                                  height: 27,
                                  decoration: BoxDecoration(
                                    color: colorFromDemoHex(brand),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Positioned(
                          left: -ringWidth / 2,
                          top: -ringWidth / 2,
                          width: 36 + ringWidth,
                          height: 36 + ringWidth,
                          child: IgnorePointer(
                            child: CustomPaint(
                              painter: _PresetSwatchRingPainter(
                                color: selected
                                    ? ExampleColors.purple
                                    : colors.hairline,
                                strokeWidth: ringWidth,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    preset.label,
                    maxLines: 2,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: colors.text,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Stroke centered on the 36pt disc. The canvas is one stroke wider than the
/// disc so the outer half of the ring is not clipped.
class _PresetSwatchRingPainter extends CustomPainter {
  const _PresetSwatchRingPainter({
    required this.color,
    required this.strokeWidth,
  });

  final Color color;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..isAntiAlias = true;
    canvas.drawCircle(size.center(Offset.zero), 18, paint);
  }

  @override
  bool shouldRepaint(covariant _PresetSwatchRingPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.strokeWidth != strokeWidth;
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
      child: Text(
        text,
        style: TextStyle(
          color: context.exampleColors.text,
          fontSize: 17,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _LabeledBlock extends StatelessWidget {
  const _LabeledBlock({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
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
        child,
      ],
    );
  }
}

class _BrandField extends StatelessWidget {
  const _BrandField({
    required this.controller,
    required this.swatch,
    required this.onChanged,
  });

  final TextEditingController controller;
  final Color swatch;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.exampleColors;
    return Row(
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: swatch,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: colors.hairline),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Brand',
                style: TextStyle(
                  color: colors.muted,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.4,
                ),
              ),
              TextField(
                controller: controller,
                onChanged: onChanged,
                autocorrect: false,
                textCapitalization: TextCapitalization.characters,
                style: TextStyle(
                  color: colors.text,
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
                decoration: InputDecoration(
                  isDense: true,
                  hintText: '#RRGGBB',
                  hintStyle: TextStyle(color: colors.muted),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
