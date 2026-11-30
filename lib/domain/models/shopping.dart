/// A shopping list (`GET /api/shopping/lists`).
final class ShoppingList {
  /// Creates the list.
  const ShoppingList({
    required this.id,
    required this.name,
    this.open = 0,
    this.visibility = 'private',
    this.mine = true,
  });

  /// The server's id.
  final String id;

  /// The list's name.
  final String name;

  /// How many items are still open.
  final int open;

  /// `private`, `everyone` or `group:<id>`.
  final String visibility;

  /// Whether the account owns the list.
  final bool mine;

  /// With whom the list is shared, or `null` for a private list.
  ///
  /// A group missing from [groups] (an admin's share, or a deleted group)
  /// reads as an unnamed group.
  ShoppingShare? sharedWith(List<ShoppingGroup> groups) {
    if (visibility == 'everyone') return const SharedWithEveryone();
    final id = visibility.startsWith(_groupPrefix)
        ? visibility.substring(_groupPrefix.length)
        : null;
    if (id == null) return null;
    for (final g in groups) {
      if (g.id == id) return SharedWithGroup(g.name);
    }
    return const SharedWithGroup(null);
  }

  static const _groupPrefix = 'group:';
}

/// A group of the account (`GET /api/auth/my-groups`).
final class ShoppingGroup {
  /// Creates the group.
  const ShoppingGroup({required this.id, required this.name});

  /// The server's id.
  final String id;

  /// The group's name.
  final String name;
}

/// With whom a shopping list is shared.
sealed class ShoppingShare {
  const ShoppingShare();
}

/// Shared with every account.
final class SharedWithEveryone extends ShoppingShare {
  /// Creates the share.
  const SharedWithEveryone();
}

/// Shared with a group; [name] is `null` when the account does not know it.
final class SharedWithGroup extends ShoppingShare {
  /// Creates the share.
  const SharedWithGroup(this.name);

  /// The group's name, if known.
  final String? name;
}

/// The lists and the one the account looks at.
final class ShoppingOverview {
  /// Creates the overview.
  const ShoppingOverview({required this.lists, this.current = ''});

  /// The lists the account can see.
  final List<ShoppingList> lists;

  /// The id of the current list; empty when there is none.
  final String current;
}

/// An item of a shopping list.
final class ShoppingItem {
  /// Creates the item.
  const ShoppingItem({
    required this.id,
    required this.summary,
    this.done = false,
  });

  /// The server's id.
  final String id;

  /// What to buy.
  final String summary;

  /// Whether it is in the basket.
  final bool done;

  /// The same item, ticked off or not.
  ShoppingItem withDone(bool value) =>
      ShoppingItem(id: id, summary: summary, done: value);
}
