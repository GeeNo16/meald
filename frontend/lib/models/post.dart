class PostAuthor {
  final int id;
  final String name;
  final String surname;

  const PostAuthor({required this.id, required this.name, required this.surname});

  factory PostAuthor.fromJson(Map<String, dynamic> json) => PostAuthor(
        id: json['id'] as int,
        name: json['name'] as String,
        surname: json['surname'] as String,
      );

  String get fullName => '$name $surname';
  String get initials =>
      '${name.isNotEmpty ? name[0] : ''}${surname.isNotEmpty ? surname[0] : ''}'.toUpperCase();
}

class Post {
  final int id;
  final String title;
  final String? description;
  final int? energyValue;
  final String? trainerComment;
  final int? trainerGrade;
  final bool isViewed;
  final int userId;
  final PostAuthor user;
  final DateTime createdAt;
  final DateTime lastUpdatedAt;

  const Post({
    required this.id,
    required this.title,
    this.description,
    this.energyValue,
    this.trainerComment,
    this.trainerGrade,
    required this.isViewed,
    required this.userId,
    required this.user,
    required this.createdAt,
    required this.lastUpdatedAt,
  });

  factory Post.fromJson(Map<String, dynamic> json) => Post(
        id: json['id'] as int,
        title: json['title'] as String,
        description: json['description'] as String?,
        energyValue: json['energy_value'] as int?,
        trainerComment: json['trainer_comment'] as String?,
        trainerGrade: json['trainer_grade'] as int?,
        isViewed: json['is_viewed'] as bool? ?? false,
        userId: json['user_id'] as int,
        user: PostAuthor.fromJson(json['user'] as Map<String, dynamic>),
        createdAt: DateTime.parse(json['created_at'] as String),
        lastUpdatedAt: DateTime.parse(json['last_updated_at'] as String),
      );

  bool get hasReview => trainerGrade != null || trainerComment != null;

  Post copyWith({
    int? id,
    String? title,
    String? description,
    int? energyValue,
    String? trainerComment,
    int? trainerGrade,
    bool? isViewed,
    int? userId,
    PostAuthor? user,
    DateTime? createdAt,
    DateTime? lastUpdatedAt,
  }) =>
      Post(
        id: id ?? this.id,
        title: title ?? this.title,
        description: description ?? this.description,
        energyValue: energyValue ?? this.energyValue,
        trainerComment: trainerComment ?? this.trainerComment,
        trainerGrade: trainerGrade ?? this.trainerGrade,
        isViewed: isViewed ?? this.isViewed,
        userId: userId ?? this.userId,
        user: user ?? this.user,
        createdAt: createdAt ?? this.createdAt,
        lastUpdatedAt: lastUpdatedAt ?? this.lastUpdatedAt,
      );
}
