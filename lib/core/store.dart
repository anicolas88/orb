import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'palette.dart';

/// Lo poco que hay que recordar entre partidas.
class Store extends ChangeNotifier {
  Store._();

  static final Store instance = Store._();

  static const _kBest = 'best_score';
  static const _kLevel = 'best_level';
  static const _kPalette = 'palette_id';
  static const _kSound = 'sound_on';

  late SharedPreferences _prefs;

  int best = 0;
  int bestLevel = 1;
  bool soundOn = true;
  String paletteId = Palette.all.first.id;

  Palette get palette => Palette.byId(paletteId);

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    best = _prefs.getInt(_kBest) ?? 0;
    bestLevel = _prefs.getInt(_kLevel) ?? 1;
    soundOn = _prefs.getBool(_kSound) ?? true;
    paletteId = _prefs.getString(_kPalette) ?? Palette.all.first.id;
    notifyListeners();
  }

  /// Cierra una partida. Devuelve `true` si fue record.
  Future<bool> finishRun({required int score, required int level}) async {
    final isRecord = score > best;
    if (isRecord) best = score;
    if (level > bestLevel) bestLevel = level;
    await _prefs.setInt(_kBest, best);
    await _prefs.setInt(_kLevel, bestLevel);
    notifyListeners();
    return isRecord;
  }

  Future<void> selectPalette(Palette p) async {
    paletteId = p.id;
    await _prefs.setString(_kPalette, paletteId);
    notifyListeners();
  }

  Future<void> toggleSound() async {
    soundOn = !soundOn;
    await _prefs.setBool(_kSound, soundOn);
    notifyListeners();
  }
}
