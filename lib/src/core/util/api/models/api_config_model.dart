class ApiConfigModel {
  final String apiKey;
  final bool invalidateKey;

  const ApiConfigModel({
    required this.apiKey,
    required this.invalidateKey,
  });

  factory ApiConfigModel.fromMap(Map<String, dynamic> map) {
    return ApiConfigModel(
      apiKey: map['apiKey'] as String? ?? '',
      invalidateKey: map['invalidateKey'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'apiKey': apiKey,
      'invalidateKey': invalidateKey,
    };
  }

  @override
  String toString() => 'ApiConfigModel(apiKey: [HIDDEN], invalidateKey: $invalidateKey)';
}