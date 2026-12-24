import 'package:material_ui/material_ui.dart';

/// [start] and [end] at both ends of a line; [end] drops below when large
/// text leaves no room.
class Ends extends StatelessWidget {
  const Ends(this.start, this.end, {super.key});

  final Widget start;
  final Widget end;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      children: [start, end],
    ),
  );
}
