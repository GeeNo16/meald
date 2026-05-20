import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../models/user.dart';
import '../../services/auth_service.dart';
import '../../utils/theme.dart';
import '../../widgets/common.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  Uint8List? _avatarBytes;
  bool _loadingAvatar = false;
  int? _traineeCount;
  int? _postCount;
  int? _loadedUserId;

  @override
  void initState() {
    super.initState();
  }

  Future<void> _loadExtras() async {
    final state = ref.read(authProvider);
    if (state is! AuthAuthenticated) {
      if (!mounted) return;
      setState(() {
        _avatarBytes = null;
        _traineeCount = null;
        _postCount = null;
        _loadingAvatar = false;
      });
      return;
    }
    final user = state.user;
    final api = ref.read(apiServiceProvider);

    setState(() => _loadingAvatar = true);
    try {
      final bytes = await api.getAvatar(user.id);
      if (mounted) setState(() => _avatarBytes = bytes);
    } catch (_) {}
    if (mounted) setState(() => _loadingAvatar = false);

    try {
      if (user.isTrainer) {
        final trainees = await api.getTrainees(user.id);
        if (mounted) setState(() => _traineeCount = trainees.length);
      } else {
        final posts = await api.getMyPosts();
        if (mounted) setState(() => _postCount = posts.length);
      }
    } catch (_) {}
  }

  void _ensureLoaded(AuthState authState) {
    if (authState is! AuthAuthenticated) {
      _loadedUserId = null;
      return;
    }
    if (_loadedUserId == authState.user.id) return;
    _loadedUserId = authState.user.id;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadExtras();
    });
  }

  Future<void> _pickAvatar() async {
    final picker = ImagePicker();
    final file = await picker.pickImage(source: ImageSource.gallery, imageQuality: 85);
    if (file == null || !mounted) return;

    final bytes = await file.readAsBytes();
    final state = ref.read(authProvider);
    if (state is! AuthAuthenticated) return;
    final api = ref.read(apiServiceProvider);

    try {
      if (_avatarBytes != null) {
        await api.updateAvatar(state.user.id, bytes, file.name);
      } else {
        await api.uploadAvatar(state.user.id, bytes, file.name);
      }
      setState(() => _avatarBytes = bytes);
      if (mounted) showSuccess(context, 'Аватар обновлён');
    } on Exception catch (e) {
      if (mounted) showError(context, e.toString());
    }
  }

  void _showEditDialog(User user) {
    showDialog(
      context: context,
      builder: (_) => _EditProfileDialog(
        user: user,
        onSaved: _loadExtras,
      ),
    );
  }

  Future<void> _confirmLogout() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Выйти?'),
        content: const Text('Вы уверены, что хотите выйти из аккаунта?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Отмена'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Выйти', style: TextStyle(color: AppTheme.error)),
          ),
        ],
      ),
    );
    if (ok == true && mounted) {
      await ref.read(authProvider.notifier).logout();
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    _ensureLoaded(authState);
    if (authState is! AuthAuthenticated) return const SizedBox();
    final user = authState.user;

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Профиль'),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => _showEditDialog(user),
            tooltip: 'Редактировать',
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: _confirmLogout,
            tooltip: 'Выйти',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await ref.read(authProvider.notifier).refreshUser();
          await _loadExtras();
        },
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            _ProfileHeader(
              user: user,
              avatarBytes: _avatarBytes,
              loadingAvatar: _loadingAvatar,
              onAvatarTap: _pickAvatar,
            ),
            const SizedBox(height: 20),
            _StatsRow(
              user: user,
              traineeCount: _traineeCount,
              postCount: _postCount,
            ),
            const SizedBox(height: 20),
            _InfoCard(user: user),
            const SizedBox(height: 20),
            if (user.isTrainer) _IdCard(userId: user.id),
          ],
        ),
      ),
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  final User user;
  final Uint8List? avatarBytes;
  final bool loadingAvatar;
  final VoidCallback onAvatarTap;

  const _ProfileHeader({
    required this.user,
    required this.avatarBytes,
    required this.loadingAvatar,
    required this.onAvatarTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.grey200),
      ),
      child: Row(
        children: [
          Stack(
            children: [
              UserAvatar(
                initials: user.initials,
                size: 72,
                image: avatarBytes != null ? MemoryImage(avatarBytes!) : null,
                onTap: onAvatarTap,
              ),
              Positioned(
                bottom: 0,
                right: 0,
                child: Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: AppTheme.primary,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                  child: const Icon(Icons.camera_alt, color: Colors.white, size: 12),
                ),
              ),
            ],
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user.fullName,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 4),
                Text(
                  '@${user.login}',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppTheme.grey600),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: user.isTrainer ? const Color(0xFFE8F5E9) : const Color(0xFFFFEDE6),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    user.isTrainer ? 'Тренер' : 'Ученик',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: user.isTrainer ? AppTheme.success : AppTheme.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatsRow extends StatelessWidget {
  final User user;
  final int? traineeCount;
  final int? postCount;

  const _StatsRow({required this.user, this.traineeCount, this.postCount});

  @override
  Widget build(BuildContext context) {
    final stats = <Widget>[];

    if (user.isTrainer) {
      stats.add(Expanded(
        child: StatChip(
          icon: Icons.group_outlined,
          label: 'Учеников',
          value: traineeCount?.toString() ?? '—',
        ),
      ));
    } else {
      stats.add(Expanded(
        child: StatChip(
          icon: Icons.restaurant_menu_outlined,
          label: 'Постов',
          value: postCount?.toString() ?? '—',
        ),
      ));
      if (user.weight != null) {
        stats.add(const SizedBox(width: 10));
        stats.add(Expanded(
          child: StatChip(
            icon: Icons.monitor_weight_outlined,
            label: 'Вес (кг)',
            value: '${user.weight}',
            color: AppTheme.grey800,
          ),
        ));
      }
      if (user.height != null) {
        stats.add(const SizedBox(width: 10));
        stats.add(Expanded(
          child: StatChip(
            icon: Icons.height,
            label: 'Рост (см)',
            value: '${user.height}',
            color: AppTheme.grey800,
          ),
        ));
      }
    }

    if (stats.isEmpty) return const SizedBox();
    return Row(children: stats);
  }
}

class _InfoCard extends StatelessWidget {
  final User user;

  const _InfoCard({required this.user});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.grey200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Информация', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),
          if (user.age != null)
            _InfoRow(icon: Icons.cake_outlined, label: 'Возраст', value: '${user.age} лет'),
          if (user.trainer != null)
            _InfoRow(
              icon: Icons.fitness_center,
              label: 'Тренер',
              value: user.trainer!.fullName,
            ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoRow({required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppTheme.grey600),
          const SizedBox(width: 12),
          Text(label,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppTheme.grey600)),
          const Spacer(),
          Text(value, style: Theme.of(context).textTheme.titleMedium),
        ],
      ),
    );
  }
}

class _IdCard extends StatelessWidget {
  final int userId;

  const _IdCard({required this.userId});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppTheme.primary, AppTheme.primaryDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const Icon(Icons.badge_outlined, color: Colors.white, size: 22),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Ваш ID',
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
              Text(
                '#$userId',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1,
                ),
              ),
            ],
          ),
          const Spacer(),
          Text(
            'Поделитесь с учениками',
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _EditProfileDialog extends ConsumerStatefulWidget {
  final User user;
  final VoidCallback onSaved;

  const _EditProfileDialog({required this.user, required this.onSaved});

  @override
  ConsumerState<_EditProfileDialog> createState() => _EditProfileDialogState();
}

class _EditProfileDialogState extends ConsumerState<_EditProfileDialog> {
  late final _nameCtrl = TextEditingController(text: widget.user.name);
  late final _surnameCtrl = TextEditingController(text: widget.user.surname);
  late final _ageCtrl = TextEditingController(text: widget.user.age?.toString() ?? '');
  late final _weightCtrl = TextEditingController(text: widget.user.weight?.toString() ?? '');
  late final _heightCtrl = TextEditingController(text: widget.user.height?.toString() ?? '');
  bool _isLoading = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _surnameCtrl.dispose();
    _ageCtrl.dispose();
    _weightCtrl.dispose();
    _heightCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _isLoading = true);
    final data = <String, dynamic>{
      if (_nameCtrl.text.trim().isNotEmpty) 'name': _nameCtrl.text.trim(),
      if (_surnameCtrl.text.trim().isNotEmpty) 'surname': _surnameCtrl.text.trim(),
      if (_ageCtrl.text.isNotEmpty) 'age': int.tryParse(_ageCtrl.text),
      if (widget.user.isTrainee && _weightCtrl.text.isNotEmpty)
        'weight': int.tryParse(_weightCtrl.text),
      if (widget.user.isTrainee && _heightCtrl.text.isNotEmpty)
        'height': int.tryParse(_heightCtrl.text),
    };

    try {
      await ref.read(authProvider.notifier).updateUser(widget.user.id, data);
      if (mounted) {
        Navigator.pop(context);
        widget.onSaved();
        showSuccess(context, 'Профиль обновлён');
      }
    } on Exception catch (e) {
      if (mounted) showError(context, e.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Редактировать профиль'),
      content: SizedBox(
        width: 400,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _nameCtrl,
                      decoration: const InputDecoration(labelText: 'Имя'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _surnameCtrl,
                      decoration: const InputDecoration(labelText: 'Фамилия'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _ageCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Возраст'),
              ),
              if (widget.user.isTrainee) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _weightCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Вес (кг)'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _heightCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Рост (см)'),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Отмена'),
        ),
        ElevatedButton(
          onPressed: _isLoading ? null : _save,
          child: _isLoading
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
              : const Text('Сохранить'),
        ),
      ],
    );
  }
}

