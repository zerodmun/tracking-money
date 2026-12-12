import 'package:flutter/material.dart';

class AppSettingsModel {
  final ThemeMode themeMode;
  final bool useDynamicColor;
  final String currency;
  final String locale; // 'system' | 'id' | 'en'
  final bool autoSync;
  final int? lastSyncAt;

  const AppSettingsModel({
    this.themeMode = ThemeMode.system,
    this.useDynamicColor = true,
    this.currency = 'IDR',
    this.locale = 'system',
    this.autoSync = true,
    this.lastSyncAt,
  });

  AppSettingsModel copyWith({
    ThemeMode? themeMode,
    bool? useDynamicColor,
    String? currency,
    String? locale,
    bool? autoSync,
    int? lastSyncAt,
  }) {
    return AppSettingsModel(
      themeMode: themeMode ?? this.themeMode,
      useDynamicColor: useDynamicColor ?? this.useDynamicColor,
      currency: currency ?? this.currency,
      locale: locale ?? this.locale,
      autoSync: autoSync ?? this.autoSync,
      lastSyncAt: lastSyncAt ?? this.lastSyncAt,
    );
  }

  static ThemeMode parseThemeMode(String? raw) {
    switch (raw) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }
}
