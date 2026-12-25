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

class ToolboxApp extends StatelessWidget {
  const ToolboxApp({super.key, this.workspace});
  final AppWorkspace? workspace;
  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: paletteNotifier,
    builder: (context, palette, _) => MaterialApp(
      title: 'calico',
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
                  const Text(
                    'Theme',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.7,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Colours for every app. Your data is not touched.',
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
    label: option.name,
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
                      option.name,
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
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _followReminder();
  }

  /// Goes to Kronoblok if the app was opened by tapping its reminder.
  Future<void> _followReminder() async {
    if (workspace?.directory == null) return;
    if (await takeLaunchTarget() != PersonalApp.kronoblok.name) return;
    if (!mounted || current == PersonalApp.kronoblok) return;
    if (current != null) {
      // Leave another app only from its main screen: an open dialog or sheet
      // may hold something half typed.
      final navigator = Navigator.of(context);
      Route<void>? top;
      navigator.popUntil((route) {
        top = route;
        return true;
      });
      if (top is! PageRoute) return;
      navigator.pop();
      while (busy) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
        if (!mounted) return;
      }
    }
    await _open(PersonalApp.kronoblok);
  }

  Future<void> _load() async {
    try {
      final loaded = widget.initialWorkspace ?? await AppWorkspace.restore();
      if (!mounted) return;
      setState(() {
        workspace = loaded;
      });
      await _followReminder();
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
          title: Text('Which file should ${_names[app]} open?'),
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text(
                'Several were found in your data folder. '
                'Your choice is remembered for this folder.',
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
      if (app == PersonalApp.kronoblok) {
        final journal = await model.openJournal(path);
        if (!mounted) {
          journal.dispose();
          return;
        }
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (routeContext) => JournalHome(
              journal: journal,
              onApps: () => Navigator.pop(routeContext),
              onDataFolder: () {
                showFolders = true;
                Navigator.pop(routeContext);
              },
            ),
          ),
        );
        await Future<void>.delayed(const Duration(milliseconds: 300));
        journal.dispose();
      } else if (app == PersonalApp.tasks) {
        final controller = await model.openTasks(path);
        if (!mounted) {
          controller.dispose();
          return;
        }
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (routeContext) => Theme(
              data: tasks.plainTasksTheme,
              child: tasks.TaskHome(
                controller: controller,
                onApps: () => Navigator.pop(routeContext),
                onDataFolder: () {
                  showFolders = true;
                  Navigator.pop(routeContext);
                },
              ),
            ),
          ),
        );
        await Future<void>.delayed(const Duration(milliseconds: 300));
        controller.dispose();
      } else {
        final controller = await model.openMedia(path);
        if (!mounted) {
          controller.dispose();
          return;
        }
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (routeContext) => MediaLogHome(
              controller: controller,
              onApps: () => Navigator.pop(routeContext),
              onDataFolder: () {
                showFolders = true;
                Navigator.pop(routeContext);
              },
            ),
          ),
        );
        await Future<void>.delayed(const Duration(milliseconds: 300));
        controller.dispose();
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
      }
    }
    if (showFolders && mounted) await _folders();
  }

  static const _names = {
    PersonalApp.kronoblok: 'Kronoblok',
    PersonalApp.tasks: 'Plain Tasks',
    PersonalApp.media: 'MochaList',
  };
  static const _blurbs = {
    PersonalApp.kronoblok: 'Colour in your day, half an hour at a time',
    PersonalApp.tasks: 'A to-do list kept in one plain text file',
    PersonalApp.media: 'Books, films and shows to get to, and what you thought',
  };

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
          builder: (context) => Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(8, 4, 8, 24),
                  child: Row(
                    children: [
                      ToolboxMark(size: 34),
                      SizedBox(width: 14),
                      Text(
                        'calico',
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.7,
                        ),
                      ),
                    ],
                  ),
                ),
                SoftCard(
                  onTap: busy
                      ? null
                      : () {
                          Navigator.pop(context);
                          _folders();
                        },
                  padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: roseWash,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.folder_rounded,
                          color: accent,
                          size: 21,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Data folder',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              folder ?? 'Not chosen yet',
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
                ),
                const SizedBox(height: 12),
                SoftCard(
                  key: const ValueKey('theme-card'),
                  onTap: () {
                    Navigator.pop(context);
                    showThemePicker(this.context);
                  },
                  padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: roseWash,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.palette_rounded,
                          color: accent,
                          size: 21,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Theme',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              palette.name,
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
                ),
                const Spacer(),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8),
                  child: Text(
                    'Your files stay in your folder, as plain text and JSON.',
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
            constraints: const BoxConstraints(maxWidth: 560),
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
                                    '${longWeekdays[now.weekday - 1]}, ${now.day} ${months[now.month - 1]}',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: accent,
                                    ),
                                  ),
                                ),
                                const Text(
                                  'Home',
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
                          Builder(
                            builder: (context) => PebbleButton(
                              tooltip: 'Menu',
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
                                  'Choose where your data lives',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    color: burgundy,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Pick one folder, such as one you sync between '
                                  'devices. Each app keeps its own file inside '
                                  'it, and files already there are opened as '
                                  'they are.',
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
                                  label: const Text('Choose data folder'),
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
                            actionLabel: 'Dismiss',
                            onAction: () => setState(() {
                              error = null;
                            }),
                          ),
                        ),
                      _AppCard(
                        title: 'Kronoblok',
                        subtitle: _blurbs[PersonalApp.kronoblok]!,
                        icon: Icons.grid_view_rounded,
                        color: kronoblokColor,
                        onTap: busy ? null : () => _open(PersonalApp.kronoblok),
                      ),
                      const SizedBox(height: 14),
                      _AppCard(
                        title: 'Plain Tasks',
                        subtitle: _blurbs[PersonalApp.tasks]!,
                        icon: Icons.check_rounded,
                        color: tasksColor,
                        onTap: busy ? null : () => _open(PersonalApp.tasks),
                      ),
                      const SizedBox(height: 14),
                      _AppCard(
                        title: 'MochaList',
                        subtitle: _blurbs[PersonalApp.media]!,
                        icon: Icons.local_cafe_rounded,
                        color: mochaColor,
                        onTap: busy ? null : () => _open(PersonalApp.media),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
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
    padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
    child: Row(
      children: [
        Container(
          width: 58,
          height: 58,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          child: Icon(icon, color: Colors.white, size: 27),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 13.5, height: 1.35, color: muted),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            shape: BoxShape.circle,
          ),
          child: Icon(Icons.arrow_forward_rounded, size: 18, color: color),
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
            const Text(
              'Data folder',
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
                        ? 'Choose folder'
                        : 'Change folder',
                  ),
                ),
                const SizedBox(width: 12),
                if (widget.workspace.directory != null)
                  IconButton(
                    tooltip: 'Reload folder',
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
                  ? const EmptyState(
                      icon: Icons.folder_open,
                      title: 'No folder chosen',
                      detail:
                          'Choose the folder that holds your data, or an '
                          'empty one to start fresh.',
                    )
                  : widget.workspace.entries.isEmpty
                  ? const EmptyState(
                      icon: Icons.inbox_outlined,
                      title: 'This folder is empty',
                      detail:
                          'Opening an app creates its file here the first '
                          'time.',
                    )
                  : ListView(children: _tree('')),
            ),
          ],
        ),
      ),
    ),
  );
}
