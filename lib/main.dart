import 'package:material_ui/material_ui.dart';

import 'router.dart';

void main() => runApp(const CodagameApp());

class CodagameApp extends StatefulWidget {
  const CodagameApp({super.key});

  @override
  State<CodagameApp> createState() => _CodagameAppState();
}

class _CodagameAppState extends State<CodagameApp> {
  final _router = createRouter();

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(title: 'Codagame', routerConfig: _router);
  }
}
