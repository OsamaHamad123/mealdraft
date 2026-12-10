import 'package:material_ui/material_ui.dart';

/// Colours that Material's scheme has no name for. The look comes from
/// enamel plates: white body, cobalt rim, one egg-yolk accent.
@immutable
class EnamelColors extends ThemeExtension<EnamelColors> {
  const new({
    required this.plate,
    required this.rim,
    required this.well,
    required this.yolk,
    required this.onYolk,
  });

  static const light = EnamelColors(
    plate: Color(0xFFFFFFFF),
    rim: Color(0xFF1B3FA0),
    well: Color(0xFFDCE4F0),
    yolk: Color(0xFFF7BC33),
    onYolk: Color(0xFF14203D),
  );

  static const dark = EnamelColors(
    plate: Color(0xFF1B2A5C),
    rim: Color(0xFFDCE6FF),
    well: Color(0xFF2E4180),
    yolk: Color(0xFFFFC94A),
    onYolk: Color(0xFF14203D),
  );

  final Color plate;
  final Color rim;
  final Color well;
  final Color yolk;
  final Color onYolk;

  static EnamelColors of(BuildContext context) =>
      Theme.of(context).extension<EnamelColors>()!;

  @override
  EnamelColors copyWith({
    Color? plate,
    Color? rim,
    Color? well,
    Color? yolk,
    Color? onYolk,
  }) {
    return EnamelColors(
      plate: plate ?? this.plate,
      rim: rim ?? this.rim,
      well: well ?? this.well,
      yolk: yolk ?? this.yolk,
      onYolk: onYolk ?? this.onYolk,
    );
  }

  @override
  EnamelColors lerp(EnamelColors? other, double t) {
    if (other == null) return this;
    return EnamelColors(
      plate: Color.lerp(plate, other.plate, t)!,
      rim: Color.lerp(rim, other.rim, t)!,
      well: Color.lerp(well, other.well, t)!,
      yolk: Color.lerp(yolk, other.yolk, t)!,
      onYolk: Color.lerp(onYolk, other.onYolk, t)!,
    );
  }
}
