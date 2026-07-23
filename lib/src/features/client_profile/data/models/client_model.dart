import 'dart:convert';
import 'package:fit_flex_club/src/features/client_profile/domain/entities/client_entity.dart';

class ClientModel extends ClientEntity {
  const ClientModel({
    super.id,
    super.age,
    super.gender,
    super.weightInKg,
    super.weightInLb,
    super.heightInCm,
    super.heightInFt,
    super.isTrainer,
    super.isUserActive,
    super.username,
    super.email,
    super.phone,
    super.fcmToken,
    super.currentWorkoutPlanName,
    super.trainerImageUrl,
    super.trainerName,
  });
  @override
  List<Object?> get props {
    return [
      id,
      age,
      gender,
      weightInKg,
      weightInLb,
      heightInCm,
      heightInFt,
      isTrainer,
      isUserActive,
      username,
      phone,
      fcmToken,
      currentWorkoutPlanName,
      trainerImageUrl,
      trainerName
    ];
  }

  ClientModel copyWith({
    String? id,
    int? age,
    String? gender,
    double? weightInKg,
    double? weightInLb,
    double? heightInCm,
    double? heightInFt,
    bool? isTrainer,
    bool? isUserActive,
    String? username,
    String? email,
    String? fcmToken,
    String? currentWorkoutPlanName,
    String? trainerImageUrl,
    String? trainerName,
    Map<String, dynamic>? phone,
  }) {
    return ClientModel(
        trainerImageUrl: trainerImageUrl ?? this.trainerImageUrl,
        trainerName: trainerName ?? this.trainerName,
        currentWorkoutPlanName:
            currentWorkoutPlanName ?? this.currentWorkoutPlanName,
        phone: phone ?? this.phone,
        email: email ?? this.email,
        id: id ?? this.id,
        age: age ?? this.age,
        gender: gender ?? this.gender,
        weightInKg: weightInKg ?? this.weightInKg,
        weightInLb: weightInLb ?? this.weightInLb,
        heightInCm: heightInCm ?? this.heightInCm,
        heightInFt: heightInFt ?? this.heightInFt,
        isTrainer: isTrainer ?? this.isTrainer,
        isUserActive: isUserActive ?? this.isUserActive,
        username: username ?? this.username,
        fcmToken: fcmToken ?? this.fcmToken);
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'age': age,
      'gender': gender,
      'weightInKg': weightInKg,
      'weightInLb': weightInLb,
      'heightInCm': heightInCm,
      'heightInFt': heightInFt,
      'isTrainer': isTrainer,
      'isUserActive': isUserActive,
      'username': username,
      'fcmToken': fcmToken,
      'trainerImageUrl': trainerImageUrl,
    };
  }

  factory ClientModel.fromMap(Map<String, dynamic> map) {
    return ClientModel(
      trainerImageUrl: map['trainerImageUrl'],
      currentWorkoutPlanName: map['currentWorkoutPlanName'],
      phone: {
        'countryCode': map['countryCode'],
        'phoneNumber': map['phoneNumber'],
      },
      email: map['email'],
      id: map['id'],
      age: map['age'],
      gender: map['gender'],
      weightInKg: map['weightInKg'],
      weightInLb: map['weightInLb'],
      heightInCm: map['heightInCm'],
      heightInFt: map['heightInFt'],
      isTrainer: map['isTrainer'],
      isUserActive: map['isUserActive'],
      username: map['username'],
      fcmToken: map['fcmToken'],
    );
  }

  factory ClientModel.fromFirestore(
    Map<String, dynamic> data,
    String id,
  ) {
    return ClientModel(
      currentWorkoutPlanName: data['currentWorkoutPlanName'],
      trainerImageUrl: data['trainerImageUrl'],
      trainerName: data['trainerName'],
      phone: data['phone'],
      email: data['email'],
      id: id,
      age: data['age'],
      gender: data['gender'],
      weightInKg: (data['weightInKg'] ?? 0).toDouble(),
      weightInLb: (data['weightInLb'] ?? 0).toDouble(),
      heightInCm: (data['heightInCm'] ?? 0).toDouble(),
      heightInFt: (data['heightInFt'] ?? 0).toDouble(),
      isTrainer: data['isTrainer'],
      isUserActive: data['isUserActive'],
      username: data['username'],
      fcmToken: data['fcmToken'],
    );
  }

  factory ClientModel.fromClientEntity(ClientEntity clientEntity) {
    return ClientModel(
      trainerImageUrl: clientEntity.trainerImageUrl,
      trainerName: clientEntity.trainerName,
      currentWorkoutPlanName: clientEntity.currentWorkoutPlanName,
      phone: clientEntity.phone,
      email: clientEntity.email,
      id: clientEntity.id,
      age: clientEntity.age,
      gender: clientEntity.gender,
      weightInKg: clientEntity.weightInKg,
      weightInLb: clientEntity.weightInLb,
      heightInCm: clientEntity.heightInCm,
      heightInFt: clientEntity.heightInFt,
      isTrainer: clientEntity.isTrainer,
      isUserActive: clientEntity.isUserActive,
      username: clientEntity.username,
      fcmToken: clientEntity.fcmToken,
    );
  }

  Map<String, dynamic> toFirestore() {
    final data = <String, dynamic>{};

    if (id != null) data['id'] = id;
    if (currentWorkoutPlanName != null) {
      data['currentWorkoutPlanName'] = currentWorkoutPlanName;
    }
    if (age != null) data['age'] = age;
    if (gender != null) data['gender'] = gender;
    if (weightInKg != null) {
      data['weightInKg'] =
          double.tryParse(weightInKg?.toStringAsFixed(2) ?? "0");
    }
    if (weightInLb != null) {
      data['weightInLb'] =
          double.tryParse(weightInLb?.toStringAsFixed(2) ?? "0");
    }

    if (heightInCm != null) {
      data['heightInCm'] =
          double.tryParse(heightInCm?.toStringAsFixed(2) ?? "0");
    }

    if (heightInFt != null) {
      data['heightInFt'] =
          double.tryParse(heightInFt?.toStringAsFixed(2) ?? "0");
    }

    data['isTrainer'] = false;
    if (isUserActive != null) data['isUserActive'] = isUserActive;
    if (username != null) data['username'] = username;
    if (email != null) data['email'] = email;
    if (phone != null) data['phone'] = phone;
    if (fcmToken != null) data['fcmToken'] = fcmToken;

    return data;
  }

  String toJson() => json.encode(toMap());

  factory ClientModel.fromJson(String source) =>
      ClientModel.fromMap(json.decode(source) as Map<String, dynamic>);
}

// Helper conversion methods
int convertKgToLb(int? kg) => kg != null ? (kg * 2.205).floor() : 0;
int convertLbToKg(int? lb) => lb != null ? (lb / 2.205).floor() : 0;
double convertLbToKgDouble(double? lb) => lb != null ? (lb / 2.205) : 0;
double convertKgToLbDouble(double? kg) => kg != null ? (kg * 2.205) : 0;
int convertFtToCm(int? ft) => ft != null ? (ft * 30.48).floor() : 0;
int convertCmToFt(int? cm) => cm != null ? (cm / 30.48).floor() : 0;
double convertFtToCmD(double? ft) => ft != null ? (ft * 30.48) : 0;
double convertCmToFtD(double? cm) => cm != null ? (cm / 30.48) : 0;
