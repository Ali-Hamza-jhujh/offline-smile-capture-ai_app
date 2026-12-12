class CapturedPhoto {
  const CapturedPhoto({
    required this.id,
    required this.filePath,
    required this.capturedAt,
    required this.happyScore,
    required this.happyEma,
    required this.topExpression,
    required this.mouthWidthRatio,
    required this.autoCaptured,
    this.savedToSystemGallery = false,
    this.isFavorite = false,
  });

  final String id;
  final String filePath;
  final DateTime capturedAt;
  final double happyScore;
  final double happyEma;
  final String topExpression;
  final double mouthWidthRatio;
  final bool autoCaptured;
  final bool savedToSystemGallery;
  final bool isFavorite;

  bool get isSmileDetected => topExpression == 'happy' && happyScore >= 0.50;

  CapturedPhoto copyWith({
    bool? savedToSystemGallery,
    bool? isFavorite,
  }) {
    return CapturedPhoto(
      id: id,
      filePath: filePath,
      capturedAt: capturedAt,
      happyScore: happyScore,
      happyEma: happyEma,
      topExpression: topExpression,
      mouthWidthRatio: mouthWidthRatio,
      autoCaptured: autoCaptured,
      savedToSystemGallery: savedToSystemGallery ?? this.savedToSystemGallery,
      isFavorite: isFavorite ?? this.isFavorite,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'filePath': filePath,
      'capturedAt': capturedAt.toIso8601String(),
      'happyScore': happyScore,
      'happyEma': happyEma,
      'topExpression': topExpression,
      'mouthWidthRatio': mouthWidthRatio,
      'autoCaptured': autoCaptured,
      'savedToSystemGallery': savedToSystemGallery,
      'isFavorite': isFavorite,
    };
  }

  factory CapturedPhoto.fromJson(Map<String, dynamic> json) {
    return CapturedPhoto(
      id: json['id'] as String,
      filePath: json['filePath'] as String,
      capturedAt: DateTime.parse(json['capturedAt'] as String),
      happyScore: (json['happyScore'] as num?)?.toDouble() ?? 0.0,
      happyEma: (json['happyEma'] as num?)?.toDouble() ?? 0.0,
      topExpression: (json['topExpression'] as String?) ?? 'happy',
      mouthWidthRatio: (json['mouthWidthRatio'] as num?)?.toDouble() ?? 0.0,
      autoCaptured: (json['autoCaptured'] as bool?) ?? false,
      savedToSystemGallery: (json['savedToSystemGallery'] as bool?) ?? false,
      isFavorite: (json['isFavorite'] as bool?) ?? false,
    );
  }
}
