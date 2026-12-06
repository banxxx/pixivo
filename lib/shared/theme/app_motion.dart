import 'package:material_ui/material_ui.dart';

class AppMotion extends ThemeExtension<AppMotion> {
  const AppMotion({
    this.feedback = const Duration(milliseconds: 150),
    this.enter = const Duration(milliseconds: 300),
    this.exit = const Duration(milliseconds: 200),
    this.theme = const Duration(milliseconds: 200),
    this.curve = Curves.easeInOut,
  });

  final Duration feedback, enter, exit, theme;
  final Curve curve;

  static AppMotion of(BuildContext context) =>
      Theme.of(context).extension<AppMotion>() ?? const AppMotion();

  Duration resolve(BuildContext context, Duration duration) =>
      MediaQuery.disableAnimationsOf(context) ? Duration.zero : duration;

  AnimationStyle modalStyle(BuildContext context) => AnimationStyle(
    duration: resolve(context, enter),
    reverseDuration: resolve(context, exit),
    curve: curve,
    reverseCurve: curve,
  );

  @override
  AppMotion copyWith({
    Duration? feedback,
    Duration? enter,
    Duration? exit,
    Duration? theme,
    Curve? curve,
  }) => AppMotion(
    feedback: feedback ?? this.feedback,
    enter: enter ?? this.enter,
    exit: exit ?? this.exit,
    theme: theme ?? this.theme,
    curve: curve ?? this.curve,
  );

  @override
  AppMotion lerp(covariant AppMotion? other, double t) {
    if (other == null) return this;
    Duration mix(Duration a, Duration b) => Duration(
      microseconds:
          (a.inMicroseconds + (b.inMicroseconds - a.inMicroseconds) * t)
              .round(),
    );
    return AppMotion(
      feedback: mix(feedback, other.feedback),
      enter: mix(enter, other.enter),
      exit: mix(exit, other.exit),
      theme: mix(theme, other.theme),
      curve: t < .5 ? curve : other.curve,
    );
  }
}
