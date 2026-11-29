import 'dart:async';

import 'package:flutter/foundation.dart';

/// The kind of quick action a snack bar offers to undo.
enum QuickAction {
  /// An item was ticked off.
  tickedOff,

  /// An item was removed.
  removed,
}

/// What the view offers right after a quick action: [action] on the item
/// called [name], and [undo] to take it back.
final class UndoOffer {
  /// Creates the offer.
  const UndoOffer({
    required this.action,
    required this.name,
    required this.undo,
  });

  /// What happened.
  final QuickAction action;

  /// The item's name.
  final String name;

  /// Takes the action back; does nothing once it was sent.
  final VoidCallback undo;
}

/// Holds quick actions back for a few seconds so that they can be undone.
///
/// The view shows the change at once and the server hears about it only when
/// the time is over, so undoing needs no server support and the item keeps
/// its place. [flush] sends everything at once, e.g. when the view goes away.
class DeferredActions {
  /// Creates the holder; [onChange] runs when [pending] changes.
  DeferredActions({this.window = defaultWindow, this.onChange});

  /// How long an action can be undone.
  static const defaultWindow = Duration(seconds: 5);

  /// How long an action waits.
  final Duration window;

  /// Runs when an action is held back, sent or undone.
  final VoidCallback? onChange;

  final _entries = <String, Timer>{};
  final _commits = <String, Future<void> Function()>{};
  final _actions = <String, QuickAction>{};
  UndoOffer? _offer;

  /// The keys of the actions that wait.
  Iterable<String> get pending => _entries.keys;

  /// Whether the action for [key] waits.
  bool isPending(String key) => _entries.containsKey(key);

  /// The action that waits for [key], if any.
  QuickAction? actionOf(String key) => _actions[key];

  /// Holds [commit] back for [window] and offers to undo it.
  void defer(
    String key, {
    required QuickAction action,
    required String name,
    required Future<void> Function() commit,
  }) {
    _entries[key]?.cancel();
    _entries[key] = Timer(window, () => _send(key).ignore());
    _commits[key] = commit;
    _actions[key] = action;
    _offer = UndoOffer(action: action, name: name, undo: () => undo(key));
    onChange?.call();
  }

  /// The offer for the last held action, once.
  UndoOffer? takeOffer() {
    final offer = _offer;
    _offer = null;
    return offer;
  }

  /// Drops the action for [key]; returns whether it was still waiting.
  bool undo(String key) {
    final timer = _entries.remove(key);
    if (timer == null) return false;
    timer.cancel();
    _commits.remove(key);
    _actions.remove(key);
    onChange?.call();
    return true;
  }

  /// Sends every waiting action now.
  Future<void> flush() async {
    for (final key in _entries.keys.toList()) {
      await _send(key);
    }
  }

  Future<void> _send(String key) async {
    _entries.remove(key)?.cancel();
    _actions.remove(key);
    final commit = _commits.remove(key);
    if (commit == null) return;
    // The view shows the change as sent; the commit corrects it on failure.
    onChange?.call();
    await commit();
  }
}
