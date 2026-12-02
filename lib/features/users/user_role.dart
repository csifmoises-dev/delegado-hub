enum UserRole { master, delegado }

UserRole? parseRole(String? value) {
  switch (value) {
    case 'master':
      return UserRole.master;
    case 'delegado':
      return UserRole.delegado;
    default:
      return null;
  }
}
