import 'player_identity_service.dart';
import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

// ---------------------------------------------------------------------------
// Data Models
// ---------------------------------------------------------------------------

class PlayerProfile {
  final String id;
  final String name;
  final String colorHex;
  final String avatarKey;

  // Career Statistics
  int gamesPlayed;
  int gamesWon;
  int dhavamsRolled;
  int cutsMade;

  PlayerProfile({
    required this.id,
    required this.name,
    required this.colorHex,
    required this.avatarKey,
    this.gamesPlayed = 0,
    this.gamesWon = 0,
    this.dhavamsRolled = 0,
    this.cutsMade = 0,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'colorHex': colorHex,
        'avatarKey': avatarKey,
        'gamesPlayed': gamesPlayed,
        'gamesWon': gamesWon,
        'dhavamsRolled': dhavamsRolled,
        'cutsMade': cutsMade,
      };

  factory PlayerProfile.fromJson(Map<String, dynamic> json) => PlayerProfile(
        id: json['id'] as String,
        name: json['name'] as String,
        colorHex: json['colorHex'] as String,
        avatarKey: json['avatarKey'] as String,
        gamesPlayed: json['gamesPlayed'] as int? ?? 0,
        gamesWon: json['gamesWon'] as int? ?? 0,
        dhavamsRolled: json['dhavamsRolled'] as int? ?? 0,
        cutsMade: json['cutsMade'] as int? ?? 0,
      );
}

class FamilyGroup {
  final String id;
  final String name;
  final List<String> memberIds;

  FamilyGroup({
    required this.id,
    required this.name,
    required this.memberIds,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'memberIds': memberIds,
      };

  factory FamilyGroup.fromJson(Map<String, dynamic> json) => FamilyGroup(
        id: json['id'] as String,
        name: json['name'] as String,
        memberIds: List<String>.from(json['memberIds'] as List),
      );
}

class PlayerMatchStats {
  final int teamId;
  final int rollsCount;
  final int dhavamsRolled;
  final int pannirendusRolled;
  final int piecesCut;
  final int piecesFinished;

  PlayerMatchStats({
    required this.teamId,
    required this.rollsCount,
    required this.dhavamsRolled,
    required this.pannirendusRolled,
    required this.piecesCut,
    required this.piecesFinished,
  });

  Map<String, dynamic> toJson() => {
        'teamId': teamId,
        'rollsCount': rollsCount,
        'dhavamsRolled': dhavamsRolled,
        'pannirendusRolled': pannirendusRolled,
        'piecesCut': piecesCut,
        'piecesFinished': piecesFinished,
      };

  factory PlayerMatchStats.fromJson(Map<String, dynamic> json) =>
      PlayerMatchStats(
        teamId: json['teamId'] as int? ?? 0,
        rollsCount: json['rollsCount'] as int? ?? 0,
        dhavamsRolled: json['dhavamsRolled'] as int? ?? 0,
        pannirendusRolled: json['pannirendusRolled'] as int? ?? 0,
        piecesCut: json['piecesCut'] as int? ?? 0,
        piecesFinished: json['piecesFinished'] as int? ?? 0,
      );
}

class MatchRecord {
  final String id;
  final DateTime timestamp;
  final int durationSeconds;
  final String gameMode;
  final int winnerTeamId;
  final Map<String, PlayerMatchStats> statsPerPlayer;

  MatchRecord({
    required this.id,
    required this.timestamp,
    required this.durationSeconds,
    required this.gameMode,
    required this.winnerTeamId,
    required this.statsPerPlayer,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'timestamp': timestamp.toIso8601String(),
        'durationSeconds': durationSeconds,
        'gameMode': gameMode,
        'winnerTeamId': winnerTeamId,
        'statsPerPlayer':
            statsPerPlayer.map((key, value) => MapEntry(key, value.toJson())),
      };

  factory MatchRecord.fromJson(Map<String, dynamic> json) {
    final statsMap = json['statsPerPlayer'] as Map<String, dynamic>? ?? {};
    return MatchRecord(
      id: json['id'] as String,
      timestamp: DateTime.parse(json['timestamp'] as String),
      durationSeconds: json['durationSeconds'] as int? ?? 0,
      gameMode: json['gameMode'] as String? ?? '',
      winnerTeamId: json['winnerTeamId'] as int? ?? 0,
      statsPerPlayer: statsMap.map(
        (key, value) => MapEntry(
            key, PlayerMatchStats.fromJson(value as Map<String, dynamic>)),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Storage Service
// ---------------------------------------------------------------------------

class DaayakattaiStorageService {
  static const _storage = FlutterSecureStorage();

  static const _keyProfiles = 'daayakattai_profiles';
  static const _keyGroups = 'daayakattai_groups';
  static const _keyMatches = 'daayakattai_matches';
  static const String _keyLanguage = 'daayakattai_language';
  static const String _keyOnboarded = 'daayakattai_onboarded';
  static const String _keySound = 'daayakattai_sound';
  static const String _keyVoice = 'daayakattai_voice';

  // --- Onboarding ---

  static Future<bool> getOnboardingComplete() async {
    try {
      final data = await _storage
          .read(key: _keyOnboarded)
          .timeout(const Duration(seconds: 2), onTimeout: () => null);
      return data == 'true';
    } catch (e) {
      return false;
    }
  }

  static Future<void> setOnboardingComplete() async {
    try {
      await _storage
          .write(key: _keyOnboarded, value: 'true')
          .timeout(const Duration(seconds: 1), onTimeout: () {});
    } catch (e) {
      // Silently ignore write errors to match existing pattern
    }
  }

  // --- Sound ---

  static Future<bool> getSoundEnabled() async {
    try {
      final data = await _storage
          .read(key: _keySound)
          .timeout(const Duration(seconds: 2), onTimeout: () => null);
      if (data == null) return true;
      return data == 'true';
    } catch (e) {
      return true;
    }
  }

  static Future<void> setSoundEnabled(bool enabled) async {
    try {
      await _storage.write(key: _keySound, value: enabled.toString());
    } catch (e) {
      // Silently ignore write errors to match existing pattern
    }
  }

  // --- Voice Announcements ---

  static Future<bool> getVoiceEnabled() async {
    try {
      final data = await _storage
          .read(key: _keyVoice)
          .timeout(const Duration(seconds: 2), onTimeout: () => null);
      if (data == null) return true;
      return data == 'true';
    } catch (e) {
      return true;
    }
  }

  static Future<void> setVoiceEnabled(bool enabled) async {
    try {
      await _storage.write(key: _keyVoice, value: enabled.toString());
    } catch (e) {
      // Silently ignore write errors to match existing pattern
    }
  }

  // --- Language Preference ---

  static Future<String> getLanguage() async {
    try {
      final data = await _storage
          .read(key: _keyLanguage)
          .timeout(const Duration(seconds: 2), onTimeout: () => null);
      if (data == null) return 'tamil';
      return data;
    } catch (e) {
      return 'tamil';
    }
  }

  static Future<void> saveLanguage(String lang) async {
    try {
      await _storage.write(key: _keyLanguage, value: lang);
    } catch (e) {
      // Silently ignore write errors to match existing pattern
    }
  }

  // --- Profiles CRUD ---

  static Future<List<PlayerProfile>> getProfiles() async {
    List<PlayerProfile> profiles;
    try {
      final data = await _storage
          .read(key: _keyProfiles)
          .timeout(const Duration(seconds: 2), onTimeout: () => null);
      final decoded =
          data == null || data.isEmpty ? null : jsonDecode(data) as List;
      profiles = decoded == null
          ? _getInitialMockProfiles()
          : decoded
              .map((item) =>
                  PlayerProfile.fromJson(item as Map<String, dynamic>))
              .toList();
    } catch (_) {
      profiles = _getInitialMockProfiles();
    }
    try {
      final me = await PlayerIdentityService.shared.load();
      if (me != null && me.displayName.isNotEmpty) {
        final index = profiles.indexWhere((p) => p.id == me.playerId);
        if (index >= 0) {
          profiles[index] = PlayerProfile.fromJson(
              {...profiles[index].toJson(), 'name': me.displayName});
        } else {
          profiles.insert(
              0,
              PlayerProfile(
                  id: me.playerId,
                  name: me.displayName,
                  colorHex: '0xFFC62828',
                  avatarKey: '👤'));
        }
      }
    } catch (_) {
      /* Family profiles also work when identity storage is unavailable. */
    }
    return profiles;
  }

  static Future<void> saveProfile(PlayerProfile profile) async {
    try {
      final list = await getProfiles();
      final idx = list.indexWhere((p) => p.id == profile.id);
      if (idx != -1) {
        list[idx] = profile;
      } else {
        list.add(profile);
      }
      await _storage.write(
          key: _keyProfiles,
          value: jsonEncode(list.map((p) => p.toJson()).toList()));
      final me = await PlayerIdentityService.shared.load();
      if (me?.playerId == profile.id && me?.displayName != profile.name) {
        await PlayerIdentityService.shared.rename(profile.name);
      }
    } catch (e) {
      // Graceful fallback — storage may not be available on web
    }
  }

  static Future<void> deleteProfile(String id) async {
    try {
      final list = await getProfiles();
      list.removeWhere((p) => p.id == id);
      await _storage.write(
          key: _keyProfiles,
          value: jsonEncode(list.map((p) => p.toJson()).toList()));
    } catch (e) {
      // Graceful fallback — storage may not be available on web
    }
  }

  // --- Family Groups CRUD ---

  static Future<List<FamilyGroup>> getFamilyGroups() async {
    try {
      final data = await _storage
          .read(key: _keyGroups)
          .timeout(const Duration(seconds: 2), onTimeout: () => null);
      if (data == null) return _getInitialMockGroups();
      final List decoded = jsonDecode(data);
      return decoded
          .map((item) => FamilyGroup.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (e) {
      return _getInitialMockGroups();
    }
  }

  static Future<void> saveFamilyGroup(FamilyGroup group) async {
    try {
      final list = await getFamilyGroups();
      final idx = list.indexWhere((g) => g.id == group.id);
      if (idx != -1) {
        list[idx] = group;
      } else {
        list.add(group);
      }
      await _storage.write(
          key: _keyGroups,
          value: jsonEncode(list.map((g) => g.toJson()).toList()));
    } catch (e) {
      // Graceful fallback — storage may not be available on web
    }
  }

  static Future<void> deleteFamilyGroup(String id) async {
    try {
      final list = await getFamilyGroups();
      list.removeWhere((g) => g.id == id);
      await _storage.write(
          key: _keyGroups,
          value: jsonEncode(list.map((g) => g.toJson()).toList()));
    } catch (e) {
      // Graceful fallback — storage may not be available on web
    }
  }

  // --- Match Logs CRUD ---

  static Future<List<MatchRecord>> getMatchHistory() async {
    try {
      final data = await _storage
          .read(key: _keyMatches)
          .timeout(const Duration(seconds: 2), onTimeout: () => null);
      if (data == null) return [];
      final List decoded = jsonDecode(data);
      return decoded
          .map((item) => MatchRecord.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (e) {
      return [];
    }
  }

  static const int _maxMatchHistory = 100;

  static Future<void> logMatch(MatchRecord record) async {
    try {
      final list = await getMatchHistory();
      list.add(record);

      // 1. Limit match history size to 100 to prevent unbounded growth
      if (list.length > _maxMatchHistory) {
        list.removeRange(0, list.length - _maxMatchHistory);
      }

      await _storage.write(
          key: _keyMatches,
          value: jsonEncode(list.map((m) => m.toJson()).toList()));

      // 2. Batch update profiles and write to disk once (Avoid N+1 write operations)
      final profiles = await getProfiles();
      bool profilesChanged = false;

      record.statsPerPlayer.forEach((playerId, matchStats) {
        final idx = profiles.indexWhere((p) => p.id == playerId);
        if (idx != -1) {
          final p = profiles[idx];
          p.gamesPlayed++;
          p.dhavamsRolled += matchStats.dhavamsRolled;
          p.cutsMade += matchStats.piecesCut;

          // 3. Fix Win Logic: Only increment wins if player's team matches winner team
          if (matchStats.teamId == record.winnerTeamId) {
            p.gamesWon++;
          }

          profilesChanged = true;
        }
      });

      if (profilesChanged) {
        await _storage.write(
            key: _keyProfiles,
            value: jsonEncode(profiles.map((p) => p.toJson()).toList()));
      }
    } catch (e) {
      // Graceful fallback — storage may not be available on web
    }
  }

  // --- Mock initial data loaders ---

  static List<PlayerProfile> _getInitialMockProfiles() {
    return [
      PlayerProfile(
          id: 'p1',
          name: 'Grandpa',
          colorHex: '0xFFD62E2E',
          avatarKey: '👴',
          gamesPlayed: 24,
          gamesWon: 16,
          dhavamsRolled: 82,
          cutsMade: 43),
      PlayerProfile(
          id: 'p2',
          name: 'Auntie Vijay',
          colorHex: '0xFF2E6FD6',
          avatarKey: '👵',
          gamesPlayed: 18,
          gamesWon: 8,
          dhavamsRolled: 42,
          cutsMade: 19),
      PlayerProfile(
          id: 'p3',
          name: 'Cousin Sridhar',
          colorHex: '0xFF2E9E4F',
          avatarKey: '👨',
          gamesPlayed: 15,
          gamesWon: 9,
          dhavamsRolled: 38,
          cutsMade: 22),
      PlayerProfile(
          id: 'p4',
          name: 'Amma',
          colorHex: '0xFFF4C531',
          avatarKey: '👩',
          gamesPlayed: 20,
          gamesWon: 11,
          dhavamsRolled: 55,
          cutsMade: 26),
    ];
  }

  static List<FamilyGroup> _getInitialMockGroups() {
    return [
      FamilyGroup(
          id: 'g1',
          name: 'Badri Family Household',
          memberIds: ['p1', 'p2', 'p3', 'p4']),
    ];
  }
}
