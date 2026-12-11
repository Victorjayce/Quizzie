class UserProfileModel {
  final String id;
  final String userName;
  final String? pfpUrl;
  final String? email;
  final String? globalRole; // Tutor | Student | null

  UserProfileModel({
    required this.id,
    required this.userName,
    this.pfpUrl,
    this.email,
    this.globalRole,
  });

  factory UserProfileModel.fromJson(Map<String, dynamic> j) => UserProfileModel(
        id: j['id'] as String,
        userName: j['userName'] as String,
        pfpUrl: j['pfpUrl'] as String?,
        email: j['email'] as String?,
        globalRole: j['globalRole'] as String?,
      );

  Map<String, dynamic> toApiJson() => {
        'id': id,
        'userName': userName,
        'pfpUrl': pfpUrl,
        'email': email,
        'globalRole': globalRole,
      };
}