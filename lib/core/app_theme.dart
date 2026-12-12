import 'package:flutter/cupertino.dart';

abstract final class AppTheme {
  static const Color navy = Color(0xFF0E1B3A);
  static const Color navyMuted = Color(0xFF475569);
  static const Color electricBlue = Color(0xFF1668F3);
  static const Color electricBlueLight = Color(0xFF3B8BFF);
  static const Color electricBlueDark = Color(0xFF0D4ED1);
  static const Color skySurface = Color(0xFFF3F7FF);
  static const Color skyBorder = Color(0xFFDCE7FE);
  static const Color smileGreen = Color(0xFF34C759);
  static const Color smileHudGreen = Color(0xFF50C878);
  static const Color searchingOrange = Color(0xFFFF9500);
  static const Color rejectedRed = Color(0xFFFF3B30);
  static const Color cameraDark = Color(0xFF090D16);

  static const CupertinoThemeData cupertinoTheme = CupertinoThemeData(
    brightness: Brightness.light,
    primaryColor: electricBlue,
    primaryContrastingColor: CupertinoColors.white,
    scaffoldBackgroundColor: CupertinoColors.white,
    barBackgroundColor: Color(0xF5FFFFFF),
    textTheme: CupertinoTextThemeData(
      primaryColor: navy,
      textStyle: TextStyle(
        color: navy,
        fontSize: 15,
        letterSpacing: -0.2,
      ),
      navTitleTextStyle: TextStyle(
        color: navy,
        fontSize: 18,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
      ),
    ),
  );
}
