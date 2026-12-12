import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:hadikonus/core/theme/app_colors.dart';
import 'package:hadikonus/core/theme/app_surfaces.dart';
import 'package:hadikonus/features/auth/presentation/auth_controller.dart';
import 'package:hadikonus/features/profile/data/gender.dart';
import 'package:hadikonus/features/profile/data/profile_repository.dart';
import 'package:hadikonus/features/profile/presentation/widgets/user_id_badges.dart';
import 'package:hadikonus/l10n/generated/app_localizations.dart';

class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _picker = ImagePicker();
  late final TextEditingController _name;
  late final TextEditingController _username;
  late final TextEditingController _bio;
  var _ready = false;
  var _busy = false;
  String? _status;
  String? _avatarUrl;
  String? _coverUrl;
  int _publicId = 0;
  String? _luckyId;
  Uint8List? _avatarPreview;
  Uint8List? _coverPreview;
  String _gender = ProfileGender.unspecified;
  String _country = 'TR';
  static const _genders = ProfileGender.all;
  static const _countries = [
    'TR',
    'AZ',
    'DE',
    'NL',
    'GB',
    'US',
    'FR',
    'SA',
    'AE',
    'IQ',
  ];

  @override
  void initState() {
    super.initState();
    _name = TextEditingController();
    _username = TextEditingController();
    _bio = TextEditingController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_load());
    });
  }

  Future<void> _load() async {
    final profile = await ref.read(myProfileProvider.future);
    if (!mounted || profile == null) {
      return;
    }
    _name.text = profile.displayName;
    _username.text = profile.username ?? '';
    _bio.text = profile.bio;
    _avatarUrl = profile.avatarUrl;
    _coverUrl = profile.coverUrl;
    _publicId = profile.publicId;
    _luckyId = profile.luckyId;
    final prefs = await SharedPreferences.getInstance();
    final fromDb = ProfileGender.normalize(profile.gender);
    final fromPrefs =
        prefs.getString('profile_gender_${profile.id}') ?? ProfileGender.unspecified;
    _gender = fromDb != ProfileGender.unspecified
        ? fromDb
        : ProfileGender.normalize(fromPrefs);
    _country = prefs.getString('profile_country_${profile.id}') ?? 'TR';
    setState(() => _ready = true);
  }

  Future<void> _pickAvatar() async {
    final file = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1280,
      imageQuality: 88,
    );
    if (file == null) {
      return;
    }
    final bytes = await file.readAsBytes();
    if (bytes.isEmpty) {
      _toast('Dosya okunamadı');
      return;
    }
    setState(() {
      _avatarPreview = bytes;
      _status = 'Profil fotoğrafı yükleniyor…';
    });
    await _uploadAndPersist(
      kind: _MediaKind.avatar,
      bytes: bytes,
      name: file.name,
      mimeType: file.mimeType,
    );
  }

  Future<void> _pickCover() async {
    final file = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1920,
      imageQuality: 88,
    );
    if (file == null) {
      return;
    }
    final bytes = await file.readAsBytes();
    if (bytes.isEmpty) {
      _toast('Dosya okunamadı');
      return;
    }
    setState(() {
      _coverPreview = bytes;
      _status = 'Kapak fotoğrafı yükleniyor…';
    });
    await _uploadAndPersist(
      kind: _MediaKind.cover,
      bytes: bytes,
      name: file.name,
      mimeType: file.mimeType,
    );
  }

  String _extOf(String name, String? mime) {
    final parts = name.split('.');
    if (parts.length >= 2) {
      final ext = parts.last.toLowerCase();
      if (ext.isNotEmpty && ext.length <= 5) {
        return ext;
      }
    }
    if (mime == 'image/png') {
      return 'png';
    }
    if (mime == 'image/webp') {
      return 'webp';
    }
    return 'jpg';
  }

  Future<void> _uploadAndPersist({
    required _MediaKind kind,
    required Uint8List bytes,
    required String name,
    String? mimeType,
  }) async {
    final user = ref.read(authUserProvider);
    final repo = ref.read(profileRepositoryProvider);
    if (user == null || repo == null) {
      _toast('Oturum bulunamadı. Tekrar giriş yap.');
      return;
    }
    setState(() => _busy = true);
    try {
      final ext = _extOf(name, mimeType);
      final url = kind == _MediaKind.avatar
          ? await repo.uploadAvatar(
              userId: user.id,
              bytes: bytes,
              ext: ext,
              mimeType: mimeType,
            )
          : await repo.uploadCover(
              userId: user.id,
              bytes: bytes,
              ext: ext,
              mimeType: mimeType,
            );

      if (kind == _MediaKind.avatar) {
        _avatarUrl = url;
      } else {
        _coverUrl = url;
      }

      // Upload sonrası hemen profile yaz — “Kaydet” unutulmasın.
      await repo.updateProfile(
        userId: user.id,
        displayName: _name.text.trim().isEmpty ? 'Üye' : _name.text,
        username: _username.text,
        bio: _bio.text,
        avatarUrl: _avatarUrl,
        coverUrl: _coverUrl,
      );
      ref.invalidate(myProfileProvider);
      if (mounted) {
        setState(() => _status = kind == _MediaKind.avatar
            ? 'Profil fotoğrafı kaydedildi'
            : 'Kapak fotoğrafı kaydedildi');
        _toast(_status!);
      }
    } on Object catch (error) {
      if (mounted) {
        setState(() => _status = null);
        _toast('$error');
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    final user = ref.read(authUserProvider);
    final repo = ref.read(profileRepositoryProvider);
    if (user == null || repo == null) {
      return;
    }
    setState(() => _busy = true);
    try {
      try {
        await repo.updateProfile(
          userId: user.id,
          displayName: _name.text,
          username: _username.text,
          bio: _bio.text,
          avatarUrl: _avatarUrl,
          coverUrl: _coverUrl,
          gender: ProfileGender.normalize(_gender),
        );
      } on Object {
        // gender kolonu henüz yoksa diğer alanları yine kaydet.
        await repo.updateProfile(
          userId: user.id,
          displayName: _name.text,
          username: _username.text,
          bio: _bio.text,
          avatarUrl: _avatarUrl,
          coverUrl: _coverUrl,
        );
      }
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('profile_gender_${user.id}', _gender);
      await prefs.setString('profile_country_${user.id}', _country);
      ref.invalidate(myProfileProvider);
      if (mounted) {
        context.pop();
      }
    } on Object catch (error) {
      if (mounted) {
        _toast('$error');
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  void dispose() {
    _name.dispose();
    _username.dispose();
    _bio.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (!_ready) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.editProfile)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final ImageProvider? avatarImage = _avatarPreview != null
        ? MemoryImage(_avatarPreview!)
        : (_avatarUrl != null && _avatarUrl!.isNotEmpty
              ? NetworkImage(_avatarUrl!)
              : null);

    final s = AppSurfaces.of(context);
    return Scaffold(
      backgroundColor: s.page,
      appBar: AppBar(
        backgroundColor: s.card,
        foregroundColor: s.ink,
        title: Text(l10n.editProfile),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          Text(
            l10n.coverPhotoLabel,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          InkWell(
            onTap: _busy ? null : () => unawaited(_pickCover()),
            borderRadius: BorderRadius.circular(18),
            child: Ink(
              height: 150,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                color: const Color(0xFFE8EAF0),
                border: Border.all(color: AppColors.teal.withValues(alpha: 0.45)),
                image: _coverPreview != null
                    ? DecorationImage(
                        image: MemoryImage(_coverPreview!),
                        fit: BoxFit.cover,
                      )
                    : (_coverUrl != null && _coverUrl!.isNotEmpty
                          ? DecorationImage(
                              image: NetworkImage(_coverUrl!),
                              fit: BoxFit.cover,
                            )
                          : null),
              ),
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  color: Colors.black.withValues(alpha: 0.25),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.photo_camera, color: Colors.white, size: 28),
                    const SizedBox(height: 6),
                    Text(
                      l10n.changeCoverPhoto,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            l10n.avatarPhotoLabel,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  CircleAvatar(
                    radius: 44,
                    backgroundColor: AppColors.teal.withValues(alpha: 0.2),
                    backgroundImage: avatarImage,
                    child: avatarImage == null
                        ? const Icon(Icons.person, size: 40)
                        : null,
                  ),
                  Positioned(
                    right: -2,
                    bottom: -2,
                    child: Material(
                      color: AppColors.coral,
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: _busy ? null : () => unawaited(_pickAvatar()),
                        child: const Padding(
                          padding: EdgeInsets.all(8),
                          child: Icon(
                            Icons.camera_alt,
                            size: 16,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FilledButton.icon(
                      onPressed: _busy ? null : () => unawaited(_pickAvatar()),
                      icon: const Icon(Icons.image_outlined),
                      label: Text(l10n.changeAvatarPhoto),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Galeriden seç · yüklenince otomatik kaydedilir',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (_busy || _status != null) ...[
            const SizedBox(height: 12),
            if (_busy) const LinearProgressIndicator(),
            if (_status != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  _status!,
                  style: const TextStyle(
                    color: AppColors.tealDeep,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
          ],
          const SizedBox(height: 14),
          UserIdBadges(publicId: _publicId, luckyId: _luckyId),
          const SizedBox(height: 4),
          Text(
            l10n.profileIdHelp,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 20),
          Form(
            key: _formKey,
            child: Column(
              children: [
                TextFormField(
                  controller: _name,
                  decoration: InputDecoration(
                    labelText: l10n.displayNameLabel,
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return l10n.requiredField;
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _username,
                  decoration: InputDecoration(
                    labelText: l10n.usernameLabel,
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  // ignore: deprecated_member_use
                  value: _gender,
                  decoration: const InputDecoration(labelText: 'Cinsiyet'),
                  items: [
                    for (final g in _genders)
                      DropdownMenuItem(
                        value: g,
                        child: Row(
                          children: [
                            Icon(ProfileGender.icon(g),
                                size: 18, color: ProfileGender.badgeColor(g)),
                            const SizedBox(width: 8),
                            Text(ProfileGender.labelTr(g)),
                          ],
                        ),
                      ),
                  ],
                  onChanged: (v) {
                    if (v != null) {
                      setState(() => _gender = v);
                    }
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  // ignore: deprecated_member_use
                  value: _country,
                  decoration: const InputDecoration(labelText: 'Ülke'),
                  items: [
                    for (final c in _countries)
                      DropdownMenuItem(value: c, child: Text(c)),
                  ],
                  onChanged: (v) {
                    if (v != null) {
                      setState(() => _country = v);
                    }
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _bio,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: l10n.bioLabel,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _busy ? null : () => unawaited(_save()),
            child: Text(_busy ? l10n.pleaseWait : l10n.saveAction),
          ),
        ],
      ),
    );
  }
}

enum _MediaKind { avatar, cover }
