import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../logic/content.dart';
import '../logic/editor_look.dart';
import '../logic/shop.dart';
import '../logic/stickers.dart';
import '../logic/sync.dart';
import '../store/progress_store.dart';
import '../supabase/backend.dart';
import '../theme/palette.dart';
import '../widgets/app_sheet.dart';
import '../widgets/class_card.dart';
import '../widgets/coin.dart';
import '../widgets/confirm.dart';
import '../widgets/editor_sample.dart';
import '../widgets/panel.dart';
import '../widgets/sticker_tile.dart';
import '../widgets/tap_row.dart';

/// Toko: everything there is to buy for keping, grouped by kind.
class ShopSection extends StatelessWidget {
  const ShopSection({
    super.key,
    required this.course,
    required this.progress,
    required this.account,
  });

  final Course course;
  final ProgressStore progress;
  final AccountSync account;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (account.signedIn)
          Text(
            'Tiap pelajaran baru memberi 5 sampai 15 keping, mini proyek 20 '
            'sampai 40, dan target harian 5.',
            style: text.bodySmall,
          )
        else
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Pelajaran yang selesai memberi keping, dan keping disimpan '
                  'di akunmu. Yang sudah kamu selesaikan ikut dihitung.',
                  style: text.bodyMedium,
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: () => context.push('/auth'),
                  child: const Text('Masuk biar dapat keping'),
                ),
              ],
            ),
          ),
        for (final kind in ShopKind.values) ...[
          const SizedBox(height: 24),
          Semantics(
            header: true,
            child: Text(kind.title, style: text.titleMedium),
          ),
          const SizedBox(height: 12),
          CardGrid(
            cards: [
              for (final item in ShopItem.values)
                if (item.kind == kind) _card(context, item),
            ],
          ),
        ],
      ],
    );
  }

  Widget _card(BuildContext context, ShopItem item) {
    final text = Theme.of(context).textTheme;
    final owned = item.isOwned(progress);
    final note = item.isUsed(progress) ? 'Sedang dipakai' : 'Punyamu';
    return TapCard(
      label: '${item.title}, ${owned ? note : '${item.price} keping'}',
      onTap: () => showAppSheet(
        context,
        builder: (_) => _ItemSheet(
          item: item,
          course: course,
          progress: progress,
          account: account,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Preview(item, photoOf(course, progress), size: 64),
            const SizedBox(height: 12),
            Text(
              item.title,
              style: text.bodyMedium!.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 4),
            if (owned)
              Text(note, style: text.bodySmall)
            else
              Coins(item.price, counts: false),
          ],
        ),
      ),
    );
  }
}

/// What the item looks like, [size] high.
class _Preview extends StatelessWidget {
  const _Preview(this.item, this.photo, {required this.size, this.code});

  final ShopItem item;

  /// The learner's own, to try a frame on.
  final Sticker? photo;
  final double size;

  /// What a theme shows; one tag when null.
  final String? code;

  @override
  Widget build(BuildContext context) => switch (item.kind) {
    ShopKind.sticker => StickerTile(
      Sticker.values.firstWhere((s) => s.shop == item),
      size: size,
    ),
    ShopKind.theme when code == null => SizedBox(
      height: size,
      child: Align(
        alignment: Alignment.centerLeft,
        child: MediaQuery.withNoTextScaling(
          child: EditorSample('<h1>', look: EditorLook.of(item.id)),
        ),
      ),
    ),
    ShopKind.theme => EditorSample(code!, look: EditorLook.of(item.id)),
    ShopKind.frame => ProfilePhoto(photo, frame: item, size: size),
  };
}

class _ItemSheet extends StatefulWidget {
  const _ItemSheet({
    required this.item,
    required this.course,
    required this.progress,
    required this.account,
  });

  final ShopItem item;
  final Course course;
  final ProgressStore progress;
  final AccountSync account;

  @override
  State<_ItemSheet> createState() => _ItemSheetState();
}

class _ItemSheetState extends State<_ItemSheet> {
  ShopItem get item => widget.item;
  ProgressStore get progress => widget.progress;
  AccountSync get account => widget.account;

  bool _busy = false;
  String? _error;

  String get _about => switch (item.kind) {
    ShopKind.sticker =>
      'Stiker ${Sticker.values.firstWhere((s) => s.shop == item).rarity.title}. '
          'Bisa jadi foto profilmu.',
    ShopKind.theme => 'Warna untuk editor kode, sama di mode terang dan gelap.',
    ShopKind.frame => 'Bingkai di sekeliling foto profilmu.',
  };

  Future<void> _buy() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    String? problem;
    try {
      await account.buy(item);
    } on BackendException catch (e) {
      debugPrint('Shop: $e');
      problem = switch (e.error) {
        BackendError.offline || BackendError.slow =>
          'Belum terbeli. Belanja butuh internet. Cek dulu, lalu coba lagi.',
        BackendError.tooFewCoins => 'Kepingmu di akun nggak cukup.',
        BackendError.otherPrice =>
          'Harganya sudah berubah. Perbarui aplikasinya dulu, ya.',
        _ => 'Belum terbeli. Coba lagi sebentar lagi.',
      };
      // Another phone may have spent them.
      if (e.error == BackendError.tooFewCoins) await account.sync();
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = problem;
    });
    if (problem != null) return;
    final use = await confirm(
      context,
      picture: Center(
        child: _Preview(item, photoOf(widget.course, progress), size: 96),
      ),
      title: '${item.title} sekarang punyamu!',
      message: 'Sisa kepingmu ${progress.coins}.',
      no: 'Nanti',
      yes: 'Pakai',
    );
    if (use) await item.use(progress, on: true);
    if (mounted) Navigator.pop(context);
  }

  void _signIn() {
    final router = GoRouter.of(context);
    Navigator.pop(context);
    router.push('/auth');
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([progress, account]),
    builder: (context, _) => SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 8, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SheetTitle(item.title),
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 8),
                  Center(
                    child: _Preview(
                      item,
                      photoOf(widget.course, progress),
                      size: 144,
                      code: '<h1>Toko Roti</h1>\n<p>Buka tiap pagi.</p>',
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(_about, style: Theme.of(context).textTheme.bodyMedium),
                  const SizedBox(height: 16),
                  ..._actions(context),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );

  List<Widget> _actions(BuildContext context) {
    final p = Theme.of(context).extension<Palette>()!;
    final text = Theme.of(context).textTheme;
    if (item.isOwned(progress)) {
      final used = item.isUsed(progress);
      return [
        Semantics(
          liveRegion: true,
          child: Text(
            used ? 'Sedang kamu pakai.' : 'Ini sudah punyamu.',
            style: text.bodySmall,
          ),
        ),
        const SizedBox(height: 12),
        if (used)
          TextButton(
            onPressed: () => item.use(progress, on: false),
            child: const Text('Lepas'),
          )
        else
          FilledButton(
            onPressed: () => item.use(progress, on: true),
            child: const Text('Pakai'),
          ),
      ];
    }
    if (!account.signedIn || account.sessionEnded) {
      return [
        if (account.sessionEnded) ...[
          Text('Sesimu habis.', style: text.bodySmall),
          const SizedBox(height: 12),
        ],
        FilledButton(
          onPressed: _signIn,
          child: Text(
            account.sessionEnded
                ? 'Masuk lagi buat belanja'
                : 'Masuk biar dapat keping',
          ),
        ),
      ];
    }
    final left = progress.coins - item.price;
    return [
      if (left < 0)
        Text(
          'Harganya ${item.price} keping. Kurang ${-left} keping.',
          style: text.bodyMedium,
        )
      else ...[
        Text(
          'Sisa kepingmu nanti $left. Pembelian nggak bisa dibatalkan.',
          style: text.bodySmall,
        ),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: _busy ? null : _buy,
          child: Text(_busy ? 'Membeli...' : 'Beli, ${item.price} keping'),
        ),
      ],
      if (_error case final error?) ...[
        const SizedBox(height: 12),
        Semantics(
          liveRegion: true,
          child: Text(error, style: text.bodyMedium!.copyWith(color: p.error)),
        ),
      ],
    ];
  }
}
