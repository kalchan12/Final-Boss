import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:final_boss/features/game_lock/data/game_lock_channel.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Stores the Parent PIN ONLY on-device as salted SHA-256 (SECURITY.md section 9).
/// Kept in Android GameLockStore so student sign-out does not clear it, with a
/// SharedPreferences fallback for tests or non-Android runs.
class ParentPinStore {
  const ParentPinStore({required this.bridge});

  final GameLockBridge bridge;

  static const String _prefsHashKey = 'parent_pin_hash_v1';
  static const String _prefsSaltKey = 'parent_pin_salt_v1';
  static final RegExp validPinPattern = RegExp(r'^\d{4,8}$');

  Future<bool> hasPin() async {
    final rec = await _readRecord();
    return rec.hash != null && rec.salt != null;
  }

  Future<bool> setPin(String pin) async {
    final trimmed = pin.trim();
    if (!validPinPattern.hasMatch(trimmed)) return false;

    final saltBytes = List<int>.generate(
      16,
      (_) => Random.secure().nextInt(256),
    );
    final saltHex = _toHex(saltBytes);
    final hashHex = _hashPin(trimmed, saltHex);

    await bridge.setParentPinRecord(hash: hashHex, salt: saltHex);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefsHashKey, hashHex);
      await prefs.setString(_prefsSaltKey, saltHex);
    } catch (_) {}
    return true;
  }

  Future<bool> verifyPin(String pin) async {
    final trimmed = pin.trim();
    if (trimmed.isEmpty) return false;
    final rec = await _readRecord();
    final savedHash = rec.hash;
    final savedSalt = rec.salt;
    if (savedHash == null || savedSalt == null) return false;

    final candidate = _hashPin(trimmed, savedSalt);
    return _constantTimeEquals(savedHash, candidate);
  }

  Future<void> clearPin() async {
    await bridge.setParentPinRecord(hash: null, salt: null);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_prefsHashKey);
      await prefs.remove(_prefsSaltKey);
    } catch (_) {}
  }

  Future<({String? hash, String? salt})> _readRecord() async {
    final nativeRec = await bridge.getParentPinRecord();
    if (nativeRec.hash != null && nativeRec.salt != null) {
      return nativeRec;
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      return (
        hash: prefs.getString(_prefsHashKey),
        salt: prefs.getString(_prefsSaltKey),
      );
    } catch (_) {
      return (hash: null, salt: null);
    }
  }

  static String _hashPin(String pin, String saltHex) {
    final bytes = utf8.encode('$saltHex:$pin');
    return sha256.convert(bytes).toString();
  }

  static String _toHex(List<int> bytes) {
    final buf = StringBuffer();
    for (final b in bytes) {
      buf.write(b.toRadixString(16).padLeft(2, '0'));
    }
    return buf.toString();
  }

  static bool _constantTimeEquals(String a, String b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diff == 0;
  }
}
