bool isAdminRole(String? roleName) {
  final normalized = (roleName ?? '').trim().toUpperCase();
  return normalized == 'ADMINISTRADOR' || normalized == 'ADMIN';
}

bool isCoachRole(String? roleName) {
  final normalized = (roleName ?? '').trim().toUpperCase();
  return normalized == 'ENTRENADOR' || normalized == 'TRAINER';
}

bool canAccessCoachPortal(String? roleName) {
  return isCoachRole(roleName) || isAdminRole(roleName);
}

bool canAccessAdminPanel(String? roleName) {
  return isAdminRole(roleName);
}

