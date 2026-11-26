/// Le niveau de l'Eglise d'ou vient une actualite ou un evenement.
enum Scope {
  national('National'),
  district('District'),
  church('Mon église');

  const Scope(this.label);

  final String label;

  /// La valeur employee par l'API (`scope_type`).
  String get apiValue => name.toUpperCase();

  static Scope? fromApi(Object? raw) {
    final value = raw?.toString().trim().toUpperCase();
    for (final scope in Scope.values) {
      if (scope.apiValue == value) return scope;
    }
    return null;
  }
}
