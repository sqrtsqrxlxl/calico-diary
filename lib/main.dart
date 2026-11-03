import 'package:flutter/material.dart';
import 'app.dart';
import 'storage.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const KronoblokBootstrap());
}

class KronoblokBootstrap extends StatefulWidget {
  const KronoblokBootstrap({super.key});
  @override
  State<KronoblokBootstrap> createState() => _BootstrapState();
}

class _BootstrapState extends State<KronoblokBootstrap> {
  late Future<Journal> _journal = Journal.open();
  Journal? _opened;
  @override
  void dispose() {
    _opened?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Journal>(
    future: _journal,
    builder: (context, snapshot) {
      if (snapshot.hasData) {
        _opened = snapshot.data;
        return KronoblokApp(journal: snapshot.data!);
      }
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: appTheme,
        home: Scaffold(
          body: Center(
            child: snapshot.hasError
                ? Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.folder_off_outlined, size: 36),
                        const SizedBox(height: 16),
                        const Text('Could not open your data'),
                        const SizedBox(height: 8),
                        SelectableText('${snapshot.error}'),
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: () => setState(() {
                            _journal = Journal.open();
                          }),
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  )
                : const CircularProgressIndicator(),
          ),
        ),
      );
    },
  );
}
