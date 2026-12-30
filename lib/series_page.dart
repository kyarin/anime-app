import 'package:material_ui/material_ui.dart';

import 'catalog.dart';

Widget artwork(
  String name, {
  double? width,
  double? height,
  Alignment alignment = Alignment.center,
}) {
  Widget fallback(BuildContext context, Object error, StackTrace? trace) =>
      SizedBox(
        width: width,
        height: height,
        child: const ColoredBox(
          color: Color(0xFF282036),
          child: Icon(Icons.movie_outlined),
        ),
      );
  if (name.startsWith('https://')) {
    return Image.network(
      name,
      width: width,
      height: height,
      fit: BoxFit.cover,
      alignment: alignment,
      errorBuilder: fallback,
    );
  }
  return Image.asset(
    'assets/anime/$name',
    width: width,
    height: height,
    fit: BoxFit.cover,
    alignment: alignment,
    errorBuilder: fallback,
  );
}

class SeriesPage extends StatefulWidget {
  const SeriesPage({super.key, required this.show, this.selected});
  final Anime show;
  final Episode? selected;

  @override
  State<SeriesPage> createState() => _SeriesPageState();
}

class _SeriesPageState extends State<SeriesPage> {
  late int? season =
      widget.selected?.season ?? widget.show.episodes.firstOrNull?.season;

  @override
  Widget build(BuildContext context) {
    final show = widget.show;
    final seasons = show.episodes.map((e) => e.season).toSet();
    final episodes = show.episodes.where((e) => e.season == season);
    final selected = widget.selected;
    final narrow = MediaQuery.sizeOf(context).width < 600;
    const accent = Color(0xFFD7C1FA);
    final local = MaterialLocalizations.of(context);
    final airedCount = show.episodes
        .where((e) => !e.scheduled && e.aired != null)
        .length;
    final info = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(show.genre, style: const TextStyle(color: accent)),
        const SizedBox(height: 10),
        Text(
          show.title,
          style: TextStyle(
            fontSize: narrow ? 28 : 38,
            height: 1.1,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 14,
          runSpacing: 6,
          children: [
            if (show.premiered != null)
              Text(
                '${local.formatMediumDate(show.premiered!)}, ${show.premiered!.year}',
              ),
            if (show.status != null) Text(show.status!),
            Text('$airedCount aired'),
            if (show.score != null)
              Text(
                'AniList · S1 ${show.score}/100',
                style: const TextStyle(color: accent),
              ),
          ],
        ),
        const SizedBox(height: 10),
        if (show.studios.isNotEmpty)
          Text(
            show.studios.join('  ·  '),
            style: const TextStyle(color: Color(0xFFC3B9CE)),
          ),
        const SizedBox(height: 16),
        Text(show.summary, style: const TextStyle(height: 1.55, fontSize: 16)),
      ],
    );
    final cover = ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: artwork(
        show.poster,
        width: narrow ? 118 : 175,
        height: narrow ? 170 : 250,
      ),
    );
    return Scaffold(
      appBar: AppBar(
        title: const Text('peaknik'),
        backgroundColor: Colors.transparent,
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 960),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(22, 22, 22, 48),
              children: [
                if (narrow) ...[
                  Align(alignment: Alignment.centerLeft, child: cover),
                  const SizedBox(height: 18),
                  info,
                ] else
                  Row(
                    children: [
                      cover,
                      const SizedBox(width: 32),
                      Expanded(child: info),
                    ],
                  ),
                const SizedBox(height: 28),
                const Divider(),
                const SizedBox(height: 16),
                if (selected != null) ...[
                  Text(
                    'Season ${selected.season} · Episode ${selected.number}',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 12),
                  if (selected.title != null)
                    Text(
                      selected.title!,
                      style: const TextStyle(color: accent, fontSize: 17),
                    ),
                  const SizedBox(height: 8),
                  Text(
                    selected.scheduled
                        ? 'Scheduled for ${local.formatShortDate(selected.aired!)}'
                        : 'Streaming is unavailable for this episode.',
                  ),
                  const SizedBox(height: 18),
                ],
                const Text(
                  'Episodes',
                  style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold),
                ),
                if (seasons.isEmpty) const Text('No episodes listed yet.'),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  children: [
                    for (final value in seasons)
                      ChoiceChip(
                        label: Text('Season $value'),
                        selected: season == value,
                        showCheckmark: false,
                        selectedColor: const Color(0xFF514165),
                        onSelected: (_) => setState(() => season = value),
                      ),
                  ],
                ),
                const SizedBox(height: 18),
                for (final episode in episodes)
                  _EpisodeRow(show: show, episode: episode, selected: selected),
                if (show.related.isNotEmpty) ...[
                  const SizedBox(height: 30),
                  const Text(
                    'Related releases',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  for (final item in show.related)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(item.title),
                      subtitle: Text(
                        [
                          item.kind,
                          item.year?.toString() ?? 'Date pending',
                        ].join(' · '),
                      ),
                    ),
                ],
                const SizedBox(height: 28),
                const Text(
                  'Episode data adapted from TVmaze.com (CC BY-SA). Ratings and related titles from AniList.co.',
                  style: TextStyle(color: Color(0xFFB6AEC3), fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EpisodeRow extends StatelessWidget {
  const _EpisodeRow({
    required this.show,
    required this.episode,
    required this.selected,
  });
  final Anime show;
  final Episode episode;
  final Episode? selected;

  @override
  Widget build(BuildContext context) {
    final narrow = MediaQuery.sizeOf(context).width < 600;
    final date = episode.aired;
    final current = selected == episode;
    final label = 'Episode ${episode.number}';
    return InkWell(
      onTap: current
          ? null
          : () {
              final route = '/home/${show.id}/${episode.key}';
              if (selected == null) {
                Navigator.pushNamed(context, route);
              } else {
                Navigator.pushReplacementNamed(context, route);
              }
            },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: current ? const Color(0xFF251F32) : null,
          border: const Border(bottom: BorderSide(color: Color(0xFF292632))),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: artwork(
                episode.thumbnail ?? show.poster,
                width: narrow ? 88 : 138,
                height: narrow ? 56 : 78,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      color: Color(0xFFD7C1FA),
                      fontSize: 13,
                    ),
                  ),
                  if (episode.title != null && episode.title != label)
                    Text(
                      episode.title!,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  if (date != null)
                    Text(
                      (episode.scheduled ? 'Scheduled · ' : '') +
                          MaterialLocalizations.of(context)
                              .formatShortDate(date),
                      style: const TextStyle(
                        color: Color(0xFFB6AEC3),
                        fontSize: 13,
                      ),
                    ),
                ],
              ),
            ),
            Icon(
              current ? Icons.check_circle_outline : Icons.chevron_right,
              color: const Color(0xFFD7C1FA),
            ),
          ],
        ),
      ),
    );
  }
}
