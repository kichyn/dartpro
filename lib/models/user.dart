import 'package:dart_backend_framework/framework.dart';

class User extends Model {
  User({
    this.email,
  });

  String email;

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      email: json['email'],
    );
  }

  @override
  Map<String, dynamic> toJson() {
    return {
      'email': email,
    };
  }

  @override
  String get tableName => 'users';
}
