import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants/app_constants.dart';
import '../core/utils/fcm_token_utils.dart';

class UserModel {
  const UserModel({
    required this.uid,
    required this.name,
    required this.email,
    required this.mobileNumber,
    required this.role,
    required this.status,
    this.createdAt,
    this.updatedAt,
    this.createdBy,
    this.photoUrl,
    this.fcmTokens = const <String>[],
  });

  final String uid;
  final String name;
  final String email;
  final String mobileNumber;
  final String role;
  final String status;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final String? createdBy;
  final String? photoUrl;
  final List<String> fcmTokens;

  bool get hasPhoto => photoUrl != null && photoUrl!.trim().isNotEmpty;

  bool get isActive => status == AccountStatus.active;
  bool get isMusician => role == UserRoles.musician;
  bool get isAdmin => role == UserRoles.admin;
  bool get isSuperAdmin => role == UserRoles.superAdmin;

  UserModel copyWith({
    String? name,
    String? email,
    String? mobileNumber,
    String? role,
    String? status,
    DateTime? updatedAt,
    String? photoUrl,
  }) {
    return UserModel(
      uid: uid,
      name: name ?? this.name,
      email: email ?? this.email,
      mobileNumber: mobileNumber ?? this.mobileNumber,
      role: role ?? this.role,
      status: status ?? this.status,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      createdBy: createdBy,
      photoUrl: photoUrl ?? this.photoUrl,
      fcmTokens: fcmTokens,
    );
  }

  Map<String, dynamic> toMap({bool forCreate = false}) {
    final Map<String, dynamic> data = <String, dynamic>{
      'uid': uid,
      'name': name,
      'email': email,
      'mobileNumber': mobileNumber,
      'role': role,
      'status': status,
      'updatedAt': FieldValue.serverTimestamp(),
    };

    if (photoUrl != null && photoUrl!.trim().isNotEmpty) {
      data['photoUrl'] = photoUrl;
    }

    if (forCreate) {
      data['createdAt'] = FieldValue.serverTimestamp();
      if (createdBy != null) {
        data['createdBy'] = createdBy;
      }
    }

    return data;
  }

  /// Safe self-service profile patch.
  /// Includes existing role/status so rules can verify they are unchanged.
  Map<String, dynamic> toProfileUpdateMap() {
    return <String, dynamic>{
      'name': name,
      'mobileNumber': mobileNumber,
      'email': email,
      'uid': uid,
      'role': role,
      'status': status,
      'photoUrl': photoUrl ?? '',
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      uid: map['uid'] as String? ?? '',
      name: map['name'] as String? ?? '',
      email: map['email'] as String? ?? '',
      mobileNumber: map['mobileNumber'] as String? ?? '',
      role: map['role'] as String? ?? UserRoles.musician,
      status: map['status'] as String? ?? AccountStatus.active,
      createdAt: _readTimestamp(map['createdAt']),
      updatedAt: _readTimestamp(map['updatedAt']),
      createdBy: map['createdBy'] as String?,
      photoUrl: map['photoUrl'] as String?,
      fcmTokens: FcmTokenUtils.parse(map['fcmTokens']),
    );
  }

  factory UserModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final Map<String, dynamic> data = doc.data() ?? <String, dynamic>{};
    if (!data.containsKey('uid')) {
      data['uid'] = doc.id;
    }
    return UserModel.fromMap(data);
  }

  static DateTime? _readTimestamp(Object? value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }
}
