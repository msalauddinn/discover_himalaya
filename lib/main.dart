import 'dart:async';
import 'dart:math';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:permission_handler/permission_handler.dart' as permissions;
import 'package:shared_preferences/shared_preferences.dart';
import 'models/adventure_models.dart';
import 'screens/splash_screen.dart';
import 'theme/app_colors.dart';
import 'theme/app_typography.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  // Make system bars transparent immediately so splash colours bleed edge-to-edge.
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  // Configure orientation, immersive mode, and local store without blocking
  // Flutter's first frame so the native launch screen transitions promptly.
  unawaited(
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]),
  );
  unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky));

  final playerStore = PlayerStore();
  unawaited(playerStore.initialize());

  runApp(DiscoverHimalayaApp(playerStore: playerStore));
}

class DiscoverHimalayaApp extends StatefulWidget {
  final PlayerStore? playerStore;

  const DiscoverHimalayaApp({super.key, this.playerStore});

  @override
  State<DiscoverHimalayaApp> createState() => _DiscoverHimalayaAppState();

  /// Exposes the app's Material 3 dark theme for both [DiscoverHimalayaApp]
  /// and isolated Widget Previews.
  static ThemeData buildAppTheme() {
    final colorScheme = ColorScheme.dark(
      primary: AppColors.himalayanGreen,
      onPrimary: AppColors.fogWhite,
      primaryContainer: AppColors.mountainPine,
      onPrimaryContainer: AppColors.fogWhite,
      secondary: AppColors.mistySage,
      onSecondary: AppColors.deepForest,
      secondaryContainer: AppColors.elevatedSurface,
      onSecondaryContainer: AppColors.fogWhite,
      tertiary: AppColors.goldenSun,
      onTertiary: AppColors.deepForest,
      error: AppColors.terracotta,
      onError: AppColors.fogWhite,
      surface: AppColors.deepForest,
      onSurface: AppColors.fogWhite,
      onSurfaceVariant: AppColors.cloudGrey,
      surfaceContainer: AppColors.mountainPine,
      outline: AppColors.mountainMist,
      outlineVariant: AppColors.mountainMist.withValues(alpha: 0.35),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.deepForest,
      fontFamily: 'Plus Jakarta Sans',
      textTheme: AppTypography.createTextTheme(),

      // App bar: fully transparent, edge-to-edge
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: AppColors.fogWhite,
        elevation: 0,
        scrolledUnderElevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.light,
        ),
      ),

      // Cards
      cardTheme: CardThemeData(
        color: AppColors.mountainPine,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(
            color: AppColors.mountainMist.withValues(alpha: 0.25),
            width: 1,
          ),
        ),
      ),

      // Elevated buttons
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.himalayanGreen,
          foregroundColor: AppColors.fogWhite,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          textStyle: const TextStyle(
            fontFamily: 'Plus Jakarta Sans',
            fontSize: 14,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.5,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),

      // Outlined buttons
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.fogWhite,
          side: BorderSide(
            color: AppColors.mountainMist.withValues(alpha: 0.6),
            width: 1.5,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          textStyle: const TextStyle(
            fontFamily: 'Plus Jakarta Sans',
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),

      // Text buttons
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.mistySage,
          textStyle: const TextStyle(
            fontFamily: 'Plus Jakarta Sans',
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),

      // Dialogs
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.mountainPine,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
        ),
      ),

      // Bottom sheet
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.mountainPine,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),

      // Progress indicators
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.himalayanGreen,
        linearTrackColor: AppColors.mountainPine,
      ),

      // Dividers
      dividerTheme: DividerThemeData(
        color: AppColors.mountainMist.withValues(alpha: 0.2),
        thickness: 1,
      ),

      // Icons
      iconTheme: const IconThemeData(
        color: AppColors.mistySage,
        size: 24,
      ),
    );
  }
}

class _DiscoverHimalayaAppState extends State<DiscoverHimalayaApp> {
  late final PlayerStore _playerStore;
  late final bool _ownsStore;

  @override
  void initState() {
    super.initState();
    _ownsStore = widget.playerStore == null;
    _playerStore = widget.playerStore ?? PlayerStore();
    if (_ownsStore) {
      _playerStore.initialize();
    }
  }

  @override
  void dispose() {
    if (_ownsStore) {
      _playerStore.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = DiscoverHimalayaApp.buildAppTheme();
    return PlayerScope(
      notifier: _playerStore,
      child: MaterialApp(
        title: 'Discover Himalaya',
        debugShowCheckedModeBanner: false,

        // ── Modern Gamified Dark Material 3 theme ─────────────────────────
        themeMode: ThemeMode.dark,
        theme: theme,
        darkTheme: theme,

        home: const SplashScreen(),
      ),
    );
  }
}

// ============================================================================
// STRUCTURED PLAYER DATA MODELS & LOCAL STORE (Supabase-ready)
// ============================================================================

/// Immutable representation of the player's identity, XP and mock stats.
class PlayerProfile {
  final String name;
  final int level;
  final String title;
  final int currentXp;
  final int nextLevelXp;
  final int missionsPlayed;
  final int missionsCompleted;
  final List<AchievementItem> achievements;
  final List<RecentAdventureItem> recentAdventures;

  const PlayerProfile({
    required this.name,
    required this.level,
    required this.title,
    required this.currentXp,
    required this.nextLevelXp,
    required this.missionsPlayed,
    required this.missionsCompleted,
    required this.achievements,
    required this.recentAdventures,
  });

  double get levelProgress =>
      nextLevelXp > 0 ? (currentXp / nextLevelXp).clamp(0.0, 1.0) : 0.0;

  String get avatarInitial {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return 'P';
    return trimmed[0].toUpperCase();
  }

  PlayerProfile copyWith({
    String? name,
    int? level,
    String? title,
    int? currentXp,
    int? nextLevelXp,
    int? missionsPlayed,
    int? missionsCompleted,
    List<AchievementItem>? achievements,
    List<RecentAdventureItem>? recentAdventures,
  }) {
    return PlayerProfile(
      name: name ?? this.name,
      level: level ?? this.level,
      title: title ?? this.title,
      currentXp: currentXp ?? this.currentXp,
      nextLevelXp: nextLevelXp ?? this.nextLevelXp,
      missionsPlayed: missionsPlayed ?? this.missionsPlayed,
      missionsCompleted: missionsCompleted ?? this.missionsCompleted,
      achievements: achievements ?? this.achievements,
      recentAdventures: recentAdventures ?? this.recentAdventures,
    );
  }

  /// Structured serializer ready for future Supabase table mapping.
  Map<String, dynamic> toMap() => {
        'name': name,
        'level': level,
        'title': title,
        'current_xp': currentXp,
        'next_level_xp': nextLevelXp,
        'missions_played': missionsPlayed,
        'missions_completed': missionsCompleted,
      };
}

class AchievementItem {
  final String id;
  final String title;
  final String subtitle;
  final IconData icon;
  final bool isUnlocked;

  const AchievementItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.isUnlocked,
  });
}

class RecentAdventureItem {
  final String id;
  final String title;
  final String region;
  final bool isCompleted;
  final int xpEarned;
  final String relativeTime;

  const RecentAdventureItem({
    required this.id,
    required this.title,
    required this.region,
    required this.isCompleted,
    required this.xpEarned,
    required this.relativeTime,
  });
}

class PlayerPreferences {
  final bool notificationsEnabled;
  final bool soundEffectsEnabled;
  final bool hapticFeedbackEnabled;

  const PlayerPreferences({
    this.notificationsEnabled = true,
    this.soundEffectsEnabled = true,
    this.hapticFeedbackEnabled = true,
  });

  PlayerPreferences copyWith({
    bool? notificationsEnabled,
    bool? soundEffectsEnabled,
    bool? hapticFeedbackEnabled,
  }) {
    return PlayerPreferences(
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      soundEffectsEnabled: soundEffectsEnabled ?? this.soundEffectsEnabled,
      hapticFeedbackEnabled:
          hapticFeedbackEnabled ?? this.hapticFeedbackEnabled,
    );
  }
}

/// Shared application state store for player identity & local preferences.
///
/// Uses cross-platform Flutter plugins ([SharedPreferences], [PackageInfo],
/// and `permission_handler`) so Android and iOS share a single Dart codebase.
class PlayerStore extends ChangeNotifier {
  static const String _keyPlayerName = 'player_name';
  static const String _keyNotifications = 'notifications_enabled';
  static const String _keySoundEffects = 'sound_effects_enabled';
  static const String _keyHapticFeedback = 'haptic_feedback_enabled';

  SharedPreferences? _prefs;

  PlayerProfile _profile = PlayerProfile(
    name: 'Player0223',
    level: 1,
    title: 'EXPLORER',
    currentXp: 180,
    nextLevelXp: 500,
    missionsPlayed: 3,
    missionsCompleted: 2,
    achievements: _mockAchievements,
    recentAdventures: _mockRecentAdventures,
  );

  PlayerPreferences _preferences = const PlayerPreferences();
  String? _appVersion;
  String? _buildNumber;
  bool _initialized = false;

  final Set<String> _completedMissionIds = <String>{};
  final Set<String> _completedDestinationIds = <String>{};
  AdventurePace? _lastAdventurePace;

  PlayerProfile get profile => _profile;
  PlayerPreferences get preferences => _preferences;
  String? get appVersion => _appVersion;
  String? get buildNumber => _buildNumber;
  bool get isInitialized => _initialized;
  Set<String> get completedDestinationIds =>
      Set.unmodifiable(_completedDestinationIds);
  AdventurePace? get lastAdventurePace => _lastAdventurePace;

  bool hasCompletedMission(String missionId) =>
      _completedMissionIds.contains(missionId);

  static const List<AchievementItem> _mockAchievements = [
    AchievementItem(
      id: 'first_discovery',
      title: 'First Discovery',
      subtitle: 'Complete your first trail',
      icon: Icons.explore_rounded,
      isUnlocked: true,
    ),
    AchievementItem(
      id: 'curious_explorer',
      title: 'Curious Explorer',
      subtitle: 'Solve 3 mist riddles',
      icon: Icons.psychology_outlined,
      isUnlocked: true,
    ),
    AchievementItem(
      id: 'treasure_seeker',
      title: 'Treasure Seeker',
      subtitle: 'Find a hidden relic',
      icon: Icons.workspace_premium_outlined,
      isUnlocked: false,
    ),
    AchievementItem(
      id: 'mist_walker',
      title: 'Mist Walker',
      subtitle: 'Walk 5 highland paths',
      icon: Icons.terrain_rounded,
      isUnlocked: false,
    ),
  ];

  // Illustrative mock data until Supabase mission history is connected.
  static const List<RecentAdventureItem> _mockRecentAdventures = [
    RecentAdventureItem(
      id: 'mock_1',
      title: 'Observatory Hill Trail',
      region: 'Sample Route · Darjeeling',
      isCompleted: true,
      xpEarned: 110,
      relativeTime: 'Sample · 2d ago',
    ),
    RecentAdventureItem(
      id: 'mock_2',
      title: 'Happy Valley Tea Walk',
      region: 'Sample Route · North Bengal',
      isCompleted: true,
      xpEarned: 70,
      relativeTime: 'Sample · 5d ago',
    ),
    RecentAdventureItem(
      id: 'mock_3',
      title: 'Senchal Forest Loop',
      region: 'Sample Route · Highlands',
      isCompleted: false,
      xpEarned: 0,
      relativeTime: 'Sample · 1w ago',
    ),
  ];

  /// Loads persisted name and preferences once; generates PlayerXXXX only on first run.
  Future<void> initialize() async {
    if (_initialized) return;

    String? savedName;
    bool notifications = true;
    bool soundEffects = true;
    bool hapticFeedback = true;

    try {
      _prefs = await SharedPreferences.getInstance();
      savedName = _prefs?.getString(_keyPlayerName);
      notifications = _prefs?.getBool(_keyNotifications) ?? true;
      soundEffects = _prefs?.getBool(_keySoundEffects) ?? true;
      hapticFeedback = _prefs?.getBool(_keyHapticFeedback) ?? true;
    } on MissingPluginException {
      // Running in widget tests or unsupported host; use defaults.
    } on PlatformException {
      // Fallback safely.
    }

    if (savedName == null || savedName.trim().isEmpty) {
      savedName = _generateRandomPlayerName();
      await _persistString(_keyPlayerName, savedName);
    }

    _profile = _profile.copyWith(name: savedName.trim());
    _preferences = PlayerPreferences(
      notificationsEnabled: notifications,
      soundEffectsEnabled: soundEffects,
      hapticFeedbackEnabled: hapticFeedback,
    );

    await _loadAppVersion();

    _initialized = true;
    notifyListeners();
  }

  String _generateRandomPlayerName() {
    final digits = Random().nextInt(10000).toString().padLeft(4, '0');
    return 'Player$digits';
  }

  Future<void> _loadAppVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      _appVersion = info.version;
      _buildNumber = info.buildNumber;
    } on MissingPluginException {
      // Ignore in test environments.
    } on PlatformException {
      // Ignore if unavailable.
    }
  }

  Future<void> updatePlayerName(String newName) async {
    final sanitized = newName.trim();
    if (sanitized.isEmpty || sanitized == _profile.name) return;

    _profile = _profile.copyWith(name: sanitized);
    notifyListeners();
    await _persistString(_keyPlayerName, sanitized);
  }

  /// Idempotently records a verified mission completion and applies XP/level
  /// updates once per unique [MissionCompletionSummary.missionId].
  ///
  /// Refuses to award XP if [MissionCompletionSummary.arrivalVerified] is
  /// `false` or if the mission has already been recorded.
  MissionRewardResult recordVerifiedMissionCompletion({
    required MissionCompletionSummary summary,
    required MissionRewardCalculation reward,
  }) {
    final alreadyRecorded = _completedMissionIds.contains(summary.missionId);
    if (!summary.arrivalVerified || alreadyRecorded) {
      return MissionRewardResult(
        xpEarned: 0,
        previousXp: _profile.currentXp,
        newTotalXp: _profile.currentXp,
        nextLevelXp: _profile.nextLevelXp,
        previousLevel: _profile.level,
        newLevel: _profile.level,
        newTitle: _profile.title,
        didLevelUp: false,
        alreadyAwarded: alreadyRecorded,
        isMockReward: reward.isMockReward,
      );
    }

    _completedMissionIds.add(summary.missionId);
    _completedDestinationIds.add(summary.destination.id);
    _lastAdventurePace = summary.adventurePace;

    final previousXp = _profile.currentXp;
    final previousLevel = _profile.level;
    var updatedXp = previousXp + reward.totalXp;
    var updatedLevel = previousLevel;
    var updatedNextLevelXp = _profile.nextLevelXp;

    while (updatedXp >= updatedNextLevelXp) {
      updatedLevel += 1;
      updatedNextLevelXp = updatedLevel * 500;
    }

    final updatedTitle = _titleForLevel(updatedLevel);
    final updatedAdventures = <RecentAdventureItem>[
      RecentAdventureItem(
        id: summary.missionId,
        title: summary.destination.name,
        region: summary.destination.region,
        isCompleted: true,
        xpEarned: reward.totalXp,
        relativeTime: 'Just now',
      ),
      ..._profile.recentAdventures,
    ];

    _profile = _profile.copyWith(
      level: updatedLevel,
      title: updatedTitle,
      currentXp: updatedXp,
      nextLevelXp: updatedNextLevelXp,
      missionsPlayed: _profile.missionsPlayed + 1,
      missionsCompleted: _profile.missionsCompleted + 1,
      recentAdventures: updatedAdventures,
    );

    notifyListeners();

    return MissionRewardResult(
      xpEarned: reward.totalXp,
      previousXp: previousXp,
      newTotalXp: updatedXp,
      nextLevelXp: updatedNextLevelXp,
      previousLevel: previousLevel,
      newLevel: updatedLevel,
      newTitle: updatedTitle,
      didLevelUp: updatedLevel > previousLevel,
      alreadyAwarded: false,
      isMockReward: reward.isMockReward,
    );
  }

  String _titleForLevel(int level) {
    if (level >= 5) return 'HIMALAYAN LEGEND';
    if (level == 4) return 'SUMMIT RANGER';
    if (level == 3) return 'TRAIL MASTER';
    if (level == 2) return 'PATHSEEKER';
    return 'EXPLORER';
  }

  Future<void> setNotificationsEnabled(bool enabled) async {
    if (_preferences.notificationsEnabled == enabled) return;
    _preferences = _preferences.copyWith(notificationsEnabled: enabled);
    notifyListeners();
    await _persistBool(_keyNotifications, enabled);
  }

  Future<void> setSoundEffectsEnabled(bool enabled) async {
    if (_preferences.soundEffectsEnabled == enabled) return;
    _preferences = _preferences.copyWith(soundEffectsEnabled: enabled);
    notifyListeners();
    await _persistBool(_keySoundEffects, enabled);
  }

  Future<void> setHapticFeedbackEnabled(bool enabled) async {
    if (_preferences.hapticFeedbackEnabled == enabled) return;
    _preferences = _preferences.copyWith(hapticFeedbackEnabled: enabled);
    notifyListeners();
    await _persistBool(_keyHapticFeedback, enabled);
    if (enabled) {
      HapticFeedback.selectionClick();
    }
  }

  /// Queries location permission status safely across Android & iOS without prompting.
  Future<String> getLocationPermissionStatus() async {
    try {
      final status = await permissions.Permission.locationWhenInUse.status;
      if (status.isGranted) return 'granted';
      if (status.isLimited) return 'limited';
      if (status.isRestricted) return 'restricted';
      if (status.isPermanentlyDenied) return 'permanentlyDenied';
      return 'denied';
    } on MissingPluginException {
      return 'unavailable';
    } on PlatformException {
      return 'unavailable';
    } on UnsupportedError {
      return 'unavailable';
    }
  }

  /// Opens platform application settings (Android App Info / iOS Settings) without requesting permission.
  Future<bool> openAppSettings() async {
    try {
      return await permissions.openAppSettings();
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    } on UnsupportedError {
      return false;
    }
  }

  Future<void> _persistString(String key, String value) async {
    try {
      _prefs ??= await SharedPreferences.getInstance();
      await _prefs?.setString(key, value);
    } on MissingPluginException {
      // No-op in tests.
    } on PlatformException {
      // Ignore write failures safely.
    }
  }

  Future<void> _persistBool(String key, bool value) async {
    try {
      _prefs ??= await SharedPreferences.getInstance();
      await _prefs?.setBool(key, value);
    } on MissingPluginException {
      // No-op in tests.
    } on PlatformException {
      // Ignore write failures safely.
    }
  }
}

/// InheritedNotifier exposing [PlayerStore] to Dashboard & Settings screens.
class PlayerScope extends InheritedNotifier<PlayerStore> {
  const PlayerScope({
    super.key,
    required PlayerStore super.notifier,
    required super.child,
  });

  static PlayerStore of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<PlayerScope>();
    assert(scope != null, 'PlayerScope not found in widget tree');
    return scope!.notifier!;
  }
}
