import 'dart:io';

import 'package:anime_app/catalog.dart';
import 'package:anime_app/home_page.dart';
import 'package:anime_app/main.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final data = Catalog.parse(File('assets/catalog.json').readAsStringSync());
  test('catalog preserves season order and the latest dated episode', () {
    expect(data.shows.length, 10);
    expect(data.latest.every((item) => !item.episode.scheduled), isTrue);
    final titan = data.shows.singleWhere((s) => s.id == 16498);
    expect(
      [
        for (var season = 1; season <= 4; season++)
          titan.episodes.where((e) => e.season == season).length,
      ],
      [25, 12, 22, 30],
    );
    expect(titan.episodes.last.title, contains('Final Chapters'));
    expect(titan.related.any((item) => item.kind == 'OVA'), isTrue);
    expect(data.latest.first.show.episodes.first.key, '1-1');
    expect(
      data.shows.singleWhere((s) => s.id == 161645).episodes.length,
      greaterThanOrEqualTo(48),
    );
  });
  testWidgets('Welcome page opens the anime home', (tester) async {
    tester.view.physicalSize = const Size(320, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(MyApp(load: () async => data));

    expect(tester.getSize(find.byType(Image)), const Size(320, 600));
    expect(find.text('Find your next favorite anime.'), findsOneWidget);
    final exploreButton = find.text('Explore anime');
    await tester.ensureVisible(exploreButton);
    await tester.tap(exploreButton);
    await tester.pumpAndSettle();

    expect(find.byType(HomePage), findsOneWidget);
    expect(find.text('Featured anime'), findsOneWidget);
    expect(find.text('Frieren: Beyond Journey’s End'), findsWidgets);
    expect(find.text('Trending'), findsOneWidget);
    expect(find.text('Latest episodes'), findsWidgets);
    await tester.enterText(find.byType(EditableText), 'apoth');
    await tester.pumpAndSettle();
    await tester.tap(find.text('The Apothecary Diaries'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Season 2').hitTestable(), 150);
    await tester.tap(find.text('Season 2'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Episode 3').hitTestable(), 150);
    await tester.tap(find.text('Episode 3'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Season 2 · Episode 3'), 250);
    expect(find.text('Season 2 · Episode 3'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Episode 3'), findsOneWidget);
    expect(find.text('Season 2 · Episode 3'), findsNothing);
  });

  testWidgets('Welcome page fits a wide window', (tester) async {
    tester.view.physicalSize = const Size(1280, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(MyApp(load: () async => data));

    expect(tester.getSize(find.byType(Image)), const Size(1280, 720));
    expect(find.text('Explore anime').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
