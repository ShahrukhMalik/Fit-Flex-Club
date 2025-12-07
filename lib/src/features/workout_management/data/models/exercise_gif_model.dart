import 'dart:typed_data';

class ExerciseGifModel {
  final String? bodyPart;
  final String? equipment;
  final String? gifUrl;
  final String? id;
  final String? name;
  final String? target;
  final List<String>? secondaryMuscles;
  final List<String>? instructions;
  final Uint8List? imageBytes; // Added for storing image data

  ExerciseGifModel({
    this.bodyPart,
    this.equipment,
    this.gifUrl,
    this.id,
    this.name,
    this.target,
    this.secondaryMuscles,
    this.instructions,
    this.imageBytes,
  });

  factory ExerciseGifModel.fromJson(Map<String, dynamic> json) {
    return ExerciseGifModel(
      bodyPart: json['bodyPart'],
      equipment: json['equipment'],
      gifUrl: json['gifUrl'],
      id: json['id'],
      name: json['name'],
      target: json['target'],
      secondaryMuscles: json['secondaryMuscles'] != null 
          ? List<String>.from(json['secondaryMuscles'])
          : null,
      instructions: json['instructions'] != null
          ? List<String>.from(json['instructions'])
          : null,
    );
  }

  /// Factory constructor to create model from image bytes
  factory ExerciseGifModel.fromBytes(Uint8List imageBytes, Map<String, dynamic>? json) {
    return ExerciseGifModel(
      bodyPart: json?['bodyPart'],
      equipment: json?['equipment'],
      gifUrl: json?['gifUrl'],
      id: json?['id'],
      name: json?['name'],
      target: json?['target'],
      secondaryMuscles: json != null && json['secondaryMuscles'] != null
          ? List<String>.from(json['secondaryMuscles'])
          : null,
      instructions: json != null && json['instructions'] != null
          ? List<String>.from(json['instructions'])
          : null,
      imageBytes: imageBytes,
    );
  }

  /// Copy with method to add image bytes to existing model
  ExerciseGifModel copyWith({
    String? bodyPart,
    String? equipment,
    String? gifUrl,
    String? id,
    String? name,
    String? target,
    List<String>? secondaryMuscles,
    List<String>? instructions,
    Uint8List? imageBytes,
  }) {
    return ExerciseGifModel(
      bodyPart: bodyPart ?? this.bodyPart,
      equipment: equipment ?? this.equipment,
      gifUrl: gifUrl ?? this.gifUrl,
      id: id ?? this.id,
      name: name ?? this.name,
      target: target ?? this.target,
      secondaryMuscles: secondaryMuscles ?? this.secondaryMuscles,
      instructions: instructions ?? this.instructions,
      imageBytes: imageBytes ?? this.imageBytes,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'bodyPart': bodyPart,
      'equipment': equipment,
      'gifUrl': gifUrl,
      'id': id,
      'name': name,
      'target': target,
      'secondaryMuscles': secondaryMuscles,
      'instructions': instructions,
    };
  }
}
