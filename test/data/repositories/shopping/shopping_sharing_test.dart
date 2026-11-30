import 'package:flutter_test/flutter_test.dart';
import 'package:waylight_mobile/data/repositories/shopping/shopping_repository_remote.dart';
import 'package:waylight_mobile/domain/models/shopping.dart';

void main() {
  const groups = [ShoppingGroup(id: 'g1', name: 'Family')];

  test('lists keep visibility and ownership', () {
    final overview = parseShoppingOverview({
      'lists': [
        {'id': 'a', 'name': 'A', 'visibility': 'everyone', 'mine': false},
        {'id': 'b', 'name': 'B', 'visibility': 'group:g1'},
        {'id': 'c', 'name': 'C'},
      ],
      'current': 'a',
    })!;
    expect(overview.lists.map((l) => l.visibility), [
      'everyone',
      'group:g1',
      'private',
    ]);
    expect(overview.lists.map((l) => l.mine), [false, true, true]);
  });

  test('groups are parsed and bad rows make the answer unusable', () {
    expect(
      parseShoppingGroups([
        {'id': 'g1', 'name': 'Family'},
      ])!.single.name,
      'Family',
    );
    expect(parseShoppingGroups([1]), isNull);
  });

  test('a list says with whom it is shared', () {
    ShoppingShare? share(String visibility) => ShoppingList(
      id: 'l',
      name: 'L',
      visibility: visibility,
    ).sharedWith(groups);
    expect(share('private'), isNull);
    expect(share('everyone'), isA<SharedWithEveryone>());
    expect((share('group:g1')! as SharedWithGroup).name, 'Family');
    expect((share('group:gone')! as SharedWithGroup).name, isNull);
  });
}
