import 'package:material_ui/material_ui.dart';

import 'package:waylight_mobile/ui/core/localization.dart';
import 'package:waylight_mobile/utils/deferred_actions.dart';

/// Offers to undo a quick action of a widget in a snack bar (#352).
///
/// Like the error snack bar it listens to the view model and takes what it
/// has to say once. TalkBack announces the snack bar; it closes on its own
/// after [window], also with TalkBack on, because the action is sent then.
class UndoSnackListener extends StatefulWidget {
  /// Creates the listener.
  const UndoSnackListener({
    required this.listenable,
    required this.takeOffer,
    required this.child,
    this.window = DeferredActions.defaultWindow,
    super.key,
  });

  /// The view model.
  final Listenable listenable;

  /// Returns the offer once, then `null`.
  final UndoOffer? Function() takeOffer;

  /// The widget's content.
  final Widget child;

  /// How long the snack bar stays.
  final Duration window;

  @override
  State<UndoSnackListener> createState() => _UndoSnackListenerState();
}

class _UndoSnackListenerState extends State<UndoSnackListener> {
  @override
  void initState() {
    super.initState();
    widget.listenable.addListener(_show);
  }

  @override
  void didUpdateWidget(UndoSnackListener old) {
    super.didUpdateWidget(old);
    if (old.listenable != widget.listenable) {
      old.listenable.removeListener(_show);
      widget.listenable.addListener(_show);
    }
  }

  @override
  void dispose() {
    widget.listenable.removeListener(_show);
    super.dispose();
  }

  void _show() {
    final offer = widget.takeOffer();
    if (offer == null || !mounted) return;
    final l10n = context.l10n;
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(switch (offer.action) {
            QuickAction.tickedOff => l10n.quickTickedOff(offer.name),
            QuickAction.removed => l10n.quickRemoved(offer.name),
          }),
          duration: widget.window,
          persist: false,
          action: SnackBarAction(label: l10n.quickUndo, onPressed: offer.undo),
        ),
      );
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
