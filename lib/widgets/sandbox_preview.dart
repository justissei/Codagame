import 'package:material_ui/material_ui.dart';

import '../sandbox/sandbox_session.dart';

/// The page the code in [sandbox] makes.
class SandboxPreview extends StatelessWidget {
  const SandboxPreview(this.sandbox, {super.key, this.height = 240});

  final SandboxSession sandbox;
  final double height;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(6),
    child: Container(
      height: height,
      // A browser page is white in both themes.
      color: Colors.white,
      child: ListenableBuilder(
        listenable: sandbox,
        builder: (context, _) => sandbox.view,
      ),
    ),
  );
}
