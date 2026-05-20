import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/post.dart';
import '../utils/theme.dart';
import 'common.dart';

class PostCard extends StatelessWidget {
  final Post post;
  final bool isTrainer;
  final bool isFavorite;
  final VoidCallback? onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final VoidCallback? onFavorite;

  const PostCard({
    super.key,
    required this.post,
    required this.isTrainer,
    this.isFavorite = false,
    this.onTap,
    this.onEdit,
    this.onDelete,
    this.onFavorite,
  });

  @override
  Widget build(BuildContext context) {
    final date = DateFormat('d MMM, HH:mm', 'ru').format(post.createdAt.toLocal());
    final isUnread = !post.isViewed && isTrainer;

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isUnread ? AppTheme.primary.withValues(alpha: 0.4) : AppTheme.grey200,
              width: isUnread ? 1.5 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (isUnread)
                    Container(
                      width: 7,
                      height: 7,
                      margin: const EdgeInsets.only(right: 8),
                      decoration: const BoxDecoration(
                        color: AppTheme.primary,
                        shape: BoxShape.circle,
                      ),
                    ),
                  Expanded(
                    child: Text(
                      post.title,
                      style: Theme.of(context).textTheme.titleMedium,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (isTrainer && post.hasReview) GradeStars(grade: post.trainerGrade, size: 14),
                  if (!isTrainer) ...[
                    IconButton(
                      icon: Icon(isFavorite ? Icons.favorite : Icons.favorite_border, size: 18),
                      color: isFavorite ? AppTheme.error : AppTheme.grey400,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                      onPressed: onFavorite,
                    ),
                    IconButton(
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      color: AppTheme.grey600,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                      onPressed: onEdit,
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline, size: 18),
                      color: AppTheme.error,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                      onPressed: onDelete,
                    ),
                  ],
                ],
              ),
              if (post.description != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4, bottom: 6),
                  child: Text(
                    post.description!,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppTheme.grey600),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              Row(
                children: [
                  if (post.energyValue != null) ...[
                    const Icon(Icons.local_fire_department, size: 13, color: AppTheme.primary),
                    const SizedBox(width: 3),
                    Text(
                      '${post.energyValue} ккал',
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(color: AppTheme.primary, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(width: 10),
                  ],
                  Icon(Icons.access_time_outlined, size: 12, color: AppTheme.grey400),
                  const SizedBox(width: 3),
                  Text(date, style: Theme.of(context).textTheme.bodySmall),
                  const Spacer(),
                  if (isTrainer && !post.hasReview)
                    Text(
                      'Нет отзыва',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppTheme.grey400),
                    ),
                  if (!isTrainer && post.hasReview) GradeStars(grade: post.trainerGrade, size: 14),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
