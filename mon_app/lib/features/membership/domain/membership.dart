class Membership {
  const Membership({
    required this.isConfigured,
    this.districtId,
    this.districtName,
    this.churchId,
    this.churchName,
  });

  const Membership.initial()
    : isConfigured = false,
      districtId = null,
      districtName = null,
      churchId = null,
      churchName = null;

  final bool isConfigured;
  final String? districtId;
  final String? districtName;
  final String? churchId;
  final String? churchName;

  bool get isVisitor => isConfigured && churchId == null;
}
