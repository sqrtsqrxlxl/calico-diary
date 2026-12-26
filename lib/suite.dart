import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'app.dart';
import 'portable.dart';
import 'reminder.dart';
import 'workspace.dart';
import 'apps/plain_tasks/main.dart' as tasks;
import 'apps/media_log/view.dart';
import 'apps/daymark/view.dart';
import 'apps/tally/view.dart';
import 'apps/meigen/view.dart';
import 'tool_page.dart';
import 'weekend/view.dart';

class ToolboxApp extends StatelessWidget {
  const ToolboxApp({super.key, this.workspace});
  final AppWorkspace? workspace;
  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: paletteNotifier,
    builder: (context, palette, _) => MaterialApp(
      title: appName,
      locale: language.locale,
      supportedLocales: toolboxLocales,
      debugShowCheckedModeBanner: false,
      theme: appTheme,
      localizationsDelegates: toolboxLocalizations,
      builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: palette.dark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
        child: child!,
      ),
      home: AppLibrary(initialWorkspace: workspace),
    ),
  );
}

/// Where the chosen theme is remembered on this device.
Future<File> _themeFile() async =>
    File('${(await appSupportDirectory()).path}/theme.json');

/// Puts back the theme chosen last time. Lavender Haze if none was.
Future<void> restorePalette() async {
  try {
    final file = await _themeFile();
    if (!await file.exists()) return;
    final config = jsonDecode(await file.readAsString());
    if (config is Map) setPalette(paletteById(config['theme'] as String?));
  } catch (_) {
    // An unreadable theme file only costs the choice, never the app.
  }
}

/// Switches to [next] and remembers it.
Future<void> choosePalette(ToolboxPalette next) async {
  setPalette(next);
  try {
    await saveDeviceSettings(await _themeFile(), {'theme': next.id});
  } catch (_) {
    // The theme still applies for this session.
  }
}

/// A sheet with every theme as a card of swatches; tapping one applies it.
Future<void> showThemePicker(BuildContext context) => showModalBottomSheet(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (_) => const ThemePicker(),
);

class ThemePicker extends StatelessWidget {
  const ThemePicker({super.key});
  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: paletteNotifier,
    builder: (context, current, _) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: .82,
      maxChildSize: .94,
      builder: (context, scroll) => CustomScrollView(
        controller: scroll,
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(22, 0, 22, 4),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr.homeTheme,
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.7,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    tr.homeOnePaletteForAllSixTools,
                    style: TextStyle(fontSize: 14, color: muted),
                  ),
                  const SizedBox(height: 14),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 220,
                mainAxisExtent: 150,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
              ),
              delegate: SliverChildListDelegate([
                for (final option in toolboxPalettes)
                  _ThemeTile(
                    option: option,
                    selected: option.id == current.id,
                    onTap: () => choosePalette(option),
                  ),
              ]),
            ),
          ),
        ],
      ),
    ),
  );
}

/// One theme in the picker, drawn in its own colours so it previews itself.
class _ThemeTile extends StatelessWidget {
  const _ThemeTile({
    required this.option,
    required this.selected,
    required this.onTap,
  });
  final ToolboxPalette option;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: option.label,
    child: Material(
      key: ValueKey('theme-${option.id}'),
      color: option.paper,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: selected ? accent : option.sandDeep,
          width: selected ? 2.4 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  for (final color in [
                    option.sand,
                    option.accent,
                    option.third,
                    option.primary,
                  ])
                    Expanded(
                      child: Container(
                        height: 30,
                        margin: const EdgeInsets.only(right: 4),
                        decoration: BoxDecoration(
                          color: color,
                          borderRadius: BorderRadius.circular(9),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      option.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: option.ink,
                      ),
                    ),
                  ),
                  if (selected)
                    Icon(
                      Icons.check_circle_rounded,
                      size: 20,
                      color: option.accent,
                    ),
                ],
              ),
              const SizedBox(height: 2),
              Expanded(
                child: Text(
                  option.blurb,
                  maxLines: 3,
                  overflow: TextOverflow.fade,
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.3,
                    color: option.muted,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// A sheet with the interface languages; tapping one applies it at once.
Future<void> showLanguagePicker(BuildContext context) => showModalBottomSheet(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (_) => const LanguagePicker(),
);

class LanguagePicker extends StatelessWidget {
  const LanguagePicker({super.key});
  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 0, 6, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr.language,
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.7,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  tr.languageNote,
                  style: TextStyle(fontSize: 14, color: muted),
                ),
              ],
            ),
          ),
          for (final option in [null, ...Language.values])
            ListTile(
              key: ValueKey('language-${option?.id ?? 'system'}'),
              contentPadding: const EdgeInsets.symmetric(horizontal: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              selected: option == chosenLanguage,
              title: Text(
                option?.label ?? tr.languageSystem,
                style: TextStyle(
                  fontFamilyFallback: switch (option) {
                    Language.japanese => const ['Calico Rounded JP'],
                    Language.chinese => const ['Calico Rounded SC'],
                    _ => null,
                  },
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              trailing: option == chosenLanguage
                  ? Icon(Icons.check_circle_rounded, size: 20, color: accent)
                  : null,
              onTap: () => chooseLanguage(option),
            ),
        ],
      ),
    ),
  );
}

class AppLibrary extends StatefulWidget {
  const AppLibrary({super.key, this.initialWorkspace});
  final AppWorkspace? initialWorkspace;
  @override
  State<AppLibrary> createState() => _AppLibraryState();
}

class _AppLibraryState extends State<AppLibrary> with WidgetsBindingObserver {
  AppWorkspace? workspace;

  /// The app on screen, or null on Home.
  PersonalApp? current;
  String? error;
  bool busy = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    workspace?.weekend.rest();
    super.dispose();
  }

  /// The device's own language changed; follow it unless one was chosen here.
  @override
  void didChangeLocales(List<Locale>? locales) => setLanguage(chosenLanguage);

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    _followLaunch();
    _publish();
  }

  /// Goes where a tapped reminder or home-screen widget points: Kronoblok, or
  /// one entry of another app, written as `daymark/<ID>`.
  Future<void> _followLaunch() async {
    if (workspace?.directory == null) return;
    final target = await takeLaunchTarget();
    final app = PersonalApp.values
        .where((app) => app.name == target?.split('/').first)
        .firstOrNull;
    if (target == null || app == null || !mounted) return;
    if (current == app) {
      launchEntry.value = target;
      return;
    }
    if (current != null) {
      // Leave another app only from one of its screens: an open dialog or
      // sheet may hold something half typed.
      final navigator = Navigator.of(context);
      if (topRoute(navigator) is! PageRoute) return;
      navigator.popUntil((route) => route.isFirst);
      while (busy) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
        if (!mounted) return;
      }
    }
    // Picked up by the app once it is on screen.
    launchEntry.value = target.contains('/') ? target : null;
    await _open(app);
  }

  /// Brings out any issue of the newspaper that is due, in the background.
  void _publish() {
    final model = workspace;
    if (model?.directory == null) return;
    unawaited(model!.weekend.publish(model.weekendSources));
  }

  Future<void> _newspaper() async {
    if (busy || workspace == null) return;
    if (workspace!.directory == null) {
      await _folders();
      if (!mounted || workspace!.directory == null) return;
    }
    final model = workspace!;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => WeekendPage(
          desk: model.weekend,
          sources: model.weekendSources,
          onHome: () => Navigator.pop(context),
        ),
      ),
    );
  }

  Future<void> _load() async {
    try {
      final loaded = widget.initialWorkspace ?? await AppWorkspace.restore();
      if (!mounted) return;
      setState(() {
        workspace = loaded;
      });
      _publish();
      await _followLaunch();
    } catch (e) {
      final support = await appSupportDirectory();
      if (!mounted) return;
      setState(() {
        error = describeError(e);
        workspace = AppWorkspace(
          settingsFile: File('${support.path}/workspace.json'),
          support: support,
        );
      });
    }
  }

  Future<void> _folders() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => DataFolderBrowser(workspace: workspace!),
    );
    if (mounted) {
      setState(() {
        error = null;
      });
    }
  }

  Future<void> _open(PersonalApp app) async {
    if (busy || workspace == null) return;
    if (workspace!.directory == null) {
      await _folders();
      if (!mounted) return;
      if (workspace!.directory == null) return;
    }
    final model = workspace!;
    String? path = model.bindings[app];
    if (path == null && model.candidates[app]!.length > 1) {
      path = await showDialog<String>(
        context: context,
        builder: (context) => SimpleDialog(
          title: Text(tr.homeWhichFileShouldOpen(app: _names[app]!)),
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text(
                tr.homeSeveralFilesWereFoundYourChoice,
                style: TextStyle(fontSize: 13, height: 1.4, color: muted),
              ),
            ),
            for (final candidate in model.candidates[app]!)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(context, candidate),
                child: Row(
                  children: [
                    Icon(
                      Icons.insert_drive_file_outlined,
                      size: 18,
                      color: muted,
                    ),
                    const SizedBox(width: 12),
                    Expanded(child: Text(candidate)),
                  ],
                ),
              ),
          ],
        ),
      );
      if (path == null) return;
    }
    path ??= model.candidates[app]!.firstOrNull ?? model.defaultPath(app);
    setState(() {
      busy = true;
      current = app;
      error = null;
    });
    var showFolders = false;
    try {
      /// Shows an app until it is left, then lets go of its file once the
      /// closing animation no longer draws from it.
      Future<void> show(
        ChangeNotifier controller,
        Widget Function(VoidCallback onApps, VoidCallback onDataFolder) home,
      ) async {
        if (mounted) {
          await Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (routeContext) =>
                  home(() => Navigator.pop(routeContext), () {
                    showFolders = true;
                    Navigator.pop(routeContext);
                  }),
            ),
          );
          // An offer to undo means nothing once its app is closed.
          if (mounted) ScaffoldMessenger.of(context).hideCurrentSnackBar();
          await Future<void>.delayed(const Duration(milliseconds: 300));
        }
        controller.dispose();
      }

      switch (app) {
        case PersonalApp.kronoblok:
          final journal = await model.openJournal(path);
          await show(
            journal,
            (onApps, onDataFolder) => JournalHome(
              journal: journal,
              onApps: onApps,
              onDataFolder: onDataFolder,
            ),
          );
        case PersonalApp.tasks:
          final controller = await model.openTasks(path);
          await show(
            controller,
            (onApps, onDataFolder) => Theme(
              data: tasks.plainTasksTheme,
              child: tasks.TaskHome(
                controller: controller,
                onApps: onApps,
                onDataFolder: onDataFolder,
              ),
            ),
          );
        case PersonalApp.media:
          final controller = await model.openMedia(path);
          await show(
            controller,
            (onApps, onDataFolder) => MediaLogHome(
              controller: controller,
              onApps: onApps,
              onDataFolder: onDataFolder,
            ),
          );
        case PersonalApp.daymark:
          final controller = await model.openDaymark(path);
          await show(
            controller,
            (onApps, onDataFolder) => DaymarkHome(
              controller: controller,
              onApps: onApps,
              onDataFolder: onDataFolder,
            ),
          );
          // A picture left behind does no harm, so this never gets in the way.
          await controller.tidyImages().catchError((Object _) {});
        case PersonalApp.tally:
          final controller = await model.openTally(path);
          await show(
            controller,
            (onApps, onDataFolder) => TallyHome(
              controller: controller,
              onApps: onApps,
              onDataFolder: onDataFolder,
            ),
          );
        case PersonalApp.meigen:
          final controller = await model.openMeigen(path);
          await show(
            controller,
            (onApps, onDataFolder) => MeigenHome(
              controller: controller,
              onApps: onApps,
              onDataFolder: onDataFolder,
            ),
          );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          error = describeError(e);
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          busy = false;
          current = null;
        });
        _publish();
      }
    }
    if (showFolders && mounted) await _folders();
  }

  static const _names = {
    PersonalApp.kronoblok: 'Kronoblok',
    PersonalApp.tasks: 'Plain Tasks',
    PersonalApp.media: 'MochaList',
    PersonalApp.daymark: 'Daymark',
    PersonalApp.tally: 'Tally',
    PersonalApp.meigen: 'Meigen',
  };
  static Map<PersonalApp, String> get _blurbs => {
    PersonalApp.kronoblok: tr.homeKronoblok,
    PersonalApp.tasks: tr.homePlainTasks,
    PersonalApp.media: tr.homeMochaList,
    PersonalApp.daymark: tr.homeDaymark,
    PersonalApp.tally: tr.homeTally,
    PersonalApp.meigen: tr.homeMeigen,
  };
  static const _icons = {
    PersonalApp.kronoblok: Icons.grid_view_rounded,
    PersonalApp.tasks: Icons.check_rounded,
    PersonalApp.media: Icons.local_cafe_rounded,
    PersonalApp.daymark: Icons.event_rounded,
    PersonalApp.tally: Icons.exposure_rounded,
    PersonalApp.meigen: Icons.format_quote_rounded,
  };
  static Map<PersonalApp, Color> get _colours => {
    PersonalApp.kronoblok: kronoblokColor,
    PersonalApp.tasks: tasksColor,
    PersonalApp.media: mochaColor,
    PersonalApp.daymark: daymarkColor,
    PersonalApp.tally: tallyColor,
    PersonalApp.meigen: meigenColor,
  };

  /// One setting in the side menu, with what it is set to.
  Widget _setting({
    Key? key,
    required IconData icon,
    required String title,
    required String value,
    required VoidCallback? onTap,
  }) => SoftCard(
    key: key,
    onTap: onTap,
    padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
    child: Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(color: roseWash, shape: BoxShape.circle),
          child: Icon(icon, color: accent, size: 21),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 13, color: muted),
              ),
            ],
          ),
        ),
        Icon(Icons.chevron_right_rounded, color: muted),
      ],
    ),
  );

  /// The side menu: the app's own name and its settings.
  Widget _menu(AppWorkspace model) {
    final folder = model.directory?.label
        .split(RegExp(r'[\\/]'))
        .lastWhere(
          (part) => part.isNotEmpty,
          orElse: () => model.directory!.label,
        );
    return Drawer(
      width: 310,
      child: SafeArea(
        child: Builder(
          builder: (context) => FillOrScroll(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 4, 8, 24),
                  child: Row(
                    children: [
                      const ToolboxMark(size: 34),
                      const SizedBox(width: 14),
                      Text(
                        appName,
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.7,
                        ),
                      ),
                    ],
                  ),
                ),
                _setting(
                  icon: Icons.folder_rounded,
                  title: tr.commonDataFolder,
                  value: folder ?? tr.homeNotChosenYet,
                  onTap: busy
                      ? null
                      : () {
                          Navigator.pop(context);
                          _folders();
                        },
                ),
                const SizedBox(height: 12),
                _setting(
                  key: const ValueKey('theme-card'),
                  icon: Icons.palette_rounded,
                  title: tr.homeTheme,
                  value: palette.label,
                  onTap: () {
                    Navigator.pop(context);
                    showThemePicker(this.context);
                  },
                ),
                const SizedBox(height: 12),
                _setting(
                  key: const ValueKey('language-card'),
                  icon: Icons.translate_rounded,
                  title: tr.language,
                  value: chosenLanguage?.label ?? tr.languageSystem,
                  onTap: () {
                    Navigator.pop(context);
                    showLanguagePicker(this.context);
                  },
                ),
                const Spacer(),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8),
                  child: Text(
                    tr.homeYourFilesStayInYourFolder,
                    style: TextStyle(fontSize: 12.5, color: muted, height: 1.4),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final model = workspace;
    final now = DateTime.now();
    return Scaffold(
      endDrawer: model == null ? null : _menu(model),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: model == null
                ? const Center(child: CircularProgressIndicator())
                : ListView(
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.only(left: 2),
                                  child: Text(
                                    weekdayAndDay(now),
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: accent,
                                    ),
                                  ),
                                ),
                                Text(
                                  tr.homeHome,
                                  style: TextStyle(
                                    fontSize: 38,
                                    height: 1.15,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -1.2,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          PebbleButton(
                            tooltip: weekendTitle,
                            onPressed: _newspaper,
                            icon: Icons.newspaper_rounded,
                          ),
                          Builder(
                            builder: (context) => PebbleButton(
                              tooltip: tr.homeMenu,
                              onPressed: () =>
                                  Scaffold.of(context).openEndDrawer(),
                              icon: Icons.menu_rounded,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(
                        height: 22,
                        child: busy
                            ? const Align(
                                child: LinearProgressIndicator(minHeight: 2),
                              )
                            : null,
                      ),
                      if (model.directory == null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: SoftCard(
                            color: roseWash,
                            shadow: false,
                            padding: const EdgeInsets.all(22),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  tr.homeChooseWhereYourDataLives,
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    color: burgundy,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  tr.storageIntro,
                                  style: TextStyle(
                                    fontSize: 14,
                                    height: 1.45,
                                    color: ink,
                                  ),
                                ),
                                const SizedBox(height: 18),
                                FilledButton.icon(
                                  onPressed: busy ? null : _folders,
                                  icon: const Icon(
                                    Icons.folder_open_rounded,
                                    size: 19,
                                  ),
                                  label: Text(tr.homeChooseDataFolder),
                                ),
                              ],
                            ),
                          ),
                        ),
                      if (error != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: ErrorBanner(
                            message: error!,
                            actionLabel: tr.homeDismiss,
                            onAction: () => setState(() {
                              error = null;
                            }),
                          ),
                        ),
                      _AppGrid(
                        children: [
                          for (final app in PersonalApp.values)
                            _AppCard(
                              title: _names[app]!,
                              subtitle: _blurbs[app]!,
                              icon: _icons[app]!,
                              color: _colours[app]!,
                              onTap: busy ? null : () => _open(app),
                            ),
                        ],
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

/// The apps in rows of two on a phone. Wide windows fit three to a row, and
/// very large text gets a row for each app rather than broken words.
class _AppGrid extends StatelessWidget {
  const _AppGrid({required this.children});
  final List<Widget> children;
  static const _gap = 14.0;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final scale = MediaQuery.textScalerOf(context).scale(20) / 20;
      final columns = ((constraints.maxWidth + _gap) / (145 * scale + _gap))
          .floor()
          .clamp(1, constraints.maxWidth >= 620 ? 3 : 2);
      return Column(
        children: [
          for (var i = 0; i < children.length; i += columns) ...[
            if (i > 0) const SizedBox(height: _gap),
            // As tall as its tallest card, so nothing is ever cut off.
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var c = 0; c < columns; c++) ...[
                    if (c > 0) const SizedBox(width: _gap),
                    Expanded(
                      child: i + c < children.length
                          ? children[i + c]
                          : const SizedBox(),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      );
    },
  );
}

class _AppCard extends StatelessWidget {
  const _AppCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    this.onTap,
  });
  final String title, subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => SoftCard(
    onTap: onTap,
    radius: 28,
    padding: const EdgeInsets.fromLTRB(16, 18, 14, 18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 54,
          height: 54,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          child: Icon(icon, color: Colors.white, size: 26),
        ),
        const SizedBox(height: 14),
        Text(
          title,
          style: const TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.4,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          subtitle,
          style: TextStyle(fontSize: 13, height: 1.35, color: muted),
        ),
      ],
    ),
  );
}

class DataFolderBrowser extends StatefulWidget {
  const DataFolderBrowser({super.key, required this.workspace});
  final AppWorkspace workspace;
  @override
  State<DataFolderBrowser> createState() => _DataFolderBrowserState();
}

class _DataFolderBrowserState extends State<DataFolderBrowser> {
  bool busy = false;
  String? error;
  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await action();
    } catch (e) {
      if (mounted) {
        setState(() {
          error = describeError(e);
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          busy = false;
        });
      }
    }
  }

  /// The app that opens this file, if one does.
  String? _owner(String path) {
    final model = widget.workspace;
    for (final app in PersonalApp.values) {
      final found = model.candidates[app]!;
      if (model.bindings[app] == path ||
          (model.bindings[app] == null &&
              found.length == 1 &&
              found.single == path)) {
        return _AppLibraryState._names[app];
      }
    }
    return null;
  }

  List<Widget> _tree(String parent) {
    final entries = widget.workspace.entries.where(
      (entry) => entry.path.contains('/')
          ? entry.path.substring(0, entry.path.lastIndexOf('/')) == parent
          : parent.isEmpty,
    );
    return [
      for (final entry in entries)
        entry.isDirectory
            ? ExpansionTile(
                key: PageStorageKey(entry.path),
                leading: const Icon(Icons.folder_outlined, size: 20),
                title: Text(entry.name),
                childrenPadding: const EdgeInsets.only(left: 18),
                children: _tree(entry.path),
              )
            : ListTile(
                dense: true,
                leading: const Icon(Icons.insert_drive_file_outlined, size: 18),
                title: Text(entry.name),
                trailing: _owner(entry.path) == null
                    ? null
                    : Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: ShapeDecoration(
                          color: roseWash,
                          shape: StadiumBorder(),
                        ),
                        child: Text(
                          _owner(entry.path)!,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: burgundy,
                          ),
                        ),
                      ),
              ),
    ];
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.75,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 6, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tr.commonDataFolder,
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.7,
              ),
            ),
            const SizedBox(height: 8),
            if (widget.workspace.directory != null)
              SelectableText(
                widget.workspace.directory!.label,
                style: TextStyle(fontSize: 13, color: muted),
              ),
            const SizedBox(height: 14),
            Row(
              children: [
                FilledButton.icon(
                  onPressed: busy
                      ? null
                      : () => _run(() async {
                          final folder = await DataDirectory.pick();
                          if (folder != null) {
                            await widget.workspace.use(folder);
                          }
                        }),
                  icon: const Icon(Icons.folder_open, size: 18),
                  label: Text(
                    widget.workspace.directory == null
                        ? tr.commonChooseFolder
                        : tr.homeChangeFolder,
                  ),
                ),
                const SizedBox(width: 12),
                if (widget.workspace.directory != null)
                  IconButton(
                    tooltip: tr.homeReloadFolder,
                    onPressed: busy
                        ? null
                        : () => _run(widget.workspace.rescan),
                    icon: const Icon(Icons.refresh),
                  ),
              ],
            ),
            if (error != null) ErrorBanner(message: error!),
            const SizedBox(height: 12),
            if (busy) const LinearProgressIndicator(minHeight: 2),
            Expanded(
              child: widget.workspace.directory == null
                  ? EmptyState(
                      icon: Icons.folder_open,
                      title: tr.homeNoFolderChosen,
                      detail: tr.homeChooseTheFolderWithYourData,
                    )
                  : widget.workspace.entries.isEmpty
                  ? EmptyState(
                      icon: Icons.inbox_outlined,
                      title: tr.homeThisFolderIsEmpty,
                      detail: tr.storageFirstUse,
                    )
                  : ListView(children: _tree('')),
            ),
          ],
        ),
      ),
    ),
  );
}
