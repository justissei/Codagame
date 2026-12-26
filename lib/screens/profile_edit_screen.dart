import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../logic/content.dart';
import '../logic/profile.dart';
import '../logic/shop.dart';
import '../logic/stickers.dart';
import '../store/progress_store.dart';
import '../theme/motion.dart';
import '../theme/palette.dart';
import '../widgets/confirm_leave.dart';
import '../widgets/row_group.dart';
import '../widgets/settings_page.dart';
import '../widgets/sticker_tile.dart';

/// Ubah profil: the photo, and one form for the name, the description, the role
/// and the stickers to show.
class ProfileEditScreen extends StatefulWidget {
  const ProfileEditScreen({
    super.key,
    required this.course,
    required this.progress,
  });

  final Course course;
  final ProgressStore progress;

  @override
  State<ProfileEditScreen> createState() => _ProfileEditScreenState();
}

class _ProfileEditScreenState extends State<ProfileEditScreen> {
  Course get course => widget.course;
  ProgressStore get progress => widget.progress;

  /// What the form started with. The account may bring something newer
  /// meanwhile, which only a change made here replaces.
  late String _oldName = progress.name;
  late About _oldAbout = progress.about;

  late final _name = TextEditingController(text: _oldName);
  late final _bio = TextEditingController(text: _oldAbout.bio);
  late String? _role = _oldAbout.role;
  late List<String> _stickers = [
    for (final s in shownStickers(course, progress)) s.name,
  ];
  bool _stickersTouched = false;

  /// The form as the account would keep it.
  About get _about => (
    role: _role,
    bio: cleanBio(_bio.text),
    stickers: _stickersTouched ? _stickers.join(',') : _oldAbout.stickers,
  );

  bool get _changed => cleanName(_name.text) != _oldName || _about != _oldAbout;

  @override
  void initState() {
    super.initState();
    progress.addListener(_follow);
  }

  @override
  void dispose() {
    progress.removeListener(_follow);
    _name.dispose();
    _bio.dispose();
    super.dispose();
  }

  /// Shows what the account brings while nothing was changed here yet.
  void _follow() {
    if (_changed) return;
    setState(() {
      _oldName = progress.name;
      _oldAbout = progress.about;
      if (cleanName(_name.text) != _oldName) _name.text = _oldName;
      if (cleanBio(_bio.text) != _oldAbout.bio) _bio.text = _oldAbout.bio;
      _role = _oldAbout.role;
      _stickers = [for (final s in shownStickers(course, progress)) s.name];
    });
  }

  void _leave() => context.canPop() ? context.pop() : context.go('/profile');

  void _save() {
    final name = cleanName(_name.text), about = _about;
    // Saving tells [_follow], which must not undo the rest of the form.
    progress.removeListener(_follow);
    if (name != _oldName) progress.setName(name);
    if (about != _oldAbout) progress.setAbout(about);
    _leave();
  }

  void _toggle(Sticker s) => setState(() {
    _stickersTouched = true;
    if (!_stickers.remove(s.name)) _stickers.add(s.name);
  });

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([progress, _name, _bio]),
    builder: (context, _) => ConfirmLeave(
      active: _changed,
      title: 'Buang perubahan?',
      message: () => 'Yang barusan kamu ubah di profil belum disimpan.',
      stay: 'Lanjut mengubah',
      leave: 'Buang',
      onLeave: _leave,
      child: SettingsPage(
        title: 'Ubah profil',
        fallback: '/profile',
        children: [
          RowGroup(children: [_photo(context), _texts(context)]),
          _roles(context),
          _stickerPicker(context),
          FilledButton(
            onPressed: _changed ? _save : null,
            child: const Text('Simpan'),
          ),
        ],
      ),
    ),
  );

  Widget _photo(BuildContext context) {
    final photo = photoOf(course, progress);
    return GroupRow(
      leading: ProfilePhoto(photo, frame: frameOf(progress)),
      title: 'Foto profil',
      note: photo == null ? 'Pilih dari stikermu' : 'Stiker "${photo.title}"',
      onTap: () => context.push('/stickers'),
    );
  }

  Widget _texts(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return GroupBox(
      child: Column(
        spacing: 16,
        children: [
          TextField(
            key: const ValueKey('name'),
            controller: _name,
            style: text.bodyMedium,
            keyboardType: TextInputType.name,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            inputFormatters: [LengthLimitingTextInputFormatter(50)],
            decoration: const InputDecoration(labelText: 'Nama'),
          ),
          TextField(
            key: const ValueKey('bio'),
            controller: _bio,
            style: text.bodyMedium,
            minLines: 2,
            maxLines: 5,
            // One paragraph: Enter would only be cleaned away again.
            keyboardType: TextInputType.text,
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.done,
            maxLength: maxBio,
            decoration: InputDecoration(
              labelText: 'Tentang kamu',
              alignLabelWithHint: true,
              counterText: '${_bio.text.characters.length} dari $maxBio huruf',
            ),
          ),
        ],
      ),
    );
  }

  Widget _roles(BuildContext context) => RadioGroup<String>(
    groupValue: _role ?? '',
    onChanged: (role) => setState(() => _role = role!.isEmpty ? null : role),
    child: RowGroup(
      title: 'Arah belajarmu',
      children: [
        for (final (name, title) in [
          for (final r in Role.values) (r.name, r.title),
          // A radio's value can't be null.
          ('', 'Tidak ditampilkan'),
        ])
          Pressable(
            child: GroupBox(
              padding: EdgeInsets.zero,
              child: RadioListTile<String>(
                value: name,
                contentPadding: const EdgeInsets.fromLTRB(4, 0, 16, 0),
                horizontalTitleGap: 8,
                title: Text(
                  title,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
            ),
          ),
      ],
    ),
  );

  Widget _stickerPicker(BuildContext context) {
    final open = Sticker.values.where((s) => s.isOpen(course, progress));
    final full = _stickers.length >= maxShownStickers;
    return RowGroup(
      title: 'Stiker di profil',
      note: open.isEmpty
          ? null
          : '${_stickers.length} dari $maxShownStickers dipilih',
      children: [
        GroupBox(
          child: open.isEmpty
              ? Text(
                  'Stiker pertamamu terbuka setelah satu pelajaran selesai.',
                  style: Theme.of(context).textTheme.bodyMedium,
                )
              : Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final s in open)
                      _StickerChoice(
                        s,
                        chosen: _stickers.contains(s.name),
                        onTap: full && !_stickers.contains(s.name)
                            ? null
                            : () => _toggle(s),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}

/// A sticker to put on the profile, with a check on it once it is chosen.
class _StickerChoice extends StatelessWidget {
  const _StickerChoice(this.sticker, {required this.chosen, this.onTap});

  final Sticker sticker;
  final bool chosen;

  /// Null when no more fit.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = Theme.of(context).extension<Palette>()!;
    return Semantics(
      container: true,
      button: true,
      enabled: onTap != null,
      selected: chosen,
      label: sticker.title,
      onTap: onTap,
      excludeSemantics: true,
      child: Pressable(
        enabled: onTap != null,
        scale: Pressable.small,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              border: Border.all(
                width: 2,
                color: chosen ? p.ink : p.surface.withValues(alpha: 0),
              ),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Stack(
              children: [
                Opacity(
                  opacity: onTap == null ? 0.4 : 1,
                  child: StickerTile(sticker),
                ),
                if (chosen)
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: ColoredBox(
                      color: p.surface,
                      child: Icon(Icons.check, size: 18, color: p.ink),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
