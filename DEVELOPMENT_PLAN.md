# Peaknik development plan

## First release

Let a viewer find a series, choose an episode, watch it free where available, and return to the next episode on the same device. Start with Flutter Web and Android. Test iOS on a Mac or an iOS build service before promising support.

Keep the full-screen welcome page. Give Home one featured title, a simple list of series, and a Continue watching row only when there is history. Use the existing dark background and lavender accent. Remove the decorative icon tiles. Label editorial choices “Staff picks” until there is a real source for Trending.

## Phase 1 — Home interface

The preview uses ten series from AniList with a full-width feature, poster carousel, search and responsive navigation. Trending reflects the order of that selection at lookup time. Latest episodes lists the latest season finales in the sample. Replace both snapshots with current catalog data in Phase 2.

## Playback feasibility check before expanding the catalog

- Pick a launch country and subtitle language. Use two consecutive full episodes from a distributor's official channel. Start by checking [Muse Asia’s SHY episode 1](https://www.youtube.com/watch?v=aVWSH-bjfOQ). Confirm the channel, season, episode order, language and availability in the launch country. Treat the current home titles as examples until individually verified.
- Test a single watch route on localhost, a production HTTPS origin and a physical Android phone. Evaluate the Flutter [youtube_player package](https://pub.dev/packages/youtube_player) against the project's SDK. Use the [YouTube IFrame Player API](https://developers.google.com/youtube/iframe_api_reference) with standard controls, captions, fullscreen and user-initiated playback. A curated list of video IDs avoids a search service and a Data API key.
- Keep the player at least 200 by 200 CSS pixels. For a 320-pixel phone, give it the full width and at least 200 pixels of height. Preserve the required client identity, branding, controls and ads. Keep episode controls outside the video. [YouTube player requirements](https://developers.google.com/youtube/terms/required-minimum-functionality)
- When embedding is disabled, offer “Open on YouTube” for a verified public watch page. For a private, removed or region-blocked episode, show an availability message and return to the episode list. For a network failure, offer Retry. Investigate client identification if error 153 appears.
- **Exit check** — A tester can play both episodes, pause, enter and exit fullscreen, switch episodes and go back without overlapping audio. If no candidate embeds in the target country, ship official links temporarily and keep looking for an embeddable series.

## Phase 2 — Connect the catalog to the existing screens

The app reads Peaknik’s hosted Supabase catalog by default. For an offline preview, pass both --dart-define=SUPABASE_URL= and --dart-define=SUPABASE_PUBLISHABLE_KEY= to use assets/catalog.json. Trending uses trend_rank and Latest episodes sorts released episodes by aired_on.

Apply supabase/migrations/20261230000100_catalog.sql once to a new Supabase project. The migration creates anime and episodes, grants public read access to published records with row level security, and seeds 10 series. Verify the Data API exposes the public schema. Use the project HTTPS URL and a publishable key to run Flutter.

```powershell
flutter run -d chrome --dart-define=SUPABASE_URL=https://PROJECT_REF.supabase.co --dart-define=SUPABASE_PUBLISHABLE_KEY=sb_publishable_REPLACE_ME
```

Use the same defines with flutter build web. The Flutter client is public. Keep database passwords and privileged keys server-side. To update the catalog, edit the rows in Supabase, then reload the app. Each episode is identified by series ID, season and episode number. Preserve those identifiers when adding playback sources in Phase 3.

Verify that an unpublished series and its episodes are invisible to guest and signed-in readers, that both roles have SELECT only, and that refreshing /#/home/161645/2-3 restores the selected episode. The episode screen reports unavailable playback until a source is connected.

## Phase 2.5 — Catalog updates

Run `python tool/sync_catalog.py` from the project root to refresh the local catalog and generate `build/import_catalog.sql`. The tool matches ten titles by provider ID. It stops for review if an existing season or episode disappears. Rebuild Flutter after an asset refresh. Updates run on demand.

For Supabase, apply the Phase 2 schema first, then `supabase/migrations/20261230000200_metadata.sql` and the generated import in the SQL editor. For subsequent updates, `python tool/sync_catalog.py --apply` uses psql with the configured PostgreSQL connection. Use a project-specific PostgreSQL service or PGHOST, PGUSER and PGDATABASE with a password file and SSL. Keep database credentials outside Flutter. The import updates metadata and episode rows in one transaction, preserving publication settings.

Episode titles, numbering, dates and status are adapted from [TVmaze](https://www.tvmaze.com/api) under [CC BY-SA](https://creativecommons.org/licenses/by-sa/4.0/). The adapted TVmaze data is shared under that license. Images are linked separately. AniList provides original-entry scores, studio credits and selected related releases. TVmaze groups both final chapters of Attack on Titan in season four. The [theatrical compilation](https://www.crunchyroll.com/news/announcements/2024/12/20/attack-on-titan-the-last-attack-movie-international-theatrical-release-dates) is listed separately. Future episodes are excluded from Latest episodes.

### Hosted refresh schedule

The optional migration `supabase/migrations/20261230000300_schedule.sql` requires Supabase Cron and HTTP. Its two jobs use UTC and run independently. At 19:15 UTC, TVmaze updates episode lists, dates, thumbnails and series status. At 19:20 UTC, AniList updates scores, relative popularity, studio credits and related releases for up to 50 published titles. The jobs use published series IDs and preserve editorial summaries. Use the Python importer to update the offline copy.

After activation, check both jobs in Supabase Cron run history. A missing existing episode or incomplete AniList response aborts the affected job. Review provider numbering before modifying episode IDs. Pause either job in Supabase Cron if needed.

## Phase 3 — Playback

Connect verified sources to episode selection. Test fullscreen, subtitles, episode switching and unavailable sources using the checks above.

## Phase 4 — Make returning worthwhile

- Store watchlist IDs, watched episodes and the last playback position locally. Use the player’s documented time and state events. Save periodically during playback and on pause, episode change and exit. Mark complete on the ended event and offer the next available episode. Let viewers clear history.
- Add title search and genre filters when the catalog grows. Keep editorial ordering separate from playback availability. Review each official source weekly and after viewer reports. A bundled catalog requires a new build when links change.
- **Exit check** — Reload after watching part of an episode. Resume near the saved time, finish it, then confirm the correct next episode appears. Test cleared storage and a removed source.

## Phase 5 — Optional accounts

Add opt-in accounts and cross-device synchronization once local history works reliably.

## Phase 6 — Release and costs

- Run flutter analyze, flutter test and flutter build web. Cover 320-pixel phones, landscape, tablets and desktop. Include tests for missing sources, episode ordering, resume and route restoration. Use a fake player in widget tests and real playback for device checks.
- Before public release, implement the applicable terms, privacy notice and consent flow. Explain YouTube playback and local storage. Check audience settings, attribution and independent value against [YouTube developer policies](https://developers.google.com/youtube/terms/developer-policies). Provide a way to report broken episodes.
- Start with static hosting within a free allowance. YouTube delivers the video and may show ads. Peaknik serves the Flutter app and catalog. No account server, video storage, transcoding or video CDN is needed for this version. Hosting overages, native store distribution and custom domains can cost money.
- Add a remote catalog when frequent corrections justify it. Add accounts only when cross-device sync is needed. For a self-hosted library, obtain streaming rights for each territory and budget for encoding, storage and delivery before building a separate player.
