import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/app_settings_model.dart';
import '../../../data/repositories/settings_repository.dart';

class SettingsController extends ChangeNotifier {
  final SettingsRepository _repository;

  AppSettingsModel _settings = const AppSettingsModel();
  Color? _dynamicSeedColor;
  bool _loaded = false;

  SettingsController(this._repository);

  AppSettingsModel get settings => _settings;
  Color? get dynamicSeedColor =>
      _settings.useDynamicColor ? _dynamicSeedColor : null;
  bool get loaded => _loaded;

  /// Returns null when 'system' so MaterialApp follows Android OS language.
  Locale? get resolvedLocale => switch (_settings.locale) {
        'id' => const Locale('id', 'ID'),
        'en' => const Locale('en', 'US'),
        _ => null,
      };

  Future<void> setLanguage(String code) async {
    final normalized = (code == 'id' || code == 'en') ? code : 'system';
    await _repository.setSetting('locale', normalized);
    _settings = _settings.copyWith(locale: normalized);
    notifyListeners();
  }

  Future<void> load() async {
    _settings = await _repository.load();
    _dynamicSeedColor = await DynamicColorService.getAndroidDynamicSeedColor();
    _loaded = true;
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    final value = switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
    await _repository.setSetting('theme_mode', value);
    _settings = _settings.copyWith(themeMode: mode);
    notifyListeners();
  }

  Future<void> setUseDynamicColor(bool enabled) async {
    await _repository.setSetting('use_dynamic_color', enabled ? 'true' : 'false');
    _settings = _settings.copyWith(useDynamicColor: enabled);
    notifyListeners();
  }

  Future<void> setAutoSync(bool enabled) async {
    await _repository.setSetting('auto_sync', enabled ? 'true' : 'false');
    _settings = _settings.copyWith(autoSync: enabled);
    notifyListeners();
  }

  Future<void> refresh() async {
    _settings = await _repository.load();
    notifyListeners();
  }
}
