import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../logic/forum.dart';
import '../supabase/backend.dart';
import '../theme/palette.dart';
import 'skeleton.dart';

/// The photo of a question. A tap shows it on the whole screen, to zoom in.
class ForumPhoto extends StatefulWidget {
  const ForumPhoto({super.key, required this.forum, required this.name});

  final Forum forum;
  final String name;

  @override
  State<ForumPhoto> createState() => _ForumPhotoState();
}

class _ForumPhotoState extends State<ForumPhoto> {
  Uint8List? _photo;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _failed = false);
    Uint8List? photo;
    try {
      photo = await widget.forum.picture(widget.name);
    } on BackendException catch (e) {
      debugPrint('Forum: $e');
    }
    if (!mounted) return;
    setState(() {
      _photo = photo;
      _failed = photo == null;
    });
  }

  void _enlarge(Uint8List photo) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (context) => Scaffold(
        body: SafeArea(
          child: Stack(
            children: [
              Positioned.fill(
                child: InteractiveViewer(
                  maxScale: 5,
                  child: Center(
                    child: Image.memory(
                      photo,
                      semanticLabel: 'Foto dari penanya',
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 8,
                left: 8,
                child: IconButton.filledTonal(
                  icon: const Icon(Icons.close),
                  tooltip: 'Tutup',
                  onPressed: () => Navigator.pop(context),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final p = Theme.of(context).extension<Palette>()!;
    if (_failed) {
      return Row(
        children: [
          Expanded(
            child: Text(
              'Fotonya gagal dimuat.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
          TextButton(onPressed: _load, child: const Text('Coba lagi')),
        ],
      );
    }
    final photo = _photo;
    if (photo == null) {
      return Semantics(
        label: 'Memuat foto',
        child: Breathing(
          child: Container(
            height: 200,
            decoration: BoxDecoration(
              color: p.tileEmpty,
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      );
    }
    return Align(
      alignment: Alignment.centerLeft,
      child: Semantics(
        container: true,
        button: true,
        image: true,
        label: 'Foto dari penanya. Buka lebih besar',
        onTap: () => _enlarge(photo),
        excludeSemantics: true,
        child: GestureDetector(
          onTap: () => _enlarge(photo),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 320),
              child: Image.memory(photo),
            ),
          ),
        ),
      ),
    );
  }
}
