import 'package:material_ui/material_ui.dart';
import 'package:waylight_mobile/domain/models/shopping.dart';
import 'package:waylight_mobile/ui/core/localization.dart';
import 'package:waylight_mobile/ui/core/themes/dimens.dart';

/// Says with whom a shopping list is shared; nothing for a private list.
class SharedMark extends StatelessWidget {
  /// Creates the mark for [share].
  const SharedMark({required this.share, super.key});

  /// With whom the list is shared, or `null` for a private list.
  final ShoppingShare? share;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final (icon, text) = switch (share) {
      null => (null, ''),
      SharedWithEveryone() => (Icons.public, l10n.shoppingSharedEveryone),
      SharedWithGroup(name: final name?) => (
        Icons.group_outlined,
        l10n.shoppingSharedGroup(name),
      ),
      SharedWithGroup() => (
        Icons.group_outlined,
        l10n.shoppingSharedUnknownGroup,
      ),
    };
    if (icon == null) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final color = theme.colorScheme.onSurfaceVariant;
    return Row(
      children: [
        Icon(icon, size: Dimens.iconSmall, color: color),
        const SizedBox(width: Dimens.gapSmall),
        Flexible(
          child: Text(
            text,
            style: theme.textTheme.labelMedium?.copyWith(color: color),
          ),
        ),
      ],
    );
  }
}
