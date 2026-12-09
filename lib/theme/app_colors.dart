import 'package:flutter/widgets.dart';

/// All colours used in Santai Bites.
///
/// Values are taken from the storyboard annotations in the proposal
/// (Section 8.0, Figures 8–27). Change a colour here and it changes
/// everywhere in the app.
class AppColors {
  AppColors._();

  /// Primary orange: buttons, active tabs, prices, links (#E05A2B).
  static const primary = Color(0xFFE05A2B);

  /// Darker orange used for pressed/hover states (derived, not in storyboard).
  static const primaryDark = Color(0xFFB8461F);

  /// Dark brown: headings and important text (#5C230A).
  static const textDark = Color(0xFF5C230A);

  /// Muted brown: labels, secondary text (#7C6554).
  static const textMuted = Color(0xFF7C6554);

  /// Cream background used for notice boxes and header chips (#FDF8F3).
  static const cream = Color(0xFFFDF8F3);

  /// Page background (slightly warmer off-white).
  static const background = Color(0xFFFFFBF7);

  /// White content cards.
  static const surface = Color(0xFFFFFFFF);

  /// Card and input border (#E5E7EB).
  static const border = Color(0xFFE5E7EB);

  /// Warm border for notice boxes (derived).
  static const borderWarm = Color(0xFFF3DCCB);

  /// Success / available badge (#E6F4EA background, #1E7E34 text).
  static const successBg = Color(0xFFE6F4EA);
  static const success = Color(0xFF1E7E34);

  /// Reject / error (#FDF0ED background, #F8C8C0 border, #B84A3A text).
  static const dangerBg = Color(0xFFFDF0ED);
  static const dangerBorder = Color(0xFFF8C8C0);
  static const danger = Color(0xFFB84A3A);

  /// Warning / "New" badge (derived from cream + amber).
  static const warningBg = Color(0xFFFFF1DC);
  static const warning = Color(0xFF8A5300);

  /// Info badge (e.g. Preparing) – blue tint seen in Figure 10.
  static const infoBg = Color(0xFFE8F0FE);
  static const info = Color(0xFF1F4E9E);

  /// Purple badge (Out for delivery) – seen in Figure 10.
  static const purpleBg = Color(0xFFF1E8FD);
  static const purple = Color(0xFF6A3BB0);

  /// Neutral grey badge (hidden / cancelled).
  static const neutralBg = Color(0xFFF1F1F1);
  static const neutral = Color(0xFF555555);

  /// Timeline connecting line (#202020 in Figure 25).
  static const timelineLine = Color(0xFF202020);
}
