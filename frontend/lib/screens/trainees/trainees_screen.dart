import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../models/user.dart';
import '../../services/auth_service.dart';
import '../../utils/theme.dart';
import '../../widgets/common.dart';

class TraineesScreen extends ConsumerStatefulWidget {
  const TraineesScreen({super.key});

  @override
  ConsumerState<TraineesScreen> createState() => _TraineesScreenState();
}

class _TraineesScreenState extends ConsumerState<TraineesScreen> {
  List<User> _trainees = [];
  Map<int, int> _unreadByTrainee = {};
  bool _loading = true;
  String? _error;
  int? _loadedTrainerId;

  @override
  void initState() {
    super.initState();
  }

  Future<void> _load() async {
    final authState = ref.read(authProvider);
    if (authState is! AuthAuthenticated) {
      if (!mounted) return;
      setState(() {
        _trainees = [];
        _unreadByTrainee = {};
        _loading = false;
        _error = null;
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final api = ref.read(apiServiceProvider);
      final trainees = await api.getTrainees(authState.user.id);

      final Map<int, int> unread = {};
      await Future.wait(trainees.map((t) async {
        try {
          final posts = await api.getTraineePosts(t.id);
          unread[t.id] = posts.where((p) => !p.isViewed).length;
        } catch (_) {
          unread[t.id] = 0;
        }
      }));

      if (mounted)
        setState(() {
          _trainees = trainees;
          _unreadByTrainee = unread;
          _loadedTrainerId = authState.user.id;
        });
    } on Exception catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _ensureLoaded(AuthState authState) {
    if (authState is! AuthAuthenticated) {
      _loadedTrainerId = null;
      return;
    }
    if (_loadedTrainerId == authState.user.id) return;
    _loadedTrainerId = authState.user.id;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _load();
    });
  }

  int get _totalUnread => _unreadByTrainee.values.fold(0, (a, b) => a + b);

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    _ensureLoaded(authState);

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: Row(children: [
          const Text('Ученики'),
          if (_totalUnread > 0) ...[
            const SizedBox(width: 8),
            _Badge(_totalUnread.toString()),
          ],
        ]),
        actions: [
          IconButton(icon: const Icon(Icons.refresh_outlined), onPressed: _load),
        ],
      ),
      body: () {
        if (_loading) return const Center(child: CircularProgressIndicator());
        if (_error != null) return ErrorView(message: _error!, onRetry: _load);
        if (_trainees.isEmpty) {
          return const EmptyState(
            icon: Icons.group_outlined,
            title: 'Нет учеников',
            subtitle: 'Когда ученики зарегистрируются,\nони появятся здесь',
          );
        }
        return RefreshIndicator(
          onRefresh: _load,
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: _trainees.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (_, i) {
              final t = _trainees[i];
              return _TraineeCard(
                key: ValueKey(t.id),
                trainee: t,
                unreadCount: _unreadByTrainee[t.id] ?? 0,
                onTap: () => context.go(
                  '/trainees/${t.id}/posts',
                  extra: {
                    'name': t.fullName,
                    'login': t.login,
                    'weight': t.weight,
                    'height': t.height,
                    'age': t.age,
                  },
                ),
              );
            },
          ),
        );
      }(),
    );
  }
}

class _TraineeCard extends ConsumerStatefulWidget {
  final User trainee;
  final int unreadCount;
  final VoidCallback onTap;

  const _TraineeCard({
    super.key,
    required this.trainee,
    required this.unreadCount,
    required this.onTap,
  });

  @override
  ConsumerState<_TraineeCard> createState() => _TraineeCardState();
}

class _TraineeCardState extends ConsumerState<_TraineeCard> {
  Uint8List? _avatarBytes;

  @override
  void initState() {
    super.initState();
    _loadAvatar();
  }

  @override
  void didUpdateWidget(covariant _TraineeCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.trainee.id != widget.trainee.id) {
      _avatarBytes = null;
      _loadAvatar();
    }
  }

  Future<void> _loadAvatar() async {
    try {
      final bytes = await ref.read(apiServiceProvider).getAvatar(widget.trainee.id);
      if (mounted && bytes != null) setState(() => _avatarBytes = bytes);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final hasUnread = widget.unreadCount > 0;
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: widget.onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: hasUnread ? AppTheme.primary.withValues(alpha: 0.5) : AppTheme.grey200,
              width: hasUnread ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              UserAvatar(
                initials: widget.trainee.initials,
                size: 50,
                image: _avatarBytes != null ? MemoryImage(_avatarBytes!) : null,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.trainee.fullName, style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 3),
                    Text('@${widget.trainee.login}',
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.copyWith(color: AppTheme.grey600)),
                    const SizedBox(height: 8),
                    Row(children: [
                      if (widget.trainee.weight != null) _Tag('${widget.trainee.weight} кг'),
                      if (widget.trainee.height != null) ...[
                        const SizedBox(width: 6),
                        _Tag('${widget.trainee.height} см'),
                      ],
                      if (widget.trainee.age != null) ...[
                        const SizedBox(width: 6),
                        _Tag('${widget.trainee.age} лет'),
                      ],
                      if (hasUnread) ...[
                        const SizedBox(width: 6),
                        _Badge('${widget.unreadCount} новых'),
                      ],
                    ]),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: AppTheme.grey400),
            ],
          ),
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  final String text;
  const _Tag(this.text);
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(color: AppTheme.grey100, borderRadius: BorderRadius.circular(8)),
        child: Text(text, style: const TextStyle(fontSize: 11, color: AppTheme.grey600)),
      );
}

class _Badge extends StatelessWidget {
  final String text;
  const _Badge(this.text);
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(color: AppTheme.primary, borderRadius: BorderRadius.circular(8)),
        child: Text(text,
            style: const TextStyle(fontSize: 11, color: Colors.white, fontWeight: FontWeight.w600)),
      );
}
