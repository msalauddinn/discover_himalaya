import 'package:material_ui/material_ui.dart';
import '../main.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

/// Settings screen for Discover Himalaya — Misty Highlands theme.
///
/// Organizes player account identity, local preferences, permissions,
/// app info, and session exit confirmation without persistent bottom navigation.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen>
    with WidgetsBindingObserver {
  String _locationStatus = 'checking';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _refreshPermissionStatus();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshPermissionStatus();
    }
  }

  Future<void> _refreshPermissionStatus() async {
    if (!mounted) return;
    final store = PlayerScope.of(context);
    final status = await store.getLocationPermissionStatus();
    if (mounted) {
      setState(() => _locationStatus = status);
    }
  }

  Future<void> _showChangeNameDialog() async {
    final store = PlayerScope.of(context);
    final controller = TextEditingController(text: store.profile.name);
    String? errorText;

    final updatedName = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: AppColors.mountainPine,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
                side: BorderSide(color: AppColors.subtleBorder),
              ),
              title: Text(
                'Change Player Name',
                style: AppTypography.sectionHeading.copyWith(
                  color: AppColors.fogWhite,
                ),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Choose how your explorer name appears across Discover Himalaya.',
                    style: AppTypography.supportingText.copyWith(
                      color: AppColors.cloudGrey,
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: controller,
                    autofocus: true,
                    maxLength: 20,
                    textCapitalization: TextCapitalization.words,
                    style: AppTypography.bodyText.copyWith(
                      color: AppColors.fogWhite,
                      fontWeight: FontWeight.w600,
                    ),
                    decoration: InputDecoration(
                      labelText: 'Player Name',
                      hintText: 'Enter explorer name',
                      errorText: errorText,
                      filled: true,
                      fillColor: AppColors.deepForest.withValues(alpha: 0.7),
                      labelStyle: AppTypography.supportingText.copyWith(
                        color: AppColors.mistySage,
                      ),
                      hintStyle: AppTypography.bodyText.copyWith(
                        color: AppColors.mountainMist.withValues(alpha: 0.6),
                      ),
                      counterStyle: AppTypography.supportingText.copyWith(
                        color: AppColors.mountainMist,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: AppColors.subtleBorder),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: AppColors.subtleBorder),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(
                          color: AppColors.himalayanGreen,
                          width: 2,
                        ),
                      ),
                      errorBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(
                          color: AppColors.terracotta,
                          width: 1.5,
                        ),
                      ),
                      focusedErrorBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(
                          color: AppColors.terracotta,
                          width: 2,
                        ),
                      ),
                    ),
                    onChanged: (_) {
                      if (errorText != null) {
                        setDialogState(() => errorText = null);
                      }
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: Text(
                    'CANCEL',
                    style: AppTypography.buttonText.copyWith(
                      color: AppColors.mistySage,
                    ),
                  ),
                ),
                ElevatedButton(
                  onPressed: () {
                    final trimmed = controller.text.trim();
                    if (trimmed.isEmpty) {
                      setDialogState(() {
                        errorText = 'Player name cannot be empty';
                      });
                      return;
                    }
                    if (trimmed.length < 2) {
                      setDialogState(() {
                        errorText = 'Use at least 2 characters';
                      });
                      return;
                    }
                    Navigator.of(dialogContext).pop(trimmed);
                  },
                  child: const Text('SAVE'),
                ),
              ],
            );
          },
        );
      },
    );

    controller.dispose();

    if (updatedName != null && mounted) {
      await store.updatePlayerName(updatedName);
    }
  }

  Future<void> _openLocationSettings() async {
    final store = PlayerScope.of(context);
    final opened = await store.openAppSettings();
    if (!opened && mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            backgroundColor: AppColors.mountainPine,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(color: AppColors.subtleBorder),
            ),
            content: Text(
              'Open your device Settings to manage Location access.',
              style: AppTypography.bodyText.copyWith(color: AppColors.fogWhite),
            ),
          ),
        );
    }
  }

  void _showAboutDialog() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.mountainPine,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
            side: BorderSide(color: AppColors.subtleBorder),
          ),
          title: Row(
            children: [
              const Icon(
                Icons.terrain_rounded,
                color: AppColors.himalayanGreen,
                size: 26,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'DISCOVER HIMALAYA',
                  style: AppTypography.cardTitle.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
            ],
          ),
          content: Text(
            'A nature-inspired outdoor adventure across the misty mountains, lush tea gardens, and historic trails of Darjeeling and North Bengal.\n\nExplore paths, solve highland riddles, and earn explorer milestones.',
            style: AppTypography.bodyText.copyWith(
              color: AppColors.cloudGrey,
              height: 1.55,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('CLOSE'),
            ),
          ],
        );
      },
    );
  }

  void _onPrivacyPolicyTap() {
    // TODO: Navigate to PrivacyPolicyScreen when implemented.
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: AppColors.mountainPine,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: AppColors.subtleBorder),
          ),
          content: Text(
            'Privacy Policy page will be added in a future update.',
            style: AppTypography.bodyText.copyWith(color: AppColors.fogWhite),
          ),
        ),
      );
  }

  Future<void> _showExitAdventureDialog() async {
    final shouldExit = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.mountainPine,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
            side: BorderSide(
              color: AppColors.terracotta.withValues(alpha: 0.45),
            ),
          ),
          title: Row(
            children: [
              const Icon(
                Icons.warning_amber_rounded,
                color: AppColors.terracotta,
                size: 26,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Exit Adventure?',
                  style: AppTypography.sectionHeading.copyWith(
                    color: AppColors.fogWhite,
                  ),
                ),
              ),
            ],
          ),
          content: Text(
            'Your current adventure attempt will be abandoned. Your XP, player profile, achievements, and past progress will not be deleted.',
            style: AppTypography.bodyText.copyWith(
              color: AppColors.cloudGrey,
              height: 1.5,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('STAY'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.terracotta,
                foregroundColor: AppColors.fogWhite,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('EXIT ADVENTURE'),
            ),
          ],
        );
      },
    );

    if (shouldExit == true && mounted) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  String _formatPermissionLabel(String rawStatus) {
    switch (rawStatus) {
      case 'granted':
        return 'Granted';
      case 'limited':
        return 'Limited';
      case 'restricted':
        return 'Restricted';
      case 'permanentlyDenied':
        return 'Denied (Enable in Settings)';
      case 'denied':
        return 'Not Granted';
      case 'checking':
        return 'Checking...';
      default:
        return 'Unavailable';
    }
  }

  String _formatAppVersion(PlayerStore store) {
    final version = store.appVersion;
    final build = store.buildNumber;
    if (version == null || version.isEmpty) {
      return 'Not available';
    }
    if (build != null && build.isNotEmpty) {
      return '$version (Build $build)';
    }
    return version;
  }

  @override
  Widget build(BuildContext context) {
    final store = PlayerScope.of(context);
    final profile = store.profile;
    final prefs = store.preferences;

    return Scaffold(
      backgroundColor: AppColors.deepForest,
      appBar: AppBar(
        backgroundColor: AppColors.deepForest,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        leading: IconButton(
          onPressed: () => Navigator.of(context).pop(),
          tooltip: 'Back',
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 20,
            color: AppColors.fogWhite,
          ),
        ),
        title: Text(
          'SETTINGS',
          style: AppTypography.cardTitle.copyWith(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            letterSpacing: 2.0,
            color: AppColors.fogWhite,
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── PLAYER ACCOUNT ──────────────────────────────────────────
              const _SettingsSectionLabel('PLAYER ACCOUNT'),
              const SizedBox(height: 10),
              _SettingsGroupCard(
                children: [
                  _SettingsActionTile(
                    icon: Icons.badge_outlined,
                    title: 'Change Player Name',
                    subtitle: profile.name,
                    trailing: const Icon(
                      Icons.edit_outlined,
                      size: 18,
                      color: AppColors.mistySage,
                    ),
                    onTap: _showChangeNameDialog,
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // ── PREFERENCES ─────────────────────────────────────────────
              const _SettingsSectionLabel('PREFERENCES'),
              const SizedBox(height: 10),
              _SettingsGroupCard(
                children: [
                  _SettingsSwitchTile(
                    icon: Icons.notifications_none_rounded,
                    title: 'Notifications',
                    subtitle: 'Trail alerts and milestone reminders',
                    value: prefs.notificationsEnabled,
                    onChanged: store.setNotificationsEnabled,
                  ),
                  const _SettingsDivider(),
                  _SettingsSwitchTile(
                    icon: Icons.volume_up_outlined,
                    title: 'Sound Effects',
                    subtitle: 'Atmospheric cues and discovery chimes',
                    value: prefs.soundEffectsEnabled,
                    onChanged: store.setSoundEffectsEnabled,
                  ),
                  const _SettingsDivider(),
                  _SettingsSwitchTile(
                    icon: Icons.vibration_rounded,
                    title: 'Haptic Feedback',
                    subtitle: 'Subtle tactile response on actions',
                    value: prefs.hapticFeedbackEnabled,
                    onChanged: store.setHapticFeedbackEnabled,
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // ── PERMISSIONS ─────────────────────────────────────────────
              const _SettingsSectionLabel('PERMISSIONS'),
              const SizedBox(height: 10),
              _SettingsGroupCard(
                children: [
                  _SettingsActionTile(
                    icon: Icons.location_on_outlined,
                    title: 'Location Permission',
                    subtitle: 'Status: ${_formatPermissionLabel(_locationStatus)}',
                    trailing: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.deepForest.withValues(alpha: 0.7),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.subtleBorder),
                      ),
                      child: Text(
                        'App Settings',
                        style: AppTypography.smallLabel.copyWith(
                          color: AppColors.mistySage,
                        ),
                      ),
                    ),
                    onTap: _openLocationSettings,
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // ── ABOUT ───────────────────────────────────────────────────
              const _SettingsSectionLabel('ABOUT'),
              const SizedBox(height: 10),
              _SettingsGroupCard(
                children: [
                  _SettingsActionTile(
                    icon: Icons.terrain_rounded,
                    title: 'About Discover Himalaya',
                    subtitle: 'Misty Highlands exploration experience',
                    trailing: const Icon(
                      Icons.chevron_right_rounded,
                      color: AppColors.mistySage,
                    ),
                    onTap: _showAboutDialog,
                  ),
                  const _SettingsDivider(),
                  _SettingsActionTile(
                    icon: Icons.privacy_tip_outlined,
                    title: 'Privacy Policy',
                    subtitle: 'How player data is handled',
                    trailing: const Icon(
                      Icons.chevron_right_rounded,
                      color: AppColors.mistySage,
                    ),
                    onTap: _onPrivacyPolicyTap,
                  ),
                  const _SettingsDivider(),
                  _SettingsActionTile(
                    icon: Icons.info_outline_rounded,
                    title: 'App Version',
                    subtitle: _formatAppVersion(store),
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // ── SESSION ─────────────────────────────────────────────────
              const _SettingsSectionLabel('SESSION'),
              const SizedBox(height: 10),
              _SettingsGroupCard(
                borderColor: AppColors.terracotta.withValues(alpha: 0.35),
                children: [
                  _SettingsActionTile(
                    icon: Icons.logout_rounded,
                    iconColor: AppColors.terracotta,
                    iconBgColor: AppColors.terracotta.withValues(alpha: 0.16),
                    title: 'Exit Adventure',
                    titleColor: AppColors.terracotta,
                    subtitle: 'Abandon active attempt and return to Dashboard',
                    trailing: const Icon(
                      Icons.chevron_right_rounded,
                      color: AppColors.terracotta,
                    ),
                    onTap: _showExitAdventureDialog,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// REUSABLE SETTINGS UI PIECES
// ============================================================================

class _SettingsSectionLabel extends StatelessWidget {
  final String title;

  const _SettingsSectionLabel(this.title);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        title,
        style: AppTypography.smallLabel.copyWith(
          fontSize: 12,
          color: AppColors.mistySage,
          letterSpacing: 1.5,
        ),
      ),
    );
  }
}

class _SettingsGroupCard extends StatelessWidget {
  final List<Widget> children;
  final Color? borderColor;

  const _SettingsGroupCard({
    required this.children,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.mountainPine,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: borderColor ?? AppColors.subtleBorder,
          width: 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(children: children),
    );
  }
}

class _SettingsDivider extends StatelessWidget {
  const _SettingsDivider();

  @override
  Widget build(BuildContext context) {
    return Divider(
      height: 1,
      thickness: 1,
      indent: 62,
      endIndent: 16,
      color: AppColors.subtleDivider,
    );
  }
}

class _SettingsActionTile extends StatelessWidget {
  final IconData icon;
  final Color? iconColor;
  final Color? iconBgColor;
  final String title;
  final Color? titleColor;
  final String subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  const _SettingsActionTile({
    required this.icon,
    this.iconColor,
    this.iconBgColor,
    required this.title,
    this.titleColor,
    required this.subtitle,
    this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      splashColor: AppColors.himalayanGreen.withValues(alpha: 0.16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: iconBgColor ??
                    AppColors.deepForest.withValues(alpha: 0.65),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                icon,
                size: 20,
                color: iconColor ?? AppColors.mistySage,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTypography.cardTitle.copyWith(
                      fontSize: 15,
                      color: titleColor ?? AppColors.fogWhite,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: AppTypography.supportingText.copyWith(
                      color: AppColors.cloudGrey.withValues(alpha: 0.85),
                    ),
                  ),
                ],
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: 8),
              trailing!,
            ],
          ],
        ),
      ),
    );
  }
}

class _SettingsSwitchTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _SettingsSwitchTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => onChanged(!value),
      splashColor: AppColors.himalayanGreen.withValues(alpha: 0.16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: AppColors.deepForest.withValues(alpha: 0.65),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 20, color: AppColors.mistySage),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTypography.cardTitle.copyWith(
                      fontSize: 15,
                      color: AppColors.fogWhite,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: AppTypography.supportingText.copyWith(
                      color: AppColors.cloudGrey.withValues(alpha: 0.85),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Switch(
              value: value,
              onChanged: onChanged,
              activeThumbColor: AppColors.fogWhite,
              activeTrackColor: AppColors.himalayanGreen,
              inactiveThumbColor: AppColors.mistySage,
              inactiveTrackColor: AppColors.deepForest,
              trackOutlineColor: WidgetStatePropertyAll(
                AppColors.mountainMist.withValues(alpha: 0.45),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
