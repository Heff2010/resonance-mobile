// Resonance colours. These match the web player's themes and accents so the
// phone app and the browser look like the same product.
//
// (The file keeps its old name so the rest of the Finamp-based code finds it.)
import 'package:flutter/material.dart';

/// Kept for the few widgets that need a fixed "highlight" colour (lyrics,
/// output switcher). Points at our default accent now.
const jellyfinBlueColor = Color(0xFFF59E45);
const jellyfinPurpleColor = Color(0xFFC77DFF);

/// One of the accent colours offered in Settings.
class ResonanceAccent {
  const ResonanceAccent(this.id, this.name, this.color, this.ink);

  final String id;
  final String name;

  /// The accent itself, used for buttons, icons and highlights.
  final Color color;

  /// Text colour that reads well on top of [color].
  final Color ink;
}

const resonanceAccents = <ResonanceAccent>[
  ResonanceAccent("amber", "Amber", Color(0xFFF59E45), Color(0xFF1D1105)),
  ResonanceAccent("ember", "Ember", Color(0xFFFF5A4E), Color(0xFF1F0503)),
  ResonanceAccent("rose", "Rose", Color(0xFFF7466A), Color(0xFF1F040A)),
  ResonanceAccent("orchid", "Orchid", Color(0xFFC77DFF), Color(0xFF1A0B26)),
  ResonanceAccent("indigo", "Indigo", Color(0xFF7C83FF), Color(0xFF0C0D2B)),
  ResonanceAccent("sky", "Sky", Color(0xFF3D9BF5), Color(0xFF04131F)),
  ResonanceAccent("teal", "Teal", Color(0xFF48B9C7), Color(0xFF06191C)),
  ResonanceAccent("mint", "Mint", Color(0xFF35BF7C), Color(0xFF04190E)),
  ResonanceAccent("lime", "Lime", Color(0xFFA3D143), Color(0xFF141C03)),
  ResonanceAccent("graphite", "Graphite", Color(0xFF9A9AA4), Color(0xFF111114)),
];

const defaultAccent = Color(0xFFF59E45);

/// Drift's own colour, as in the web player.
const driftColor = Color(0xFF4FBFCB);

/// The named accent for [color], if it is one of ours.
ResonanceAccent? accentFor(Color? color) {
  final value = (color ?? defaultAccent).toARGB32();
  for (final accent in resonanceAccents) {
    if (accent.color.toARGB32() == value) return accent;
  }
  return null;
}

Color _inkFor(Color accent) {
  final known = accentFor(accent);
  if (known != null) return known.ink;
  return accent.computeLuminance() > 0.35 ? const Color(0xFF111114) : Colors.white;
}

Color _mix(Color a, Color b, double amountOfA) => Color.lerp(b, a, amountOfA)!;

class _Palette {
  const _Palette({
    required this.bg,
    required this.bg2,
    required this.bg3,
    required this.hover,
    required this.text,
    required this.muted,
    required this.faint,
  });

  final Color bg;
  final Color bg2;
  final Color bg3;
  final Color hover;
  final Color text;
  final Color muted;
  final Color faint;
}

const _dark = _Palette(
  bg: Color(0xFF161618),
  bg2: Color(0xFF1F1F22),
  bg3: Color(0xFF2A2A2E),
  hover: Color(0xFF333338),
  text: Color(0xFFF2F2F4),
  muted: Color(0xFFA3A3AB),
  faint: Color(0xFF6F6F78),
);

const _black = _Palette(
  bg: Color(0xFF000000),
  bg2: Color(0xFF111113),
  bg3: Color(0xFF1C1C1F),
  hover: Color(0xFF26262A),
  text: Color(0xFFF2F2F4),
  muted: Color(0xFFA3A3AB),
  faint: Color(0xFF6F6F78),
);

const _light = _Palette(
  bg: Color(0xFFF6F6F8),
  bg2: Color(0xFFFFFFFF),
  bg3: Color(0xFFEBEBEF),
  hover: Color(0xFFE0E0E6),
  text: Color(0xFF1B1B1F),
  muted: Color(0xFF5D5D66),
  faint: Color(0xFF8E8E98),
);

/// Builds the app's colours from an accent ([color], or amber when null),
/// light or dark, and whether the dark theme should use a pure black
/// background.
ColorScheme getColorScheme(Color? color, Brightness brightness, bool amoledTheme) {
  final accent = color ?? defaultAccent;
  final isLight = brightness == Brightness.light;
  final p = isLight ? _light : (amoledTheme ? _black : _dark);

  // In light mode the accent is darkened for text and icons, as on the web.
  final accentFg = isLight ? _mix(accent, Colors.black, 0.70) : accent;
  final onAccent = isLight ? Colors.white : _inkFor(accent);

  final seeded = ColorScheme.fromSeed(
    seedColor: accent,
    brightness: brightness,
    dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
  );

  final accentSoft = _mix(accent, p.bg2, isLight ? 0.18 : 0.22);

  return seeded.copyWith(
    primary: accentFg,
    onPrimary: onAccent,
    primaryContainer: accentSoft,
    onPrimaryContainer: isLight ? _mix(accent, Colors.black, 0.45) : _mix(accent, Colors.white, 0.75),
    secondary: isLight ? _mix(accent, Colors.black, 0.55) : _mix(accent, Colors.white, 0.80),
    onSecondary: onAccent,
    secondaryContainer: p.bg3,
    onSecondaryContainer: p.text,
    tertiary: isLight ? _mix(driftColor, Colors.black, 0.70) : driftColor,
    onTertiary: isLight ? Colors.white : const Color(0xFF06191C),
    surface: p.bg,
    onSurface: p.text,
    onSurfaceVariant: p.muted,
    surfaceDim: p.bg,
    surfaceBright: p.bg3,
    surfaceContainerLowest: p.bg,
    surfaceContainerLow: isLight ? p.bg2 : _mix(p.bg2, p.bg, 0.5),
    surfaceContainer: p.bg2,
    surfaceContainerHigh: p.bg3,
    surfaceContainerHighest: p.hover,
    surfaceTint: Colors.transparent,
    outline: p.faint,
    outlineVariant: isLight ? p.hover : p.bg3,
    inverseSurface: p.text,
    onInverseSurface: p.bg,
    inversePrimary: isLight ? accent : _mix(accent, Colors.black, 0.70),
  );
}

extension WarningColorScheme on ColorScheme {
  bool get _isLightMode => brightness == Brightness.light;

  Color get warning => _isLightMode ? const Color(0xFFE4572E) : Color(0xFFFFC759);
}

/// Default schemes (amber accent), for code that needs a fixed scheme.
final lightColorScheme = getColorScheme(null, Brightness.light, false);
final darkColorScheme = getColorScheme(null, Brightness.dark, false);
