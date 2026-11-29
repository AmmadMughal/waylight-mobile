import 'package:flutter/foundation.dart';

import 'package:waylight_mobile/data/repositories/bookmarks/bookmarks_repository.dart';
import 'package:waylight_mobile/data/repositories/server/server_repository.dart';
import 'package:waylight_mobile/domain/models/bookmark.dart';
import 'package:waylight_mobile/utils/command.dart';
import 'package:waylight_mobile/utils/result.dart';

/// The settings of a quick links widget, as the web interface stores them
/// (Waylight-App/waylight#859): the chosen bookmarks in their order.
final class QuickLinksConfig {
  /// Creates the settings.
  const QuickLinksConfig({this.ids = const []});

  /// Reads the widget configuration; anything unexpected counts as no
  /// choice.
  factory QuickLinksConfig.fromJson(Map<String, Object?> json) {
    final ids = switch (json['ids']) {
      final List<Object?> list => [
        for (final id in list)
          if (id is String) id,
      ],
      _ => const <String>[],
    };
    return QuickLinksConfig(
      ids: [
        ...{...ids},
      ].take(maxLinks).toList(),
    );
  }

  /// The most tiles one widget shows.
  static const maxLinks = 12;

  /// The ids of the chosen bookmarks.
  final List<String> ids;
}

/// The state of a quick links widget (#348).
class QuickLinksViewModel extends ChangeNotifier {
  /// Creates the view model and starts loading.
  QuickLinksViewModel({
    required this.config,
    required this._serverRepository,
    required this._bookmarksRepository,
  }) {
    load = Command0(_load)..execute().ignore();
  }

  /// The settings of the widget.
  final QuickLinksConfig config;
  final ServerRepository _serverRepository;
  final BookmarksRepository _bookmarksRepository;

  /// Loads the links to show.
  late final Command0<List<Bookmark>> load;

  Future<Result<List<Bookmark>>> _load() async {
    final server = _serverRepository.current;
    if (server == null) return const Result.error(NotConnectedException());
    return switch (await _bookmarksRepository.bookmarks(server)) {
      Ok(:final value) => Result.ok(select(value.bookmarks, config)),
      Error(:final error) => Result.error(error),
    };
  }

  /// The tiles to show: the chosen bookmarks in their order, without
  /// deleted ones. Without a choice the first bookmarks fill the widget, so
  /// it is useful right after adding it, as on the web.
  @visibleForTesting
  static List<Bookmark> select(
    List<Bookmark> bookmarks,
    QuickLinksConfig config,
  ) {
    if (config.ids.isEmpty) {
      return bookmarks.take(QuickLinksConfig.maxLinks).toList();
    }
    final byId = {for (final b in bookmarks) b.id: b};
    return [for (final id in config.ids) ?byId[id]];
  }

  @override
  void dispose() {
    load.dispose();
    super.dispose();
  }
}
