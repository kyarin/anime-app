import 'package:material_ui/material_ui.dart';

import 'catalog.dart';
import 'home_page.dart';
import 'series_page.dart';
import 'welcome_page.dart';

void main() => runApp(const MyApp());

class MyApp extends StatefulWidget {
  const MyApp({super.key, this.load = Catalog.load});
  final Future<Catalog> Function() load;

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  Future<Catalog>? catalog;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'peaknik',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF100F17),
      ),
      home: const WelcomePage(),
      onGenerateRoute: (settings) {
        final path = Uri.parse(settings.name!).pathSegments;
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (context) => StatefulBuilder(
            builder: (context, refresh) => FutureBuilder<Catalog>(
              future: catalog ??= widget.load(),
              builder: (context, state) {
                if (state.hasError) {
                  return Scaffold(
                    appBar: AppBar(),
                    body: Center(
                      child: FilledButton(
                        onPressed: () => refresh(() => catalog = widget.load()),
                        child: const Text('Couldn’t load catalog. Retry'),
                      ),
                    ),
                  );
                }
                final data = state.data;
                if (data == null) {
                  return const Scaffold(
                    body: Center(child: CircularProgressIndicator()),
                  );
                }
                if (data.shows.isEmpty) {
                  return Scaffold(
                    appBar: AppBar(),
                    body: const Center(child: Text('No published anime yet.')),
                  );
                }
                if (path.length == 1 && path.first == 'home') {
                  return HomePage(catalog: data);
                }
                if (path.length >= 2 && path.first == 'home') {
                  final show = data.shows
                      .where((s) => s.id.toString() == path[1])
                      .firstOrNull;
                  if (show != null) {
                    if (path.length == 2) return SeriesPage(show: show);
                    final episode = show.episodes
                        .where((e) => e.key == path.last)
                        .firstOrNull;
                    if (path.length == 3 && episode != null) {
                      return SeriesPage(show: show, selected: episode);
                    }
                  }
                }
                return Scaffold(
                  appBar: AppBar(),
                  body: const Center(
                    child: Text('This title or episode is unavailable.'),
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }
}
