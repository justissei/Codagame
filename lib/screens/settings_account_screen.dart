import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../logic/content.dart';
import '../logic/shop.dart';
import '../logic/stickers.dart';
import '../logic/sync.dart';
import '../store/progress_store.dart';
import '../theme/app_theme.dart';
import '../theme/palette.dart';
import '../widgets/confirm.dart';
import '../widgets/panel.dart';
import '../widgets/settings_page.dart';
import '../widgets/sticker_tile.dart';
import '../widgets/tap_row.dart';
import '../widgets/unsent_dialog.dart';

/// Akun: the profile photo, the name, the email and its sync, the password, and signing out.
class AccountSettingsScreen extends StatelessWidget {
  const AccountSettingsScreen({
    super.key,
    required this.course,
    required this.progress,
    required this.account,
  });

  final Course course;
  final ProgressStore progress;
  final AccountSync account;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([progress, account]),
    builder: (context, _) => SettingsPage(
      title: 'Akun',
      children: [
        _PhotoRow(photoOf(course, progress), frameOf(progress)),
        _NamePanel(progress.name, progress),
        if (account.available) _AccountPanel(account),
        if (account.signedIn) ...const [
          _SoonPanel('Verifikasi dua langkah (2FA)'),
          _SoonPanel('Nomor HP'),
        ],
        if (account.signedIn) _SignOutButton(account),
      ],
    ),
  );
}

class _PhotoRow extends StatelessWidget {
  const _PhotoRow(this.photo, this.frame);

  final Sticker? photo;
  final ShopItem? frame;

  @override
  Widget build(BuildContext context) {
    final p = Theme.of(context).extension<Palette>()!;
    final text = Theme.of(context).textTheme;
    final note = photo == null
        ? 'Pilih dari stikermu'
        : 'Stiker "${photo!.title}"';
    return TapCard(
      label: 'Foto profil. $note',
      onTap: () => context.push('/stickers'),
      child: Row(
        children: [
          ProfilePhoto(photo, frame: frame),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Foto profil', style: text.titleMedium),
                Text(note, style: text.bodySmall),
              ],
            ),
          ),
          Icon(Icons.chevron_right, color: p.inkMuted),
        ],
      ),
    );
  }
}

class _AccountPanel extends StatelessWidget {
  const _AccountPanel(this.account);

  final AccountSync account;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final unsent = account.unsentWork;

    final (title, body, signIn) = switch (account) {
      AccountSync(signedIn: false) => (
        'Belum masuk',
        'Masuk pakai email biar progresmu ikut ke HP lain.',
        'Masuk',
      ),
      AccountSync(sessionEnded: true) => (
        'Sesimu habis',
        'Masuk lagi biar progres barumu ikut terkirim. '
            'Pelajaran tetap bisa dibuka.',
        'Masuk lagi',
      ),
      _ => (
        account.email ?? 'Akunmu',
        unsent != null
            ? '$unsent belum terkirim. Nanti dicoba lagi sendiri.'
            : account.failed
            ? 'Belum tersambung. Nanti dicoba lagi sendiri.'
            : 'Semua progres tersimpan',
        null,
      ),
    };

    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: text.titleMedium),
          const SizedBox(height: 4),
          Text(body, style: text.bodyMedium),
          if (signIn != null) ...[
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => context.push('/auth'),
              child: Text(signIn),
            ),
          ] else ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                FilledButton(
                  style: smallButton,
                  onPressed: () => context.push('/settings/email'),
                  child: const Text('Ganti email'),
                ),
                FilledButton(
                  style: smallButton,
                  onPressed: () => context.push('/settings/password'),
                  child: Text(
                    account.hasPassword ? 'Ganti password' : 'Atur password',
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Something the account will offer later.
class _SoonPanel extends StatelessWidget {
  const _SoonPanel(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: text.titleMedium),
          const SizedBox(height: 4),
          Text('Segera hadir', style: text.bodyMedium),
        ],
      ),
    );
  }
}

class _SignOutButton extends StatefulWidget {
  const _SignOutButton(this.account);

  final AccountSync account;

  @override
  State<_SignOutButton> createState() => _SignOutButtonState();
}

class _SignOutButtonState extends State<_SignOutButton> {
  bool _leaving = false;

  Future<void> _signOut() async {
    final account = widget.account;
    final sure = await confirm(
      context,
      title: 'Keluar dari akun?',
      message:
          '${account.unsentWork != null ? 'Progres yang belum terkirim dikirim dulu. ' : 'Progresmu tersimpan di akun dan balik lagi waktu kamu masuk. '}'
          'Kode mini proyek dan pengaturan di HP ini ikut terhapus.',
      yes: 'Keluar',
    );
    if (!mounted || !sure) return;
    setState(() => _leaving = true);
    if (!await account.signOut() &&
        mounted &&
        await confirmDiscardUnsent(
          context,
          account.unsentWork ?? 'Progres',
          confirm: 'Tetap keluar',
        )) {
      await account.signOut(discardUnsent: true);
    }
    if (mounted) setState(() => _leaving = false);
  }

  @override
  Widget build(BuildContext context) {
    final p = Theme.of(context).extension<Palette>()!;
    return FilledButton(
      style: filledStyle(p.danger, p.onDanger, p.ink),
      onPressed: _leaving ? null : _signOut,
      child: Text(_leaving ? 'Sebentar...' : 'Keluar'),
    );
  }
}

class _NamePanel extends StatefulWidget {
  const _NamePanel(this.name, this.progress);

  final String name;
  final ProgressStore progress;

  @override
  State<_NamePanel> createState() => _NamePanelState();
}

class _NamePanelState extends State<_NamePanel> {
  late final _field = TextEditingController(text: widget.name);

  @override
  void didUpdateWidget(_NamePanel old) {
    super.didUpdateWidget(old);
    // A name from the account must not wipe what is being typed.
    if (widget.name != old.name && _field.text == old.name) {
      _field.text = widget.name;
    }
  }

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  void _save() {
    final name = cleanName(_field.text);
    _field.text = name;
    FocusScope.of(context).unfocus();
    widget.progress.setName(name);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Nama pengguna', style: text.titleMedium),
          const SizedBox(height: 4),
          Text(
            'Dipakai untuk menyapamu di Beranda, boleh dikosongkan.',
            style: text.bodyMedium,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _field,
            style: text.bodyMedium,
            keyboardType: TextInputType.name,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.done,
            inputFormatters: [LengthLimitingTextInputFormatter(50)],
            decoration: const InputDecoration(labelText: 'Namamu'),
            onSubmitted: (_) => _save(),
          ),
          const SizedBox(height: 12),
          ListenableBuilder(
            listenable: _field,
            builder: (context, _) {
              final saved = cleanName(_field.text) == widget.name;
              return FilledButton(
                onPressed: saved ? null : _save,
                child: Text(
                  saved && widget.name.isNotEmpty ? 'Tersimpan' : 'Simpan',
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
