import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../models/post.dart';
import '../../services/auth_service.dart';
import '../../utils/theme.dart';
import '../../widgets/common.dart';
import '../../widgets/post_card.dart';

class PostsScreen extends ConsumerStatefulWidget {
  const PostsScreen({super.key});

  @override
  ConsumerState<PostsScreen> createState() => _PostsScreenState();
}

class _PostsScreenState extends ConsumerState<PostsScreen> {
  List<Post> _posts = [];
  bool _loading = true;
  String? _error;
  int? _loadedUserId;
  Set<int> _favorites = {};
  String _filter = 'all';

  @override
  void initState() {
    super.initState();
  }

  Future<void> _load() async {
    final authState = ref.read(authProvider);
    if (authState is! AuthAuthenticated) {
      if (!mounted) return;
      setState(() {
        _posts = [];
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
      final posts = await ref.read(apiServiceProvider).getMyPosts();
      posts.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      if (mounted) {
        setState(() {
          _posts = posts;
          _loadedUserId = authState.user.id;
        });
      }
    } on Exception catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _ensureLoaded(AuthState authState) {
    if (authState is! AuthAuthenticated) {
      _loadedUserId = null;
      return;
    }
    if (_loadedUserId == authState.user.id) return;
    _loadedUserId = authState.user.id;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _load();
        _loadFavorites(authState.user.id);
      }
    });
  }

  List<Post> get _filteredPosts {
    final base = switch (_filter) {
      'reviewed' => _posts.where((p) => p.hasReview).toList(),
      'not_reviewed' => _posts.where((p) => !p.hasReview).toList(),
      'favorites' => _posts.where((p) => _favorites.contains(p.id)).toList(),
      _ => _posts,
    };
    return base;
  }

  Future<void> _loadFavorites(int userId) async {
    final prefs = await SharedPreferences.getInstance();
    final ids = prefs.getStringList('favorites_$userId') ?? [];
    if (mounted) setState(() => _favorites = ids.map(int.parse).toSet());
  }

  Future<void> _toggleFavorite(int postId) async {
    final authState = ref.read(authProvider);
    if (authState is! AuthAuthenticated) return;
    setState(() {
      if (_favorites.contains(postId)) {
        _favorites.remove(postId);
      } else {
        _favorites.add(postId);
      }
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      'favorites_${authState.user.id}',
      _favorites.map((e) => e.toString()).toList(),
    );
  }

  void _openCreate() => _openForm(null);
  void _openEdit(Post post) => _openForm(post);

  void _openForm(Post? post) =>
      showSheet(context, PostFormSheet(post: post, onSaved: _load));

  void _openDetail(Post post) =>
      showSheet(context, PostDetailSheet(post: post, isTrainer: false));

  Future<void> _delete(Post post) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Удалить пост?'),
        content: Text('«${post.title}» будет удалён безвозвратно.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Отмена'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Удалить', style: TextStyle(color: AppTheme.error)),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await ref.read(apiServiceProvider).deletePost(post.id);
      await _load();
      if (mounted) showSuccess(context, 'Пост удалён');
    } on Exception catch (e) {
      if (mounted) showError(context, e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    _ensureLoaded(authState);

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(title: const Text('Мои приёмы пищи')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openCreate,
        backgroundColor: AppTheme.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Добавить'),
      ),
      body: () {
        if (_loading) return const Center(child: CircularProgressIndicator());
        if (_error != null) return ErrorView(message: _error!, onRetry: _load);
        if (_posts.isEmpty) {
          return EmptyState(
            icon: Icons.restaurant_menu_outlined,
            title: 'Нет постов',
            subtitle: 'Добавьте первый приём пищи',
            actionLabel: 'Добавить',
            onAction: _openCreate,
          );
        }
        final displayed = _filteredPosts;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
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
                      DropdownMenuItem(value: 'favorites', child: Text('Избранные')),
                    ],
                    onChanged: (v) => setState(() => _filter = v!),
                  ),
                ],
              ),
            ),
            Expanded(
              child: displayed.isEmpty
                  ? const EmptyState(
                      icon: Icons.filter_list_outlined,
                      title: 'Ничего не найдено',
                      subtitle: 'Попробуйте изменить фильтр',
                    )
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 10, 16, 100),
                        itemCount: displayed.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (_, i) => PostCard(
                          key: ValueKey(displayed[i].id),
                          post: displayed[i],
                          isTrainer: false,
                          isFavorite: _favorites.contains(displayed[i].id),
                          onTap: () => _openDetail(displayed[i]),
                          onEdit: () => _openEdit(displayed[i]),
                          onDelete: () => _delete(displayed[i]),
                          onFavorite: () => _toggleFavorite(displayed[i].id),
                        ),
                      ),
                    ),
            ),
          ],
        );
      }(),
    );
  }
}

class PostFormSheet extends ConsumerStatefulWidget {
  final Post? post;
  final VoidCallback onSaved;
  const PostFormSheet({super.key, this.post, required this.onSaved});

  @override
  ConsumerState<PostFormSheet> createState() => _PostFormSheetState();
}

class _PostFormSheetState extends ConsumerState<PostFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final _titleCtrl = TextEditingController(text: widget.post?.title ?? '');
  late final _descCtrl = TextEditingController(text: widget.post?.description ?? '');
  late final _kcalCtrl = TextEditingController(text: widget.post?.energyValue?.toString() ?? '');
  Uint8List? _picBytes;
  bool _loadingPic = false;
  bool _saving = false;
  late bool _showCalories;
  bool get _isEdit => widget.post != null;

  @override
  void initState() {
    super.initState();
    _showCalories = widget.post?.energyValue != null;
    if (_isEdit) _loadPic();
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _kcalCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadPic() async {
    setState(() => _loadingPic = true);
    try {
      final b = await ref.read(apiServiceProvider).getPostPicture(widget.post!.id);
      if (mounted) setState(() => _picBytes = b);
    } catch (_) {}
    if (mounted) setState(() => _loadingPic = false);
  }

  Future<void> _pickImage() async {
    final f = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 80);
    if (f == null) return;
    setState(() => _picBytes = null);
    final b = await f.readAsBytes();
    if (mounted) setState(() => _picBytes = b);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final api = ref.read(apiServiceProvider);
      final data = {
        'title': _titleCtrl.text.trim(),
        if (_descCtrl.text.trim().isNotEmpty) 'description': _descCtrl.text.trim(),
        if (_kcalCtrl.text.isNotEmpty) 'energy_value': int.tryParse(_kcalCtrl.text),
      };
      late int postId;
      if (_isEdit) {
        await api.updatePost(widget.post!.id, data);
        postId = widget.post!.id;
      } else {
        postId = await api.createPost(data);
      }
      if (_picBytes != null) {
        if (_isEdit) {
          await api.updatePostPicture(postId, _picBytes!, 'photo.jpg');
        } else {
          await api.uploadPostPicture(postId, _picBytes!, 'photo.jpg');
        }
      }
      if (mounted) {
        Navigator.pop(context);
        widget.onSaved();
        showSuccess(context, _isEdit ? 'Пост обновлён' : 'Пост создан');
      }
    } on Exception catch (e) {
      if (mounted) showError(context, e.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Handle
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                      color: AppTheme.grey200, borderRadius: BorderRadius.circular(4)),
                ),
              ),
              Row(
                children: [
                  Text(_isEdit ? 'Редактировать' : 'Новый приём пищи',
                      style: Theme.of(context).textTheme.headlineSmall),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              // Photo
              _buildPhotoPicker(),
              const SizedBox(height: 14),
              TextFormField(
                controller: _titleCtrl,
                decoration: const InputDecoration(labelText: 'Название *'),
                validator: (v) => v == null || v.trim().isEmpty ? 'Обязательное поле' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descCtrl,
                maxLines: 3,
                decoration: const InputDecoration(labelText: 'Описание', alignLabelWithHint: true),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Icon(Icons.local_fire_department_outlined,
                      size: 18, color: AppTheme.grey600),
                  const SizedBox(width: 8),
                  Text('Указать калорийность',
                      style: Theme.of(context)
                          .textTheme
                          .bodyMedium
                          ?.copyWith(color: AppTheme.grey900)),
                  const Spacer(),
                  Switch(
                    value: _showCalories,
                    activeColor: AppTheme.primary,
                    onChanged: (v) => setState(() {
                      _showCalories = v;
                      if (!v) _kcalCtrl.clear();
                    }),
                  ),
                ],
              ),
              if (_showCalories) ...[
                const SizedBox(height: 8),
                TextFormField(
                  controller: _kcalCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                      labelText: 'Калорийность (ккал)',
                      prefixIcon: Icon(Icons.local_fire_department_outlined)),
                  validator: (v) {
                    if (v == null || v.isEmpty) return null;
                    final n = int.tryParse(v);
                    if (n == null || n <= 1) return 'Введите число больше 1';
                    return null;
                  },
                ),
              ],
              const SizedBox(height: 20),
              PrimaryButton(
                label: _isEdit ? 'Сохранить' : 'Опубликовать',
                isLoading: _saving,
                onPressed: _save,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPhotoPicker() {
    if (_loadingPic) {
      return Container(
        height: 140,
        decoration: BoxDecoration(color: AppTheme.grey100, borderRadius: BorderRadius.circular(12)),
        child: const Center(child: CircularProgressIndicator()),
      );
    }
    if (_picBytes != null) {
      return Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.memory(_picBytes!, height: 160, width: double.infinity, fit: BoxFit.cover),
          ),
          Positioned(
            top: 6,
            right: 6,
            child: GestureDetector(
              onTap: () => setState(() => _picBytes = null),
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration:
                    BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(8)),
                child: const Icon(Icons.close, color: Colors.white, size: 16),
              ),
            ),
          ),
        ],
      );
    }
    return GestureDetector(
      onTap: _pickImage,
      child: Container(
        height: 110,
        decoration: BoxDecoration(
          color: AppTheme.grey100,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.grey200),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.add_photo_alternate_outlined, size: 32, color: AppTheme.grey400),
            const SizedBox(height: 6),
            Text('Добавить фото', style: TextStyle(color: AppTheme.grey600, fontSize: 13)),
          ],
        ),
      ),
    );
  }
}

class PostDetailSheet extends ConsumerStatefulWidget {
  final Post post;
  final bool isTrainer;
  final ValueChanged<Post>? onReviewed;

  const PostDetailSheet({
    super.key,
    required this.post,
    required this.isTrainer,
    this.onReviewed,
  });

  @override
  ConsumerState<PostDetailSheet> createState() => _PostDetailSheetState();
}

class _PostDetailSheetState extends ConsumerState<PostDetailSheet> {
  Uint8List? _picBytes;
  bool _loadingPic = false;
  late Post _post = widget.post;
  late final _commentCtrl = TextEditingController(text: widget.post.trainerComment ?? '');
  int? _grade;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _grade = widget.post.trainerGrade;
    _loadPic();
  }

  @override
  void dispose() {
    _commentCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadPic() async {
    setState(() => _loadingPic = true);
    try {
      final b = await ref.read(apiServiceProvider).getPostPicture(_post.id);
      if (mounted) setState(() => _picBytes = b);
    } catch (_) {}
    if (mounted) setState(() => _loadingPic = false);
  }

  Future<void> _submitReview() async {
    setState(() => _saving = true);
    try {
      final updated = await ref.read(apiServiceProvider).reviewPost(
            _post.id,
            comment: _commentCtrl.text.trim().isNotEmpty ? _commentCtrl.text.trim() : null,
            grade: _grade,
          );
      if (mounted) {
        setState(() => _post = updated);
        widget.onReviewed?.call(updated);
        showSuccess(context, 'Отзыв сохранён');
        Navigator.pop(context);
      }
    } on Exception catch (e) {
      if (mounted) showError(context, e.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, 16, 20, MediaQuery.of(context).viewInsets.bottom + 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Handle
          Center(
            child: Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 16),
              decoration:
                  BoxDecoration(color: AppTheme.grey200, borderRadius: BorderRadius.circular(4)),
            ),
          ),
          // Title row
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(_post.title, style: Theme.of(context).textTheme.headlineMedium),
              ),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          // Date
          Text(
            DateFormat('d MMMM yyyy, HH:mm', 'ru').format(_post.createdAt.toLocal()),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppTheme.grey600),
          ),
          const SizedBox(height: 14),
          // Picture
          if (_loadingPic)
            Container(
              height: 180,
              decoration:
                  BoxDecoration(color: AppTheme.grey100, borderRadius: BorderRadius.circular(12)),
              child: const Center(child: CircularProgressIndicator()),
            )
          else if (_picBytes != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.memory(_picBytes!, width: double.infinity, fit: BoxFit.cover),
            ),
          if (_picBytes != null) const SizedBox(height: 14),
          // Description
          if (_post.description != null) ...[
            Text(_post.description!, style: Theme.of(context).textTheme.bodyLarge),
            const SizedBox(height: 10),
          ],
          // Calories
          if (_post.energyValue != null)
            Row(children: [
              const Icon(Icons.local_fire_department, color: AppTheme.primary, size: 18),
              const SizedBox(width: 6),
              Text('${_post.energyValue} ккал',
                  style:
                      Theme.of(context).textTheme.titleMedium?.copyWith(color: AppTheme.primary)),
            ]),
          // Trainer can leave a review
          if (widget.isTrainer) ...[
            const SizedBox(height: 20),
            const Divider(),
            const SizedBox(height: 16),
            Text('Ваш отзыв', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration:
                  BoxDecoration(color: AppTheme.grey100, borderRadius: BorderRadius.circular(12)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Оценка', style: Theme.of(context).textTheme.labelLarge),
                  const SizedBox(height: 10),
                  GradeStars(
                    grade: _grade,
                    size: 32,
                    onChanged: (g) => setState(() => _grade = g),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _commentCtrl,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Комментарий',
                hintText: 'Что хорошо, что нужно улучшить...',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 16),
            PrimaryButton(
              label: _post.hasReview ? 'Обновить отзыв' : 'Отправить отзыв',
              isLoading: _saving,
              onPressed: _submitReview,
              icon: Icons.send_outlined,
            ),
          ]
          // Trainee sees existing review
          else if (_post.hasReview) ...[
            const SizedBox(height: 20),
            const Divider(),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFFFEDE6),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    const Icon(Icons.fitness_center, color: AppTheme.primary, size: 16),
                    const SizedBox(width: 8),
                    Text('Отзыв тренера',
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(color: AppTheme.primary)),
                  ]),
                  if (_post.trainerGrade != null) ...[
                    const SizedBox(height: 8),
                    GradeStars(grade: _post.trainerGrade, size: 20),
                  ],
                  if (_post.trainerComment != null) ...[
                    const SizedBox(height: 8),
                    Text(_post.trainerComment!, style: Theme.of(context).textTheme.bodyMedium),
                  ],
                ],
              ),
            ),
          ],
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
