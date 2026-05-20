class TrainerShort {
  final int id;
  final String name;
  final String surname;

  const TrainerShort({required this.id, required this.name, required this.surname});

  factory TrainerShort.fromJson(Map<String, dynamic> json) => TrainerShort(
        id: json['id'] as int,
        name: json['name'] as String,
        surname: json['surname'] as String,
      );

  String get fullName => '$name $surname';
}

class User {
  final int id;
  final String role;
  final String login;
  final String name;
  final String surname;
  final int? age;
  final int? weight;
  final int? height;
  final TrainerShort? trainer;
  final DateTime createdAt;
  final DateTime lastUpdatedAt;

  const User({
    required this.id,
    required this.role,
    required this.login,
    required this.name,
    required this.surname,
    this.age,
    this.weight,
    this.height,
    this.trainer,
    required this.createdAt,
    required this.lastUpdatedAt,
  });

  factory User.fromJson(Map<String, dynamic> json) => User(
        id: json['id'] as int,
        role: json['role'] as String,
        login: json['login'] as String,
        name: json['name'] as String,
        surname: json['surname'] as String,
        age: json['age'] as int?,
        weight: json['weight'] as int?,
        height: json['height'] as int?,
        trainer: json['trainer'] != null
            ? TrainerShort.fromJson(json['trainer'] as Map<String, dynamic>)
            : null,
        createdAt: DateTime.parse(json['created_at'] as String),
        lastUpdatedAt: DateTime.parse(json['last_updated_at'] as String),
      );

  bool get isTrainer => role == 'trainer';
  bool get isTrainee => role == 'trainee';
  String get fullName => '$name $surname';
  String get initials =>
      '${name.isNotEmpty ? name[0] : ''}${surname.isNotEmpty ? surname[0] : ''}'.toUpperCase();

  User copyWith({
    String? name,
    String? surname,
    int? age,
    int? weight,
    int? height,
    TrainerShort? trainer,
  }) =>
      User(
        id: id,
        role: role,
        login: login,
        name: name ?? this.name,
        surname: surname ?? this.surname,
        age: age ?? this.age,
        weight: weight ?? this.weight,
        height: height ?? this.height,
        trainer: trainer ?? this.trainer,
        createdAt: createdAt,
        lastUpdatedAt: lastUpdatedAt,
      );
}
