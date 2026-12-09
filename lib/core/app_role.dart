enum AppRole { admin, deru, official, tanod, resident, unknown }

extension AppRoleX on AppRole {
  static AppRole fromRaw(Object? raw) {
    final value = raw?.toString().trim().toLowerCase();

    switch (value) {
      case 'admin':
        return AppRole.admin;
      case 'deru':
        return AppRole.deru;
      case 'official':
      case 'dao':
        return AppRole.official;
      case 'tanod':
        return AppRole.tanod;
      case 'resident':
        return AppRole.resident;
      default:
        return AppRole.unknown;
    }
  }

  bool get isSupported =>
      this == AppRole.admin ||
      this == AppRole.deru ||
      this == AppRole.official ||
      this == AppRole.resident;

  String get label {
    switch (this) {
      case AppRole.admin:
        return 'Admin';
      case AppRole.deru:
        return 'DERU';
      case AppRole.official:
        return 'Official';
      case AppRole.tanod:
        return 'Retired account';
      case AppRole.resident:
        return 'Resident';
      case AppRole.unknown:
        return 'Unknown';
    }
  }
}
