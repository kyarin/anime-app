import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

class Episode {
  Episode(Map<String, dynamic> json)
    : season = json['season'] as int,
      number = json['number'] as int,
      title = json['title'],
      thumbnail = json['thumbnail'],
      aired = DateTime.tryParse(json['aired_on'] ?? '');

  final int season;
  final int number;
  final DateTime? aired;
  final String? title, thumbnail;
  bool get scheduled => aired?.isAfter(DateTime.now()) ?? false;
  String get key => '$season-$number';
}

class RelatedRelease {
  RelatedRelease(Map<String, dynamic> row)
    : title = row['title'],
      year = row['year'],
      kind = row['kind'];
  final String title, kind;
  final int? year;
}

class Anime {
  Anime(Map<String, dynamic> json)
    : id = json['id'],
      title = json['title'],
      poster = json['poster'],
      banner = json['banner'],
      genres = List<String>.from(json['genres']),
      summary = json['summary'],
      premiered = DateTime.tryParse(json['premiered'] ?? ''),
      score = json['score'],
      status = json['status'],
      studios = List<String>.from(json['studios'] ?? []),
      related = [
        for (final entry in json['related'] ?? []) RelatedRelease(entry),
      ],
      episodes = (json['episodes'] as List).map((e) => Episode(e)).toList()
        ..sort(
          (a, b) => a.season == b.season
              ? a.number.compareTo(b.number)
              : a.season.compareTo(b.season),
        ) {
    if (episodes.map((e) => e.key).toSet().length != episodes.length) {
      throw const FormatException('Duplicate episode');
    }
  }

  final int id;
  final DateTime? premiered;
  final int? score;
  final String? status;
  final List<String> studios;
  final List<RelatedRelease> related;
  final String title, poster, summary;
  final String? banner;
  final List<String> genres;
  final List<Episode> episodes;
  String get genre => genres.join(' · ');
}

class Catalog {
  Catalog.parse(String json)
    : shows = (jsonDecode(json) as List).map((row) => Anime(row)).toList() {
    if (shows.map((show) => show.id).toSet().length != shows.length) {
      throw const FormatException('Duplicate series');
    }
  }

  final List<Anime> shows;
  late final featured = shows.firstWhere(
    (s) => s.banner != null,
    orElse: () => shows.first,
  );
  late final genres = shows.expand((s) => s.genres).toSet().toList()..sort();
  late final latest = [
    for (final show in shows)
      for (final episode in show.episodes)
        if (episode.aired != null && !episode.scheduled)
          (show: show, episode: episode),
  ]..sort((a, b) => b.episode.aired!.compareTo(a.episode.aired!));

  static Future<Catalog> load() async {
    // Public client configuration. PostgreSQL policies control catalog access.
    const url = String.fromEnvironment(
      'SUPABASE_URL',
      defaultValue: 'https://comogrwoxmkbubslwqgs.supabase.co',
    );
    const key = String.fromEnvironment(
      'SUPABASE_PUBLISHABLE_KEY',
      defaultValue: 'sb_publishable_OWcN9LEFKZ7XPj7ad-mQZw_0DJQgVRb',
    );
    if (url.isEmpty && key.isEmpty) {
      return Catalog.parse(await rootBundle.loadString('assets/catalog.json'));
    }
    final origin = Uri.parse(url);
    if (origin.scheme != 'https' || !key.startsWith('sb_publishable_')) {
      throw const FormatException('Invalid catalog configuration');
    }
    final uri = origin.replace(
      path: '/rest/v1/anime',
      queryParameters: {
        'select': 'id,title,poster,banner,genres,summary,premiered,status,score,studios,related,episodes(season,number,aired_on,title,thumbnail)',
        'order': 'trend_rank.asc,id.asc',
      },
    );
    final response = await http
        .get(uri, headers: {'apikey': key})
        .timeout(const Duration(seconds: 12));
    if (response.statusCode != 200) throw StateError('Catalog unavailable');
    return Catalog.parse(utf8.decode(response.bodyBytes));
  }
}
