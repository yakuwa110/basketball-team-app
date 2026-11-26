import 'package:flutter/material.dart';

/// デザインシステム「Court-Side Clarity」カラー定数定義
class AppColors {
  AppColors._();

  // Brand Colors
  static const Color primaryNavy = Color(0xFF1A365D); // Deep Navy
  static const Color secondaryBlue = Color(0xFF2C5282); // Steel Blue
  static const Color accentOrange = Color(0xFFEA580C); // Court Orange

  // Surface & Court Colors
  static const Color surfaceLight = Color(0xFFF8FAFC);
  static const Color cardLight = Color(0xFFFFFFFF);
  static const Color surfaceDark = Color(0xFF0F172A); // オフィシャル計測画面用ダーク背景
  static const Color cardDark = Color(0xFF1E293B);
  static const Color courtWood = Color(0xFFD9A066); // 作戦板木目コート色
  static const Color courtLine = Color(0xFFFFFFFF);

  // Text Colors
  static const Color textDark = Color(0xFF1F2937);
  static const Color textMuted = Color(0xFF6B7280);
  static const Color textOnDark = Color(0xFFF8FAFC);

  // Semantic Colors
  static const Color success = Color(0xFF16A34A); // 同期完了・正常
  static const Color warning = Color(0xFFD97706); // ファウル4つ警告・容量80%注意
  static const Color danger = Color(0xFFDC2626);  // 5ファウル退場・200MB超過・強制停止
  static const Color offline = Color(0xFF475569); // オフラインバナー
  static const Color border = Color(0xFFE2E8F0);
}
