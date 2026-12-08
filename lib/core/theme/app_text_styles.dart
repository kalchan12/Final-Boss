import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:flutter/material.dart';

/// Typography scale from DESIGN.md using bundled Baloo2 and Nunito fonts.
class AppTextStyles {
  const AppTextStyles._();

  static const String headingFamily = 'Baloo2';
  static const String bodyFamily = 'Nunito';

  static const TextStyle display = TextStyle(
    fontFamily: headingFamily,
    fontSize: 32,
    fontWeight: FontWeight.w700,
    height: 1.15,
    color: AppColors.textHigh,
  );

  static const TextStyle title = TextStyle(
    fontFamily: headingFamily,
    fontSize: 22,
    fontWeight: FontWeight.w700,
    height: 1.2,
    color: AppColors.textHigh,
  );

  static const TextStyle subtitle = TextStyle(
    fontFamily: headingFamily,
    fontSize: 18,
    fontWeight: FontWeight.w600,
    height: 1.25,
    color: AppColors.textHigh,
  );

  static const TextStyle body = TextStyle(
    fontFamily: bodyFamily,
    fontSize: 16,
    fontWeight: FontWeight.w500,
    height: 1.4,
    color: AppColors.textHigh,
  );

  static const TextStyle caption = TextStyle(
    fontFamily: bodyFamily,
    fontSize: 13,
    fontWeight: FontWeight.w500,
    height: 1.35,
    color: AppColors.textMid,
  );

  static const TextStyle statNumber = TextStyle(
    fontFamily: headingFamily,
    fontSize: 20,
    fontWeight: FontWeight.w800,
    fontFeatures: [FontFeature.tabularFigures()],
    color: AppColors.textHigh,
  );
}
