import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:waylight_mobile/data/repositories/bookmarks/bookmarks_repository.dart';
import 'package:waylight_mobile/data/repositories/server/server_repository.dart';
import 'package:waylight_mobile/data/services/api/bookmarks_api.dart';
import 'package:waylight_mobile/domain/models/bookmark.dart';
import 'package:waylight_mobile/domain/models/dashboard.dart';
import 'package:waylight_mobile/ui/core/link_opener.dart';
import 'package:waylight_mobile/ui/core/widget_size_scope.dart';
import 'package:waylight_mobile/ui/widgets/quick_links/quick_links_view_model.dart';
import 'package:waylight_mobile/ui/widgets/quick_links/quick_links_widget.dart';
import 'package:waylight_mobile/utils/result.dart';

import '../../../testing/fakes/fake_bookmarks_repository.dart';
import '../../../testing/fakes/fake_link_opener.dart';
import '../../../testing/fakes/fake_server_repository.dart';
import '../../../testing/pump_app.dart';

void main() {
  Bookmark link(String id, String title) =>
      Bookmark(id: id, title: title, url: Uri.parse('https://$id.example.org'));

  test('reads the chosen ids leniently', () {
    final config = QuickLinksConfig.fromJson({
      'ids': ['a', 'b', 'a', 7, 'c'],
    });
    expect(config.ids, ['a', 'b', 'c']);
    expect(QuickLinksConfig.fromJson(const {}).ids, isEmpty);
    expect(QuickLinksConfig.fromJson({'ids': 'x'}).ids, isEmpty);
    expect(
      QuickLinksConfig.fromJson({
        'ids': [for (var i = 0; i < 20; i++) 'id$i'],
      }).ids,
      hasLength(QuickLinksConfig.maxLinks),
    );
  });

  test('shows the chosen links in their order and skips deleted ones', () {
    final all = [link('a', 'A'), link('b', 'B'), link('c', 'C')];
    final chosen = QuickLinksViewModel.select(
      all,
      const QuickLinksConfig(ids: ['c', 'gone', 'a']),
    );
    expect(chosen.map((b) => b.id), ['c', 'a']);
  });

  test('without a choice the first bookmarks fill the widget', () {
    final all = [for (var i = 0; i < 15; i++) link('$i', 'L$i')];
    final shown = QuickLinksViewModel.select(all, const QuickLinksConfig());
    expect(shown, hasLength(QuickLinksConfig.maxLinks));
    expect(shown.first.id, '0');
  });

  test('reads the icon flag and builds the initials like the web', () {
    final bookmarks = parseBookmarks({
      'folders': <Object?>[],
      'bookmarks': [
        {
          'id': '1',
          'title': 'AdGuard Home',
          'url': 'https://a.org',
          'hasIcon': true,
        },
        {'id': '2', 'title': 'Nextcloud', 'url': 'https://n.org'},
      ],
    })!;
    expect(bookmarks.bookmarks.first.hasIcon, isTrue);
    expect(bookmarks.bookmarks.last.hasIcon, isFalse);
    expect(bookmarks.bookmarks.first.initials, 'AH');
    expect(bookmarks.bookmarks.last.initials, 'NE');
    expect(link('x', '  ').initials, '?');
    expect(link('x', 'my-cool_site').initials, 'MC');
  });

  late FakeBookmarksRepository repo;
  late FakeLinkOpener opener;

  setUp(() {
    repo = FakeBookmarksRepository()
      ..result = Result.ok(
        Bookmarks(
          folders: const [],
          bookmarks: [
            link('a', 'AdGuard Home'),
            link('b', 'A very long bookmark title for a tile'),
            link('c', 'Nextcloud'),
          ],
        ),
      );
    opener = FakeLinkOpener();
  });

  Future<void> pump(
    WidgetTester tester, {
    Map<String, Object?> config = const {},
    (WidgetSize, Size)? tile,
  }) async {
    Widget view = QuickLinksWidget(
      widget: WidgetPlacement(id: 'w', kind: 'quicklinks', config: config),
    );
    if (tile case (final size, final pixels)) {
      view = Align(
        alignment: Alignment.topLeft,
        child: SizedBox.fromSize(
          size: pixels,
          child: WidgetSizeScope(size: size, child: view),
        ),
      );
    }
    await tester.pumpScreen(
      LinkOpenerScope(
        opener: opener,
        child: MultiProvider(
          providers: [
            ChangeNotifierProvider<ServerRepository>.value(
              value: FakeServerRepository(current: testServer()),
            ),
            Provider<BookmarksRepository>.value(value: repo),
          ],
          child: SingleChildScrollView(child: view),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('shows tiles with the full name and opens the link', (
    tester,
  ) async {
    await pump(
      tester,
      config: {
        'ids': ['c', 'b'],
      },
    );

    expect(find.text('Nextcloud'), findsOneWidget);
    expect(find.text('A very long bookmark title for a tile'), findsOneWidget);
    expect(find.text('AdGuard Home'), findsNothing);
    await tester.tap(find.text('Nextcloud'));
    await tester.pump();
    expect(opener.opened.single.host, 'c.example.org');
  });

  testWidgets('a long press shows the address', (tester) async {
    await pump(tester);

    await tester.longPress(find.text('Nextcloud'));
    await tester.pumpAndSettle();
    expect(find.text('https://c.example.org'), findsOneWidget);
    expect(opener.opened, isEmpty);
  });

  testWidgets('small and strip tiles show icons only (#348)', (tester) async {
    await pump(tester, tile: (WidgetSize.small, const Size(150, 150)));
    expect(find.text('AdGuard Home'), findsNothing);
    expect(find.text('AH'), findsOneWidget);
    expect(find.bySemanticsLabel('AdGuard Home'), findsOneWidget);

    await pump(tester, tile: (WidgetSize.strip, const Size(328, 70)));
    expect(find.text('NE'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Nextcloud'));
    await tester.pump();
    expect(opener.opened.single.host, 'c.example.org');
  });

  testWidgets('says so without bookmarks', (tester) async {
    repo.result = const Result.ok(Bookmarks(folders: [], bookmarks: []));
    await pump(tester);

    expect(find.text(l10nEn.bookmarksEmpty), findsOneWidget);
  });
}
