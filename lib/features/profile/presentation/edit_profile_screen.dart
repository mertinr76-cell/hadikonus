import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import 'package:hadikonus/core/theme/app_colors.dart';
import 'package:hadikonus/features/auth/presentation/auth_controller.dart';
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
  String? _avatarUrl;
  String? _coverUrl;
  int _publicId = 0;
  String? _luckyId;
  Uint8List? _avatarPreview;
  Uint8List? _coverPreview;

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
    setState(() => _ready = true);
  }

  Future<void> _pickAvatar() async {
    final file = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1024,
      imageQuality: 85,
    );
    if (file == null) {
      return;
    }
    final bytes = await file.readAsBytes();
    setState(() => _avatarPreview = bytes);
    await _uploadAvatar(bytes, file.name);
  }

  Future<void> _pickCover() async {
    final file = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
      imageQuality: 85,
    );
    if (file == null) {
      return;
    }
    final bytes = await file.readAsBytes();
    setState(() => _coverPreview = bytes);
    await _uploadCover(bytes, file.name);
  }

  String _extOf(String name) {
    final parts = name.split('.');
    if (parts.length < 2) {
      return 'jpg';
    }
    return parts.last.toLowerCase();
  }

  Future<void> _uploadAvatar(Uint8List bytes, String name) async {
    final user = ref.read(authUserProvider);
    final repo = ref.read(profileRepositoryProvider);
    if (user == null || repo == null) {
      return;
    }
    setState(() => _busy = true);
    try {
      final url = await repo.uploadAvatar(
        userId: user.id,
        bytes: bytes,
        ext: _extOf(name),
      );
      setState(() => _avatarUrl = url);
    } on Object catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('$error')));
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _uploadCover(Uint8List bytes, String name) async {
    final user = ref.read(authUserProvider);
    final repo = ref.read(profileRepositoryProvider);
    if (user == null || repo == null) {
      return;
    }
    setState(() => _busy = true);
    try {
      final url = await repo.uploadCover(
        userId: user.id,
        bytes: bytes,
        ext: _extOf(name),
      );
      setState(() => _coverUrl = url);
    } on Object catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('$error')));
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
      await repo.updateProfile(
        userId: user.id,
        displayName: _name.text,
        username: _username.text,
        bio: _bio.text,
        avatarUrl: _avatarUrl,
        coverUrl: _coverUrl,
      );
      ref.invalidate(myProfileProvider);
      if (mounted) {
        context.pop();
      }
    } on Object catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('$error')));
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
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

    return Scaffold(
      appBar: AppBar(title: Text(l10n.editProfile)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          Text(l10n.coverPhotoLabel, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          InkWell(
            onTap: _busy ? null : () => unawaited(_pickCover()),
            borderRadius: BorderRadius.circular(18),
            child: Ink(
              height: 140,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                color: AppColors.nightChip.withValues(alpha: 0.12),
                border: Border.all(color: AppColors.gold.withValues(alpha: 0.4)),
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
              child: Center(
                child: Text(
                  l10n.changeCoverPhoto,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(l10n.avatarPhotoLabel, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Row(
            children: [
              CircleAvatar(
                radius: 40,
                backgroundColor: AppColors.nightChip,
                backgroundImage: _avatarPreview != null
                    ? MemoryImage(_avatarPreview!)
                    : (_avatarUrl != null && _avatarUrl!.isNotEmpty
                          ? NetworkImage(_avatarUrl!)
                          : null),
                child: (_avatarPreview == null &&
                        (_avatarUrl == null || _avatarUrl!.isEmpty))
                    ? const Icon(Icons.person, size: 36)
                    : null,
              ),
              const SizedBox(width: 16),
              FilledButton.tonal(
                onPressed: _busy ? null : () => unawaited(_pickAvatar()),
                child: Text(l10n.changeAvatarPhoto),
              ),
            ],
          ),
          const SizedBox(height: 12),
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
