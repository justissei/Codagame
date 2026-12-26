import 'package:material_ui/material_ui.dart';

import '../theme/motion.dart';
import '../theme/palette.dart';
import 'ends.dart';
import 'tap_row.dart';

/// Rows that belong together: hairline gaps between them, round corners only
/// around the whole. The name of the group stands above, on the ground.
class RowGroup extends StatelessWidget {
  const RowGroup({
    super.key,
    this.title,
    this.note,
    this.footer,
    required this.children,
  });

  final String? title;
  final String? note;
  final Widget? footer;

  /// Each a [GroupBox], a [GroupRow], or something shaped by [shapeOf].
  final List<Widget> children;

  /// The corners of the row around [context], which depend on its place.
  static BorderRadius shapeOf(BuildContext context) {
    final place = context.dependOnInheritedWidgetOfExactType<_Place>()!;
    return BorderRadius.vertical(
      top: Radius.circular(place.first ? 16 : 4),
      bottom: Radius.circular(place.last ? 16 : 4),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final muted = Theme.of(context).extension<Palette>()!.inkMuted;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 2,
      children: [
        if (title != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  container: true,
                  header: true,
                  child: Text(
                    title!,
                    style: text.labelLarge!.copyWith(color: muted),
                  ),
                ),
                if (note != null)
                  Semantics(
                    container: true,
                    child: Text(note!, style: text.bodySmall),
                  ),
              ],
            ),
          ),
        for (final (i, child) in children.indexed)
          _Place(
            key: child.key,
            first: i == 0,
            last: i == children.length - 1,
            child: child,
          ),
        if (footer != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
            child: Semantics(
              container: true,
              child: DefaultTextStyle.merge(
                style: text.bodySmall,
                child: footer!,
              ),
            ),
          ),
      ],
    );
  }
}

class _Place extends InheritedWidget {
  const _Place({
    super.key,
    required this.first,
    required this.last,
    required super.child,
  });

  final bool first;
  final bool last;

  @override
  bool updateShouldNotify(_Place old) => first != old.first || last != old.last;
}

/// One part of a [RowGroup] with any content.
class GroupBox extends StatelessWidget {
  const GroupBox({
    super.key,
    this.padding = const EdgeInsets.all(16),
    required this.child,
  });

  final EdgeInsets padding;
  final Widget child;

  @override
  Widget build(BuildContext context) => Material(
    color: Theme.of(context).extension<Palette>()!.surface,
    borderRadius: RowGroup.shapeOf(context),
    clipBehavior: Clip.antiAlias,
    // Otherwise a screen reader joins the loose texts.
    child: Semantics(
      explicitChildNodes: true,
      child: Padding(padding: padding, child: child),
    ),
  );
}

/// One row of a [RowGroup]: a picture, a name, a note under it. It shrinks when
/// tapped, and shows a chevron unless it has something else at its end.
class GroupRow extends StatelessWidget {
  const GroupRow({
    super.key,
    this.leading,
    required this.title,
    this.muted = false,
    this.note,
    this.action,
    this.trailing,
    this.label,
    this.onTap,
  });

  final Widget? leading;
  final String title;

  /// Not to be had yet.
  final bool muted;
  final String? note;

  /// Goes under the note, where large text leaves it room.
  final Widget? action;
  final Widget? trailing;

  /// What a screen reader says instead of the title and note.
  final String? label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = Theme.of(context).extension<Palette>()!;
    final text = Theme.of(context).textTheme;
    final row = Row(
      spacing: 16,
      children: [
        ?leading,
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: muted
                    ? text.bodyMedium!.copyWith(color: p.inkMuted)
                    : text.bodyMedium,
              ),
              if (note != null) Text(note!, style: text.bodySmall),
              if (action != null)
                Padding(padding: const EdgeInsets.only(top: 8), child: action),
            ],
          ),
        ),
        ?trailing ??
            (onTap == null
                ? null
                : Icon(Icons.chevron_right, color: p.inkMuted)),
      ],
    );
    return Pressable(
      enabled: onTap != null,
      child: GroupBox(
        padding: EdgeInsets.zero,
        child: action != null
            ? Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                child: row,
              )
            : TapRow(
                label: label ?? [title, ?note].join(', '),
                onTap: onTap,
                child: row,
              ),
      ),
    );
  }
}

/// A box with what something is on the left and how much on the right.
class ValueRow extends StatelessWidget {
  const ValueRow({
    super.key,
    required this.leading,
    required this.name,
    required this.value,
  });

  final Widget leading;
  final String name;
  final Widget value;

  @override
  Widget build(BuildContext context) => GroupBox(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    child: MergeSemantics(
      child: Row(
        spacing: 16,
        children: [
          leading,
          Expanded(
            child: Ends(
              Text(name, style: Theme.of(context).textTheme.bodyMedium),
              value,
            ),
          ),
        ],
      ),
    ),
  );
}
