class User {
  final int id;
  final String name;
  final String email;

  const User({required this.id, required this.name, required this.email});

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: int.parse(json['id'].toString()),
      name: (json['name'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toMap() => {'user_id': id, 'name': name, 'email': email};

  factory User.fromMap(Map<String, dynamic> map) {
    return User(
      id: map['user_id'] is int
          ? map['user_id'] as int
          : int.parse(map['user_id'].toString()),
      name: (map['name'] ?? '').toString(),
      email: (map['email'] ?? '').toString(),
    );
  }
}
