import '../core/middleware.dart';
import '../core/context.dart';
import 'authentication.dart';

class Permission {
  final String name;
  final String? resource;
  final String? action;

  Permission(this.name, {this.resource, this.action});

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Permission &&
          runtimeType == other.runtimeType &&
          name == other.name &&
          resource == other.resource &&
          action == other.action;

  @override
  int get hashCode => name.hashCode ^ resource.hashCode ^ action.hashCode;
}

class Role {
  final String name;
  final List<Permission> permissions;

  Role(this.name, this.permissions);

  bool hasPermission(Permission permission) => permissions.contains(permission);
}

class AuthorizationManager {
  final Map<String, Role> _roles = {};

  void defineRole(String name, List<Permission> permissions) {
    _roles[name] = Role(name, permissions);
  }

  bool userHasPermission(User user, Permission permission) {
    for (final roleName in user.roles) {
      final role = _roles[roleName];
      if (role != null && role.hasPermission(permission)) {
        return true;
      }
    }
    return false;
  }

  Middleware requirePermission(Permission permission) {
    return (Context context, NextFunction next) async {
      final user = context.local<User>('user');
      
      if (user == null) {
        context.unauthorized('Authentication required');
        return;
      }

      if (!userHasPermission(user, permission)) {
        context.forbidden('Insufficient permissions');
        return;
      }

      await next();
    };
  }
}