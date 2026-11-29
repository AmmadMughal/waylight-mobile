import 'package:flutter_test/flutter_test.dart';
import 'package:waylight_mobile/utils/deferred_actions.dart';

void main() {
  const window = Duration(milliseconds: 30);
  Future<void> wait(Duration d) => Future<void>.delayed(d);

  test('an action is sent when the window is over', () async {
    final sent = <String>[];
    final actions = DeferredActions(window: window);
    actions.defer(
      'a',
      action: QuickAction.removed,
      name: 'A',
      commit: () async => sent.add('a'),
    );

    expect(sent, isEmpty);
    expect(actions.isPending('a'), isTrue);
    await wait(window * 3);
    expect(sent, ['a']);
    expect(actions.isPending('a'), isFalse);
  });

  test('undo drops the action and tells so only once', () async {
    final sent = <String>[];
    final actions = DeferredActions(window: window);
    actions.defer(
      'a',
      action: QuickAction.tickedOff,
      name: 'A',
      commit: () async => sent.add('a'),
    );

    expect(actions.undo('a'), isTrue);
    expect(actions.undo('a'), isFalse);
    await wait(window * 3);
    expect(sent, isEmpty);
  });

  test('flush sends everything at once and the offer is taken once', () async {
    final sent = <String>[];
    var changes = 0;
    final actions = DeferredActions(onChange: () => changes++);
    for (final key in ['a', 'b']) {
      actions.defer(
        key,
        action: QuickAction.removed,
        name: key,
        commit: () async => sent.add(key),
      );
    }

    expect(actions.takeOffer()?.name, 'b');
    expect(actions.takeOffer(), isNull);
    await actions.flush();
    expect(sent, ['a', 'b']);
    expect(actions.pending, isEmpty);
    expect(changes, greaterThan(2));
  });
}
