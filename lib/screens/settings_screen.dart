import 'package:resonance/components/LayoutSettingsScreen/accent_color_selector.dart';
import 'package:resonance/components/LayoutSettingsScreen/automatic_accent_color_selector.dart';
import 'package:resonance/components/LayoutSettingsScreen/resonance_theme_picker.dart';
import 'package:resonance/components/SettingsScreen/keep_playing_settings.dart';
import 'package:resonance/components/SettingsScreen/logout_list_tile.dart';
import 'package:resonance/components/finamp_app_bar_back_button.dart';
import 'package:resonance/components/finamp_icon.dart';
import 'package:resonance/l10n/app_localizations.dart';
import 'package:resonance/menus/client_certificate_authentication_menu.dart';
import 'package:resonance/menus/quick_connect_authorization_menu.dart';
import 'package:resonance/menus/server_sharing_menu.dart';
import 'package:resonance/screens/accessibility_settings_screen.dart';
import 'package:resonance/screens/audio_service_settings_screen.dart';
import 'package:resonance/screens/downloads_settings_screen.dart';
import 'package:resonance/screens/home_screen_settings_screen.dart';
import 'package:resonance/screens/interaction_settings_screen.dart';
import 'package:resonance/screens/layout_settings_screen.dart';
import 'package:resonance/screens/network_settings_screen.dart';
import 'package:resonance/screens/playback_reporting_settings_screen.dart';
import 'package:resonance/screens/quick_settings_screen.dart';
import 'package:resonance/screens/transcoding_settings_screen.dart';
import 'package:resonance/screens/view_selector.dart';
import 'package:resonance/screens/volume_normalization_settings_screen.dart';
import 'package:resonance/services/client_certificate_installer.dart';
import 'package:resonance/services/finamp_settings_helper.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  static const routeName = "/settings";

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  static const repoLink = "https://github.com/Heff2010/resonance-mobile";
  static const releaseNotesLink = "https://github.com/Heff2010/resonance-mobile/releases";
  static const translationsLink = "https://github.com/jmshrv/finamp"; // credit: the app this is based on

  Future<void> _showAbout(BuildContext context) async {
    final localizations = AppLocalizations.of(context)!;
    final applicationLegalese = AppLocalizations.of(context)!.applicationLegalese(repoLink);
    PackageInfo packageInfo = await PackageInfo.fromPlatform();
    if (!context.mounted) return;

    ThemeData theme = Theme.of(context);
    const linkStyle = TextStyle(color: Colors.blue, decoration: TextDecoration.underline);

    showAboutDialog(
      context: context,
      applicationName: packageInfo.appName,
      applicationVersion: packageInfo.version,
      applicationIcon: Padding(padding: const EdgeInsets.only(top: 8.0), child: FinampIcon(56, 56)),
      applicationLegalese: applicationLegalese,
      children: [
        const SizedBox(height: 20),
        RichText(
          textAlign: TextAlign.center,
          text: TextSpan(
            style: TextStyle(color: theme.textTheme.bodyMedium!.color),
            children: [
              TextSpan(
                text: localizations.finampTagline,
                style: const TextStyle(fontStyle: FontStyle.italic, fontWeight: FontWeight.w500),
              ),
              const TextSpan(text: '\n\n'),
              TextSpan(text: localizations.aboutContributionPrompt),
              const TextSpan(text: '\n\n'),
              TextSpan(text: '${localizations.aboutContributionLink}\n'),
              TextSpan(
                text: repoLink,
                style: linkStyle,
                recognizer: TapGestureRecognizer()
                  ..onTap = () async {
                    await launchUrl(Uri.parse(repoLink));
                  },
              ),
              const TextSpan(text: '\n\n'),
              TextSpan(text: '${localizations.aboutTranslations}\n'),
              TextSpan(
                text: translationsLink,
                style: linkStyle,
                recognizer: TapGestureRecognizer()
                  ..onTap = () async {
                    await launchUrl(Uri.parse(translationsLink));
                  },
              ),
              const TextSpan(text: '\n\n'),
              TextSpan(text: '${localizations.aboutReleaseNotes}\n'),
              TextSpan(
                text: releaseNotesLink,
                style: linkStyle,
                recognizer: TapGestureRecognizer()
                  ..onTap = () async {
                    await launchUrl(Uri.parse(releaseNotesLink));
                  },
              ),
              const TextSpan(text: '\n\n\n'),
              TextSpan(
                text: localizations.aboutThanks,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(AppLocalizations.of(context)!.settings),
        leading: FinampAppBarBackButton(),
        actions: [
          FinampSettingsHelper.makeSettingsResetButtonWithDialog(
            context,
            FinampSettingsHelper.resetAllSettings,
            isGlobal: true,
          ),
          Semantics.fromProperties(
            properties: SemanticsProperties(label: AppLocalizations.of(context)!.about, button: true),
            excludeSemantics: true,
            container: true,
            child: IconButton(icon: const Icon(Icons.info), onPressed: () => _showAbout(context)),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 200.0),
        children: [
          const _SectionHeader("Appearance"),
          const ResonanceThemePicker(),
          const AccentColorSelector(),
          const AutomaticAccentColorSelector(),
          ListTile(
            leading: const Icon(Icons.widgets),
            title: const Text("Layout"),
            subtitle: const Text("Grid or list, image sizes, the player screen"),
            onTap: () => Navigator.of(context).pushNamed(LayoutSettingsScreen.routeName),
          ),
          ListTile(
            leading: const Icon(TablerIcons.home),
            title: Text(AppLocalizations.of(context)!.homeScreenSettingsTitle),
            onTap: () => Navigator.of(context).pushNamed(HomeScreenSettingsScreen.routeName),
          ),
          const _SectionHeader("Keep playing"),
          const KeepPlayingSettings(),
          const _SectionHeader("Playback"),
          ListTile(
            leading: const Icon(Icons.music_note),
            title: Text(AppLocalizations.of(context)!.audioService),
            onTap: () => Navigator.of(context).pushNamed(AudioServiceSettingsScreen.routeName),
          ),
          ListTile(
            leading: const Icon(Icons.compress),
            title: const Text("Streaming quality"),
            subtitle: const Text("Convert songs to a smaller format while streaming"),
            onTap: () => Navigator.of(context).pushNamed(TranscodingSettingsScreen.routeName),
          ),
          ListTile(
            leading: const Icon(Icons.equalizer_rounded),
            title: Text(AppLocalizations.of(context)!.volumeNormalizationSettingsTitle),
            onTap: () => Navigator.of(context).pushNamed(VolumeNormalizationSettingsScreen.routeName),
          ),
          ListTile(
            leading: const Icon(Icons.gesture),
            title: Text(AppLocalizations.of(context)!.interactions),
            onTap: () => Navigator.of(context).pushNamed(InteractionSettingsScreen.routeName),
          ),
          const _SectionHeader("Downloads"),
          ListTile(
            leading: const Icon(Icons.download),
            title: Text(AppLocalizations.of(context)!.downloadSettings),
            onTap: () => Navigator.of(context).pushNamed(DownloadsSettingsScreen.routeName),
          ),
          const _SectionHeader("Server"),
          ListTile(
            leading: const Icon(Icons.library_music),
            title: Text(AppLocalizations.of(context)!.selectMusicLibraries),
            subtitle: ref.watch(finampSettingsProvider.isOffline)
                ? Text(AppLocalizations.of(context)!.notAvailableInOfflineMode)
                : null,
            enabled: !ref.watch(finampSettingsProvider.isOffline),
            onTap: () => Navigator.of(context).pushNamed(ViewSelector.routeName),
          ),
          ListTile(
            leading: const Icon(Icons.wifi),
            title: Text(AppLocalizations.of(context)!.networkSettingsTitle),
            onTap: () => Navigator.of(context).pushNamed(NetworkSettingsScreen.routeName),
          ),
          ListTile(
            leading: const Icon(TablerIcons.cast),
            title: Text(AppLocalizations.of(context)!.playbackReportingSettingsTitle),
            onTap: () => Navigator.of(context).pushNamed(PlaybackReportingSettingsScreen.routeName),
          ),
          ListTile(
            leading: Icon(TablerIcons.access_point),
            title: Text(AppLocalizations.of(context)!.serverSharingMenuButtonTitle),
            onTap: () => showServerSharingPanel(context: context),
          ),
          ListTile(
            leading: Icon(TablerIcons.lock_bolt),
            title: Text(AppLocalizations.of(context)!.quickConnectAuthorizationMenuButtonTitle),
            onTap: () => showQuickConnectAuthorizationMenu(context: context),
          ),
          ListTile(
            leading: Icon(TablerIcons.certificate),
            title: Text(AppLocalizations.of(context)!.clientCertificate),
            subtitle: Text(
              !ClientCertificateInstaller.isSupported
                  ? AppLocalizations.of(context)!.clientCertificatesUnsupported
                  : ref.watch(finampSettingsProvider.clientCertificate) != null
                  ? AppLocalizations.of(context)!.clientCertificateInstalled
                  : AppLocalizations.of(context)!.clientCertificateUnavailable,
            ),
            enabled: ClientCertificateInstaller.isSupported,
            onTap: () => showClientCertificateMenu(context: context),
          ),
          const _SectionHeader("More"),
          ListTile(
            leading: const Icon(TablerIcons.accessible),
            title: Text(AppLocalizations.of(context)!.accessibility),
            onTap: () => Navigator.of(context).pushNamed(AccessibilitySettingsScreen.routeName),
          ),
          ListTile(
            leading: const Icon(TablerIcons.sparkles),
            title: Text(AppLocalizations.of(context)!.quickSettingsScreen),
            onTap: () => Navigator.of(
              context,
            ).pushNamed(QuickSettingsScreen.routeName, arguments: QuickSettingsScreen.fromSettingsScreen),
          ),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text("About Resonance"),
            subtitle: const Text("Version, source code and credits"),
            onTap: () => _showAbout(context),
          ),
          const LogoutListTile(),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 4),
      child: Text(
        title.toUpperCase(),
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: Theme.of(context).colorScheme.primary,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}
