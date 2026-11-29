import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:waylight_mobile/domain/models/bookmark.dart';
import 'package:waylight_mobile/domain/models/dashboard.dart';
import 'package:waylight_mobile/ui/core/link_opener.dart';
import 'package:waylight_mobile/ui/core/localization.dart';
import 'package:waylight_mobile/ui/core/themes/dimens.dart';
import 'package:waylight_mobile/ui/core/widgets/view_model_host.dart';
import 'package:waylight_mobile/ui/core/widgets/widget_frame.dart';
import 'package:waylight_mobile/ui/widgets/common/server_image.dart';
import 'package:waylight_mobile/ui/widgets/quick_links/quick_links_view_model.dart';

/// The native view of the quick links widget (#348): favourite bookmarks as
/// tiles with icon and name. A tap opens the link in the browser, a long
/// press shows its address. Small and strip tiles show only icons.
class QuickLinksWidget extends StatelessWidget {
  /// Creates the view for [widget].
  const QuickLinksWidget({required this.widget, super.key});

  /// The placement with the widget's configuration.
  final WidgetPlacement widget;

  /// The builder for the widget registry.
  static Widget forPlacement(BuildContext context, WidgetPlacement widget) =>
      QuickLinksWidget(widget: widget, key: ValueKey(widget.id));

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ViewModelHost(
      create: (context) => QuickLinksViewModel(
        config: QuickLinksConfig.fromJson(widget.config),
        serverRepository: context.read(),
        bookmarksRepository: context.read(),
      ),
      builder: (context, viewModel) => WidgetFrame(
        title: widget.title.isNotEmpty ? widget.title : l10n.quickLinksTitle,
        load: viewModel.load,
        interval: const Duration(minutes: 30),
        compact: (context, links, size) => links.isEmpty
            ? Text(l10n.bookmarksEmpty)
            : _IconRow(links: links, oneRow: size == WidgetSize.strip),
        builder: (context, links) =>
            links.isEmpty ? Text(l10n.bookmarksEmpty) : _Tiles(links: links),
      ),
    );
  }
}

/// Opens [link] in the browser.
void _open(BuildContext context, Bookmark link) =>
    openLink(context, link.url, context.l10n.linkOpenFailed).ignore();

/// The favicon the server stored, else the initials of the title.
class _LinkIcon extends StatelessWidget {
  const _LinkIcon({required this.link});

  final Bookmark link;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: Dimens.iconLarge,
      height: Dimens.iconLarge,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: theme.colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(Dimens.radiusSmall),
      ),
      child: link.hasIcon
          ? Padding(
              padding: const EdgeInsets.all(Dimens.gapSmall),
              child: ServerImage(path: '/api/bookmarks/${link.id}/icon'),
            )
          : ExcludeSemantics(
              child: Text(
                link.initials,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: theme.colorScheme.onSecondaryContainer,
                ),
              ),
            ),
    );
  }
}

/// Icons only, as many as fit; the name is the spoken label and the address
/// shows on a long press.
class _IconRow extends StatelessWidget {
  const _IconRow({required this.links, required this.oneRow});

  final List<Bookmark> links;
  final bool oneRow;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      const cell = Dimens.tapTarget;
      final columns = math.max(1, constraints.maxWidth ~/ cell);
      final rows = oneRow || !constraints.hasBoundedHeight
          ? 1
          : math.max(1, constraints.maxHeight ~/ cell);
      return Wrap(
        children: [
          for (final link in links.take(columns * rows))
            Tooltip(
              message: link.url.toString(),
              triggerMode: TooltipTriggerMode.longPress,
              child: Semantics(
                button: true,
                label: link.title,
                excludeSemantics: true,
                child: InkWell(
                  borderRadius: BorderRadius.circular(Dimens.radiusSmall),
                  onTap: () => _open(context, link),
                  child: SizedBox.square(
                    dimension: cell,
                    child: Center(child: _LinkIcon(link: link)),
                  ),
                ),
              ),
            ),
        ],
      );
    },
  );
}

/// Two columns of tiles with icon and the full name.
class _Tiles extends StatelessWidget {
  const _Tiles({required this.links});

  final List<Bookmark> links;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final width = (constraints.maxWidth - Dimens.gapSmall) / 2;
      return Wrap(
        spacing: Dimens.gapSmall,
        children: [
          for (final link in links)
            SizedBox(
              width: width,
              child: Tooltip(
                message: link.url.toString(),
                triggerMode: TooltipTriggerMode.longPress,
                child: InkWell(
                  borderRadius: BorderRadius.circular(Dimens.radiusSmall),
                  onTap: () => _open(context, link),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: Dimens.tapTarget,
                    ),
                    child: Row(
                      children: [
                        _LinkIcon(link: link),
                        const SizedBox(width: Dimens.gapSmall),
                        Expanded(
                          child: Text(
                            link.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      );
    },
  );
}
