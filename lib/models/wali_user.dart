import '../core/api/api_endpoints.dart';

class ParentProfile {
  final int id;
  final int userId;
  final String? code;
  final String firstName;
  final String? lastName;
  final String? nik;
  final String? kk;
  final String? email;
  final String? phone;
  final String? address;
  final String? cardAddress;
  final String? domicileAddress;
  final String? photo;
  final String? parentAs;
  final String? gender;

  ParentProfile({
    required this.id,
    required this.userId,
    this.code,
    required this.firstName,
    this.lastName,
    this.nik,
    this.kk,
    this.email,
    this.phone,
    this.address,
    this.cardAddress,
    this.domicileAddress,
    this.photo,
    this.parentAs,
    this.gender,
  });

  String get fullName => '$firstName ${lastName ?? ''}'.trim();

  String? get photoUrl {
    final raw = photo?.trim();
    if (raw == null || raw.isEmpty) return null;
    if (raw.startsWith('http://') || raw.startsWith('https://')) return raw;
    var cleaned = raw.startsWith('/') ? raw.substring(1) : raw;
    if (cleaned.startsWith('storage/')) {
      cleaned = cleaned.substring('storage/'.length);
    }
    return '${ApiEndpoints.smpBase}/storage/$cleaned';
  }

  ParentProfile copyWith({
    String? photo,
    String? firstName,
    String? lastName,
    String? email,
    String? phone,
  }) {
    return ParentProfile(
      id: id,
      userId: userId,
      code: code,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      nik: nik,
      kk: kk,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      address: address,
      cardAddress: cardAddress,
      domicileAddress: domicileAddress,
      photo: photo ?? this.photo,
      parentAs: parentAs,
      gender: gender,
    );
  }

  factory ParentProfile.fromJson(Map<String, dynamic> json) {
    return ParentProfile(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id'].toString()) ?? 0,
      userId: json['user_id'] is int ? json['user_id'] : int.tryParse(json['user_id']?.toString() ?? '0') ?? 0,
      code: json['code']?.toString(),
      firstName: json['first_name']?.toString() ?? '',
      lastName: json['last_name']?.toString(),
      nik: json['nik']?.toString(),
      kk: json['kk']?.toString(),
      email: json['email']?.toString(),
      phone: json['phone']?.toString(),
      address: json['address']?.toString(),
      cardAddress: json['card_address']?.toString(),
      domicileAddress: json['domicile_address']?.toString(),
      photo: json['photo']?.toString(),
      parentAs: json['parent_as']?.toString(),
      gender: json['gender']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'user_id': userId,
    'code': code,
    'first_name': firstName,
    'last_name': lastName,
    'nik': nik,
    'kk': kk,
    'email': email,
    'phone': phone,
    'address': address,
    'card_address': cardAddress,
    'domicile_address': domicileAddress,
    'photo': photo,
    'parent_as': parentAs,
    'gender': gender,
  };
}

class WaliUser {
  final int id;
  final String name;
  final String email;
  final String username;
  final ParentProfile? profile;

  WaliUser({
    required this.id,
    required this.name,
    required this.email,
    required this.username,
    this.profile,
  });

  WaliUser copyWith({
    String? name,
    String? email,
    ParentProfile? profile,
  }) {
    return WaliUser(
      id: id,
      name: name ?? this.name,
      email: email ?? this.email,
      username: username,
      profile: profile ?? this.profile,
    );
  }

  factory WaliUser.fromJson(Map<String, dynamic> json) {
    return WaliUser(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id'].toString()) ?? 0,
      name: json['name']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      username: json['username']?.toString() ?? '',
      profile: json['profile'] != null && json['profile'] is Map<String, dynamic>
          ? ParentProfile.fromJson(json['profile'])
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'email': email,
    'username': username,
    'profile': profile?.toJson(),
  };
}
