import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../models/post.dart';
import '../../screens/posts/posts_screen.dart';
import '../../services/auth_service.dart';
import '../../utils/theme.dart';
import '../../widgets/common.dart';
import '../../widgets/post_card.dart';

class TraineePostsScreen extends ConsumerStatefulWidget {
  final int traineeId;
  final String traineeName;
  final String traineeLogin;
  final int? traineeWeight;
  final int? traineeHeight;
  final int? traineeAge;

  const TraineePostsScreen({
    super.key,
    required this.traineeId,
    required this.traineeName,
    required this.traineeLogin,
    this.traineeWeight,
    this.traineeHeight,
    this.traineeAge,
  });

  @override
  ConsumerState<TraineePostsScreen> createState() => _TraineePostsScreenState();
}

class _TraineePostsScreenState extends ConsumerState<TraineePostsScreen> {
  List<Post> _posts = [];
  bool _loading = true;
  String? _error;
  String _filter = 'all';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant TraineePostsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.traineeId != widget.traineeId) {
      _load();
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final posts = await ref.read(apiServiceProvider).getTraineePosts(widget.traineeId);
      posts.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      if (mounted) {
        setState(() => _posts = posts);
      }
    } on Exception catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _openPost(Post post) {
    if (!post.isViewed) {
      final idx = _posts.indexWhere((p) => p.id == post.id);
      if (idx != -1) setState(() => _posts[idx] = _posts[idx].copyWith(isViewed: true));
    }
    showSheet(
      context,
      PostDetailSheet(
        post: post,
        isTrainer: true,
        onReviewed: (updated) {
          final idx = _posts.indexWhere((p) => p.id == updated.id);
          if (idx != -1) setState(() => _posts[idx] = updated);
        },
      ),
    );
  }

  int get _unreadCount => _posts.where((p) => !p.isViewed).length;

  List<Post> get _filteredPosts => switch (_filter) {
        'reviewed' => _posts.where((p) => p.hasReview).toList(),
        'not_reviewed' => _posts.where((p) => !p.hasReview).toList(),
        _ => _posts,
      };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/trainees'),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(widget.traineeName),
            if (!_loading && _posts.isNotEmpty)
              Text(
                '${_posts.length} постов'
                '${_unreadCount > 0 ? ' · $_unreadCount непросмотрено' : ''}',
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: _unreadCount > 0 ? AppTheme.primary : AppTheme.grey600),
              ),
          ],
        ),
        actions: [
          IconButton(icon: const Icon(Icons.refresh_outlined), onPressed: _load),
        ],
      ),
      body: Column(
        children: [
          // Body stats strip
          if (widget.traineeWeight != null ||
              widget.traineeHeight != null ||
              widget.traineeAge != null)
            _StatsStrip(
              weight: widget.traineeWeight,
              height: widget.traineeHeight,
              age: widget.traineeAge,
            ),
          if (!_loading && _posts.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: Row(
                children: [
                  const Text('Фильтр:', style: TextStyle(color: AppTheme.grey600, fontSize: 14)),
                  const SizedBox(width: 8),
                  DropdownButton<String>(
                    value: _filter,
                    underline: const SizedBox(),
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.grey900,
                    ),
                    items: const [
                      DropdownMenuItem(value: 'all', child: Text('Все')),
                      DropdownMenuItem(value: 'reviewed', child: Text('С отзывом')),
                      DropdownMenuItem(value: 'not_reviewed', child: Text('Без отзыва')),
                    ],
                    onChanged: (v) => setState(() => _filter = v!),
                  ),
                ],
              ),
            ),
          Expanded(child: () {
            if (_loading) return const Center(child: CircularProgressIndicator());
            if (_error != null) return ErrorView(message: _error!, onRetry: _load);
            if (_posts.isEmpty) {
              return const EmptyState(
                icon: Icons.restaurant_menu_outlined,
                title: 'Нет постов',
                subtitle: 'Ученик ещё не добавил приёмы пищи',
              );
            }
            final displayed = _filteredPosts;
            if (displayed.isEmpty) {
              return const EmptyState(
                icon: Icons.filter_list_outlined,
                title: 'Ничего не найдено',
                subtitle: 'Попробуйте изменить фильтр',
              );
            }
            return RefreshIndicator(
              onRefresh: _load,
              child: ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: displayed.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (_, i) => PostCard(
                  key: ValueKey(displayed[i].id),
                  post: displayed[i],
                  isTrainer: true,
                  onTap: () => _openPost(displayed[i]),
                ),
              ),
            );
          }()),
        ],
      ),
    );
  }
}

class _StatsStrip extends StatelessWidget {
  final int? weight, height, age;
  const _StatsStrip({this.weight, this.height, this.age});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      child: Row(
        children: [
          if (age != null) _Stat('Возраст', '$age лет'),
          if (weight != null) ...[
            if (age != null) const SizedBox(width: 12),
            _Stat('Вес', '$weight кг'),
          ],
          if (height != null) ...[
            if (weight != null || age != null) const SizedBox(width: 12),
            _Stat('Рост', '$height см'),
          ],
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final String label, value;
  const _Stat(this.label, this.value);
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(color: AppTheme.grey100, borderRadius: BorderRadius.circular(10)),
        child: RichText(
          text: TextSpan(children: [
            TextSpan(
                text: '$label: ', style: const TextStyle(fontSize: 12, color: AppTheme.grey600)),
            TextSpan(
                text: value,
                style: const TextStyle(
                    fontSize: 12, color: AppTheme.grey900, fontWeight: FontWeight.w600)),
          ]),
        ),
      );
}

