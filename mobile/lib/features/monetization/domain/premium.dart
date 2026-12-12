class PremiumStatus {
  const PremiumStatus({this.premium = false, this.productId, this.verifiedAt});

  factory PremiumStatus.fromJson(Map<String, dynamic> json) => PremiumStatus(
    premium: json['premium'] == true,
    productId: json['productId'] as String?,
    verifiedAt: DateTime.tryParse(json['verifiedAt'] as String? ?? ''),
  );

  final bool premium;
  final String? productId;
  final DateTime? verifiedAt;

  Map<String, dynamic> toJson() => {
    'premium': premium,
    'productId': ?productId,
    'verifiedAt': ?verifiedAt?.toUtc().toIso8601String(),
  };
}
