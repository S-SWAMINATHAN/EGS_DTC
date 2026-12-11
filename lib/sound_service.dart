import 'dart:async';
import 'dart:math' as math;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

enum SoundKind { success, coin, cash, click, delete, alert }

/// Original, synthesized sound effects (no audio files, no licensing issues).
/// Each sound is generated once in memory as a tiny WAV and played through
/// the normal media volume, so device volume is respected. Playback is
/// fire-and-forget: it never delays saving or the UI.
class SoundService extends ChangeNotifier {
  SoundService._();
  static final SoundService instance = SoundService._();

  static const int _rate = 22050;
  bool _enabled = true;
  bool get enabled => _enabled;

  Database? _db;
  final Map<SoundKind, Uint8List> _wav = {};
  final Map<SoundKind, AudioPlayer> _players = {};
  DateTime _lastClick = DateTime.fromMillisecondsSinceEpoch(0);

  static const Map<SoundKind, double> _volume = {
    SoundKind.success: .6,
    SoundKind.coin: .55,
    SoundKind.cash: .5,
    SoundKind.click: .3,
    SoundKind.delete: .5,
    SoundKind.alert: .55,
  };

  /// Loads the saved ON/OFF choice (default ON). Never throws.
  Future<void> load() async {
    try {
      final dir = await getDatabasesPath();
      final db = await openDatabase(
        p.join(dir, 'expenseflow_settings.db'),
        version: 1,
        onCreate: (db, _) => db.execute(
          'CREATE TABLE settings(key TEXT PRIMARY KEY, value TEXT NOT NULL)',
        ),
      );
      _db = db;
      final rows = await db.query(
        'settings',
        where: 'key = ?',
        whereArgs: ['sound_enabled'],
      );
      if (rows.isNotEmpty) _enabled = rows.first['value'] == '1';
      notifyListeners();
    } catch (e) {
      debugPrint('SoundService.load failed: $e');
    }
    try {
      // Let short effects mix with the user's music instead of pausing it.
      unawaited(
        AudioPlayer.global
            .setAudioContext(
              AudioContextConfig(
                focus: AudioContextConfigFocus.mixWithOthers,
              ).build(),
            )
            .catchError((_) {}),
      );
    } catch (_) {}
  }

  Future<void> setEnabled(bool value) async {
    _enabled = value;
    notifyListeners();
    try {
      await _db?.insert('settings', {
        'key': 'sound_enabled',
        'value': value ? '1' : '0',
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    } catch (e) {
      debugPrint('SoundService.setEnabled failed: $e');
    }
    if (value) play(SoundKind.click);
  }

  void play(SoundKind kind) {
    if (!_enabled) return;
    if (kind == SoundKind.click) {
      final now = DateTime.now();
      if (now.difference(_lastClick).inMilliseconds < 120) return;
      _lastClick = now;
    }
    unawaited(_play(kind));
  }

  Future<void> _play(SoundKind kind) async {
    try {
      final bytes = _wav[kind] ??= _synth(kind);
      final player = _players[kind] ??= AudioPlayer();
      await player.stop();
      await player.play(BytesSource(bytes), volume: _volume[kind] ?? .5);
    } catch (e) {
      debugPrint('Sound failed: $e');
    }
  }

  // ---------------------------------------------------------------- synth

  Uint8List _synth(SoundKind kind) {
    final double dur;
    switch (kind) {
      case SoundKind.success:
        dur = .8;
      case SoundKind.coin:
        dur = 1.1;
      case SoundKind.cash:
        dur = .55;
      case SoundKind.click:
        dur = .06;
      case SoundKind.delete:
        dur = .4;
      case SoundKind.alert:
        dur = .55;
    }
    final n = (dur * _rate).round();
    final b = Float64List(n);

    void tone(
      double at,
      double freq,
      double amp,
      double decay, {
      bool metal = false,
    }) {
      final start = (at * _rate).round();
      final partials = metal ? const [1.0, 2.76, 5.4] : const [1.0, 2.0];
      final weights = metal ? const [1.0, .45, .2] : const [1.0, .22];
      for (var i = start; i < n; i++) {
        final t = (i - start) / _rate;
        final env = math.exp(-decay * t) * math.min(1.0, t * 400);
        if (env < .0008) break;
        var s = 0.0;
        for (var k = 0; k < partials.length; k++) {
          s += weights[k] * math.sin(2 * math.pi * freq * partials[k] * t);
        }
        b[i] += amp * env * s;
      }
    }

    void swish(double at, double len, double amp) {
      final rng = math.Random(7);
      final start = (at * _rate).round();
      final count = (len * _rate).round();
      var lp = 0.0;
      for (var i = 0; i < count && start + i < n; i++) {
        final x = i / count;
        final a = .06 + .45 * x;
        lp += a * ((rng.nextDouble() * 2 - 1) - lp);
        final env = math.pow(math.sin(math.pi * x), 2).toDouble();
        b[start + i] += amp * env * lp * 3;
      }
    }

    switch (kind) {
      case SoundKind.success:
        tone(0, 523.25, .5, 5);
        tone(.09, 659.25, .5, 5);
        tone(.18, 783.99, .55, 4.5);
      case SoundKind.coin:
        const times = [0.0, .16, .30, .42, .52];
        const freqs = [1760.0, 2093.0, 1976.0, 2349.0, 2637.0];
        for (var i = 0; i < times.length; i++) {
          tone(times[i], freqs[i], .42 - i * .04, 11, metal: true);
        }
      case SoundKind.cash:
        swish(0, .38, .5);
        swish(.12, .3, .3);
        tone(.02, 220, .12, 30);
      case SoundKind.click:
        tone(0, 1300, .35, 90);
      case SoundKind.delete:
        tone(0, 392, .45, 9);
        tone(.12, 261.63, .45, 9);
      case SoundKind.alert:
        tone(0, 880, .4, 7);
        tone(.17, 698.46, .4, 7);
    }

    var peak = 0.0;
    for (final v in b) {
      if (v.abs() > peak) peak = v.abs();
    }
    final gain = peak > .8 ? .8 / peak : 1.0;
    final fade = (.006 * _rate).round();
    for (var i = 0; i < fade && i < n; i++) {
      b[n - 1 - i] *= i / fade;
    }

    final data = ByteData(44 + n * 2);
    void tag(int o, String s) {
      for (var i = 0; i < s.length; i++) {
        data.setUint8(o + i, s.codeUnitAt(i));
      }
    }

    tag(0, 'RIFF');
    data.setUint32(4, 36 + n * 2, Endian.little);
    tag(8, 'WAVE');
    tag(12, 'fmt ');
    data.setUint32(16, 16, Endian.little);
    data.setUint16(20, 1, Endian.little);
    data.setUint16(22, 1, Endian.little);
    data.setUint32(24, _rate, Endian.little);
    data.setUint32(28, _rate * 2, Endian.little);
    data.setUint16(32, 2, Endian.little);
    data.setUint16(34, 16, Endian.little);
    tag(36, 'data');
    data.setUint32(40, n * 2, Endian.little);
    for (var i = 0; i < n; i++) {
      final v = (b[i] * gain * 32767).round().clamp(-32768, 32767).toInt();
      data.setInt16(44 + i * 2, v, Endian.little);
    }
    return data.buffer.asUint8List();
  }
}