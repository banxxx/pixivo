import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

/// Shared dimensions are semantic roles; image-specific sizes stay in features.
class AppLayout extends ThemeExtension<AppLayout> {
  const AppLayout({
    this.pageInset = 16,
    this.panelInset = 20,
    this.gap = 8,
    this.panelRadius = 16,
    this.imageRadius = 8,
    this.modalRadius = 22,
    this.buttonRadius = 16,
    this.controlHeight = 48,
  }) : assert(controlHeight >= 48);

  final double pageInset, panelInset, gap;
  final double panelRadius, imageRadius, modalRadius, buttonRadius;
  final double controlHeight;

  static AppLayout of(BuildContext context) =>
      Theme.of(context).extension<AppLayout>() ?? const AppLayout();

  @override
  AppLayout copyWith({
    double? pageInset,
    double? panelInset,
    double? gap,
    double? panelRadius,
    double? imageRadius,
    double? modalRadius,
    double? buttonRadius,
    double? controlHeight,
  }) => AppLayout(
    pageInset: pageInset ?? this.pageInset,
    panelInset: panelInset ?? this.panelInset,
    gap: gap ?? this.gap,
    panelRadius: panelRadius ?? this.panelRadius,
    imageRadius: imageRadius ?? this.imageRadius,
    modalRadius: modalRadius ?? this.modalRadius,
    buttonRadius: buttonRadius ?? this.buttonRadius,
    controlHeight: controlHeight ?? this.controlHeight,
  );

  @override
  AppLayout lerp(covariant AppLayout? other, double t) {
    if (other == null) return this;
    return AppLayout(
      pageInset: lerpDouble(pageInset, other.pageInset, t)!,
      panelInset: lerpDouble(panelInset, other.panelInset, t)!,
      gap: lerpDouble(gap, other.gap, t)!,
      panelRadius: lerpDouble(panelRadius, other.panelRadius, t)!,
      imageRadius: lerpDouble(imageRadius, other.imageRadius, t)!,
      modalRadius: lerpDouble(modalRadius, other.modalRadius, t)!,
      buttonRadius: lerpDouble(buttonRadius, other.buttonRadius, t)!,
      controlHeight: lerpDouble(controlHeight, other.controlHeight, t)!,
    );
  }
}
