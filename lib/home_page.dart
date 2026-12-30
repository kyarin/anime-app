import 'package:material_ui/material_ui.dart';

import 'catalog.dart';
import 'series_page.dart';

const _background = Color(0xFF100F17);
const _accent = Color(0xFFD7C1FA);
const _muted = Color(0xFFC3B9CE);

class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.catalog});
  final Catalog catalog;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  String? genre;
  List<Anime> get trending => widget.catalog.shows;
  final search = TextEditingController();
  final carousel = ScrollController();
  final sections = List.generate(3, (_) => GlobalKey());
  static const labels = ['Home', 'Trending', 'Latest episodes'];

  @override
  void dispose() {
    search.dispose();
    carousel.dispose();
    super.dispose();
  }

  void jump(int index) {
    FocusScope.of(context).unfocus();
    setState(() {
      search.clear();
      genre = null;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = sections[index].currentContext;
      if (target != null) {
        Scrollable.ensureVisible(
          target,
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Widget navigation(bool compact) {
    final field = TextField(
      controller: search,
      onChanged: (_) => setState(() {}),
      decoration: InputDecoration(
        hintText: 'Search anime',
        prefixIcon: const Icon(Icons.search, size: 21),
        suffixIcon: search.text.isEmpty
            ? null
            : IconButton(
                tooltip: 'Clear search',
                onPressed: () => jump(0),
                icon: const Icon(Icons.close),
              ),
        filled: true,
        fillColor: const Color(0xFF211F2A),
        isDense: true,
        border: OutlineInputBorder(
          borderSide: BorderSide.none,
          borderRadius: BorderRadius.circular(24),
        ),
      ),
    );
    final filters = PopupMenuButton<String>(
      tooltip: 'Filter by genre',
      icon: Icon(Icons.tune, color: genre == null ? _muted : _accent),
      onSelected: (value) =>
          setState(() => genre = value.isEmpty ? null : value),
      itemBuilder: (_) => [
        const PopupMenuItem(value: '', child: Text('All genres')),
        for (final item in widget.catalog.genres)
          CheckedPopupMenuItem(
            value: item,
            checked: genre == item,
            child: Text(item),
          ),
      ],
    );
    return Column(
      children: [
        Row(
          children: [
            const BackButton(),
            const Icon(Icons.auto_awesome, color: _accent, size: 21),
            const SizedBox(width: 8),
            const Flexible(
              flex: 5,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  'peaknik',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 24,
                    letterSpacing: -1,
                  ),
                ),
              ),
            ),
            if (compact) ...[
              const Spacer(),
              PopupMenuButton<int>(
                tooltip: 'Browse sections',
                icon: const Icon(Icons.menu),
                onSelected: jump,
                itemBuilder: (_) => [
                  for (int i = 0; i < labels.length; i++)
                    PopupMenuItem(value: i, child: Text(labels[i])),
                ],
              ),
            ] else ...[
              const SizedBox(width: 32),
              for (int i = 0; i < labels.length; i++)
                TextButton(
                  onPressed: () => jump(i),
                  child: Text(labels[i], style: const TextStyle(color: _muted)),
                ),
              const Spacer(),
              SizedBox(width: 240, child: field),
              filters,
            ],
          ],
        ),
        if (compact)
          Row(
            children: [
              Expanded(child: field),
              filters,
            ],
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final inset = width < 700 ? 18.0 : width * .05;
    final query = search.text.trim().toLowerCase();
    final browsing = query.isEmpty && genre == null;
    final matches = trending.where(
      (show) =>
          show.title.toLowerCase().contains(query) &&
          (genre == null || show.genres.contains(genre)),
    );
    return Scaffold(
      backgroundColor: _background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.symmetric(horizontal: inset, vertical: 10),
              child: navigation(
                width < 880 || MediaQuery.textScalerOf(context).scale(16) > 19,
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                key: ValueKey(browsing),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (browsing)
                      _Banner(
                        featured: widget.catalog.featured,
                        key: sections[0],
                        inset: inset,
                      ),
                    Padding(
                      padding: EdgeInsets.fromLTRB(inset, 12, inset, 42),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (browsing) ...[
                            trendingRow(width, inset),
                            const SizedBox(height: 24),
                            Text(
                              'Latest episodes',
                              key: sections[2],
                              style: _heading,
                            ),
                            const SizedBox(height: 12),
                            for (final item in widget.catalog.latest.take(4))
                              _ShowRow(item.show, episode: item.episode),
                            if (widget.catalog.latest.isEmpty)
                              const Text('No dated episodes yet.'),
                          ] else ...[
                            if (genre != null)
                              InputChip(
                                label: Text(genre!),
                                onDeleted: () => setState(() => genre = null),
                              ),
                            const Text('Search results', style: _heading),
                            if (matches.isEmpty)
                              const Padding(
                                padding: EdgeInsets.only(top: 24),
                                child: Text('No matches. Try another title.'),
                              ),
                            for (final show in matches) _ShowRow(show),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget trendingRow(double width, double inset) {
    final available = width - inset * 2;
    final count = (available / 176).floor().clamp(2, 8);
    final posterWidth = (available + 16) / count - 16;
    void slide(int direction) {
      final position = carousel.position;
      carousel.animateTo(
        (position.pixels + direction * (available + 16)).clamp(
          0.0,
          position.maxScrollExtent,
        ),
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOut,
      );
    }

    return Column(
      key: sections[1],
      children: [
        Row(
          children: [
            const Expanded(child: Text('Trending', style: _heading)),
            for (final step in [-1, 1])
              IconButton(
                tooltip: step < 0 ? 'Previous titles' : 'More titles',
                onPressed: () => slide(step),
                icon: Icon(step < 0 ? Icons.chevron_left : Icons.chevron_right),
              ),
          ],
        ),
        const SizedBox(height: 8),
        SizedBox(
          height:
              posterWidth * 1.45 +
              MediaQuery.textScalerOf(context).scale(44) +
              12,
          child: ListView.separated(
            controller: carousel,
            scrollDirection: Axis.horizontal,
            itemCount: trending.length,
            separatorBuilder: (_, _) => const SizedBox(width: 16),
            itemBuilder: (context, index) {
              final show = trending[index];
              return SizedBox(
                width: posterWidth,
                child: InkWell(
                  onTap: () => details(context, show),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      poster(show, posterWidth),
                      const SizedBox(height: 10),
                      Text(
                        show.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          height: 1.3,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

const _heading = TextStyle(
  fontSize: 22,
  fontWeight: FontWeight.bold,
  letterSpacing: -.5,
);

class _Banner extends StatelessWidget {
  const _Banner({super.key, required this.inset, required this.featured});
  final Anime featured;
  final double inset;

  @override
  Widget build(BuildContext context) {
    final narrow = MediaQuery.sizeOf(context).width < 700;
    return Stack(
      children: [
        Positioned.fill(
          child: artwork(
            featured.banner ?? featured.poster,
            alignment: narrow
                ? const Alignment(-.08, 0)
                : const Alignment(-.6, 0),
          ),
        ),
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: narrow
                  ? const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        Color(0xEC100F17),
                        _background,
                      ],
                      stops: [0, .58, 1],
                    )
                  : const LinearGradient(
                      colors: [
                        _background,
                        Color(0xEF100F17),
                        Color(0x33100F17),
                      ],
                      stops: [0, .25, .72],
                    ),
            ),
          ),
        ),
        if (!narrow)
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, _background],
                  stops: [.62, 1],
                ),
              ),
            ),
          ),
        Padding(
          padding: EdgeInsets.fromLTRB(inset, narrow ? 156 : 54, inset, 32),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 465),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Featured anime',
                  style: TextStyle(color: _accent, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 10),
                Text(
                  featured.title,
                  style: TextStyle(
                    fontSize: narrow ? 32 : 46,
                    fontWeight: FontWeight.w800,
                    height: 1.05,
                    letterSpacing: -1.4,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  featured.summary,
                  style: const TextStyle(height: 1.5, fontSize: 15),
                ),
                const SizedBox(height: 22),
                FilledButton.icon(
                  onPressed: () => details(context, featured),
                  style: FilledButton.styleFrom(
                    backgroundColor: _accent,
                    foregroundColor: _background,
                  ),
                  icon: const Icon(Icons.info_outline, size: 18),
                  label: const Text('More info'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

Widget poster(Anime show, double width) => ClipRRect(
  borderRadius: BorderRadius.circular(9),
  child: artwork(show.poster, width: width, height: width * 1.45),
);

class _ShowRow extends StatelessWidget {
  const _ShowRow(this.show, {this.episode});
  final Anime show;
  final Episode? episode;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(vertical: 8),
      leading: poster(show, 38),
      title: Text(show.title),
      subtitle: Text(
        episode != null
            ? 'Season ${episode!.season} · Episode ${episode!.number}'
            : show.genre,
        style: const TextStyle(color: _muted),
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => details(context, show, episode),
    );
  }
}

void details(BuildContext context, Anime show, [Episode? episode]) {
  final route = '/home/${show.id}';
  Navigator.pushNamed(
    context,
    episode == null ? route : '$route/${episode.key}',
  );
}
