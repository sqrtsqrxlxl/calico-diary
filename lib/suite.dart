import 'dart:io';
import 'package:flutter/material.dart';
import 'app.dart';
import 'portable.dart';
import 'workspace.dart';
import 'apps/plain_tasks/main.dart' as tasks;
import 'apps/media_log/view.dart';

class ToolboxApp extends StatelessWidget {
  const ToolboxApp({super.key, this.workspace});
  final AppWorkspace? workspace;
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Toolbox',
    debugShowCheckedModeBanner: false,
    theme: appTheme,
    home: AppLibrary(initialWorkspace: workspace),
  );
}

class AppLibrary extends StatefulWidget {
  const AppLibrary({super.key, this.initialWorkspace});
  final AppWorkspace? initialWorkspace;
  @override
  State<AppLibrary> createState() => _AppLibraryState();
}

class _AppLibraryState extends State<AppLibrary> {
  AppWorkspace? workspace;
  String? error;
  bool busy = false;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final loaded = widget.initialWorkspace ?? await AppWorkspace.restore();
      if (!mounted) return;
      setState(() {
        workspace = loaded;
      });
    } catch (e) {
      final support = await appSupportDirectory();
      if (!mounted) return;
      setState(() {
        error = '$e';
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
          title: const Text('Open data file'),
          children: [
            for (final candidate in model.candidates[app]!)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(context, candidate),
                child: Text(candidate),
              ),
          ],
        ),
      );
      if (path == null) return;
    }
    path ??= model.candidates[app]!.firstOrNull ?? model.defaultPath(app);
    setState(() {
      busy = true;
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
          error = '$e';
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          busy = false;
        });
      }
    }
    if (showFolders && mounted) await _folders();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: workspace == null
                ? const Center(child: CircularProgressIndicator())
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.apps_rounded, size: 27),
                          const SizedBox(width: 10),
                          const Expanded(
                            child: Text(
                              'Toolbox',
                              style: TextStyle(
                                fontSize: 27,
                                fontWeight: FontWeight.w600,
                                letterSpacing: -0.7,
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Data folder',
                            onPressed: busy ? null : _folders,
                            icon: const Icon(Icons.folder_outlined),
                          ),
                        ],
                      ),
                      const SizedBox(height: 30),
                      if (workspace!.directory == null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 24),
                          child: FilledButton.icon(
                            onPressed: _folders,
                            icon: const Icon(Icons.folder_open),
                            label: const Text('Choose data folder'),
                          ),
                        ),
                      if (error != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 20),
                          child: Text(
                            error!,
                            style: const TextStyle(color: accent),
                          ),
                        ),
                      Expanded(
                        child: ListView(
                          children: [
                            _AppCard(
                              title: 'Kronoblok',
                              icon: Icons.grid_view_rounded,
                              color: accent,
                              onTap: busy
                                  ? null
                                  : () => _open(PersonalApp.kronoblok),
                            ),
                            const SizedBox(height: 14),
                            _AppCard(
                              title: 'Plain Tasks',
                              icon: Icons.checklist_rounded,
                              color: const Color(0xff486d59),
                              onTap: busy
                                  ? null
                                  : () => _open(PersonalApp.tasks),
                            ),
                            const SizedBox(height: 14),
                            _AppCard(
                              title: 'MochaList',
                              icon: Icons.local_library_outlined,
                              color: const Color(0xff7181a4),
                              onTap: busy
                                  ? null
                                  : () => _open(PersonalApp.media),
                            ),
                          ],
                        ),
                      ),
                      if (busy) const LinearProgressIndicator(minHeight: 2),
                    ],
                  ),
          ),
        ),
      ),
    ),
  );
}

class _AppCard extends StatelessWidget {
  const _AppCard({
    required this.title,
    required this.icon,
    required this.color,
    this.onTap,
  });
  final String title;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: const BorderSide(color: line),
    ),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color),
            ),
            const SizedBox(width: 18),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const Icon(Icons.chevron_right, color: muted),
          ],
        ),
      ),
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
          error = '$e';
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
              style: TextStyle(fontSize: 25, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 16),
            if (widget.workspace.directory != null)
              SelectableText(
                widget.workspace.directory!.label,
                style: const TextStyle(fontSize: 13, color: muted),
              ),
            const SizedBox(height: 18),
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
            if (error != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(error!, style: const TextStyle(color: accent)),
              ),
            const SizedBox(height: 12),
            if (busy) const LinearProgressIndicator(minHeight: 2),
            Expanded(child: ListView(children: _tree(''))),
          ],
        ),
      ),
    ),
  );
}
