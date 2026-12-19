class UserProfile {
  String name;
  String gender; // 'Male' or 'Female'
  String dob;
  String headline;
  String shortBio;
  String fullBio;
  List<String> skills;
  String? portfolioUrl;
  String? contactEmail;
  String recoveryPin;

  // Body Tracking Opt-In Flags (set during onboarding)
  bool trackPushups;
  bool trackHandGrips;
  bool trackDailyReps;
  bool isBiometricLockEnabled;

  UserProfile({
    required this.name,
    this.gender = 'Male',
    required this.dob,
    required this.headline,
    required this.shortBio,
    required this.fullBio,
    required this.skills,
    this.portfolioUrl,
    this.contactEmail,
    this.recoveryPin = '0000',
    this.trackPushups = true,
    this.trackHandGrips = true,
    this.trackDailyReps = true,
    this.isBiometricLockEnabled = false,
  });

  String get firstName {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return 'Champion';
    final parts = trimmed.split(' ');
    return parts.first;
  }

  factory UserProfile.defaultUser() {
    return UserProfile(
      name: '',
      gender: 'Male',
      dob: '',
      headline: '',
      shortBio: '',
      fullBio: '',
      skills: [],
      trackPushups: true,
      trackHandGrips: true,
      trackDailyReps: true,
      isBiometricLockEnabled: false,
    );
  }

  Map<String, dynamic> toJson() => {
    'name': name,
    'gender': gender,
    'dob': dob,
    'headline': headline,
    'shortBio': shortBio,
    'fullBio': fullBio,
    'skills': skills,
    'portfolioUrl': portfolioUrl,
    'contactEmail': contactEmail,
    'recoveryPin': recoveryPin,
    'trackPushups': trackPushups,
    'trackHandGrips': trackHandGrips,
    'trackDailyReps': trackDailyReps,
    'isBiometricLockEnabled': isBiometricLockEnabled,
  };

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      name: json['name'] ?? '',
      gender: json['gender'] ?? 'Male',
      dob: json['dob'] ?? '',
      headline: json['headline'] ?? '',
      shortBio: json['shortBio'] ?? '',
      fullBio: json['fullBio'] ?? '',
      skills: List<String>.from(json['skills'] ?? []),
      portfolioUrl: json['portfolioUrl'],
      contactEmail: json['contactEmail'],
      recoveryPin: json['recoveryPin'] ?? '0000',
      trackPushups: json['trackPushups'] ?? true,
      trackHandGrips: json['trackHandGrips'] ?? true,
      trackDailyReps: json['trackDailyReps'] ?? true,
      isBiometricLockEnabled: json['isBiometricLockEnabled'] ?? false,
    );
  }
}
