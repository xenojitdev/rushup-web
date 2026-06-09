enum UserRole { user, admin }

class UserModel {
  final String uid;
  final String name;
  final String email;
  final String profileImage;
  final String referralCode;
  final String? referredBy;
  final UserRole role;
  final int walletCoins;
  final DateTime createdAt;
  final String? teamId;
  final bool isSuspended;

  UserModel({
    required this.uid,
    required this.name,
    required this.email,
    required this.profileImage,
    required this.referralCode,
    this.referredBy,
    required this.role,
    required this.walletCoins,
    required this.createdAt,
    this.teamId,
    this.isSuspended = false,
  });

  UserModel copyWith({
    String? uid,
    String? name,
    String? email,
    String? profileImage,
    String? referralCode,
    String? referredBy,
    UserRole? role,
    int? walletCoins,
    DateTime? createdAt,
    String? teamId,
    bool clearTeamId = false,
    bool? isSuspended,
  }) {
    return UserModel(
      uid: uid ?? this.uid,
      name: name ?? this.name,
      email: email ?? this.email,
      profileImage: profileImage ?? this.profileImage,
      referralCode: referralCode ?? this.referralCode,
      referredBy: referredBy ?? this.referredBy,
      role: role ?? this.role,
      walletCoins: walletCoins ?? this.walletCoins,
      createdAt: createdAt ?? this.createdAt,
      teamId: clearTeamId ? null : (teamId ?? this.teamId),
      isSuspended: isSuspended ?? this.isSuspended,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'uid': uid,
      'name': name,
      'email': email,
      'profileImage': profileImage,
      'referralCode': referralCode,
      'referredBy': referredBy,
      'role': role.name,
      'walletCoins': walletCoins,
      'createdAt': createdAt.toIso8601String(),
      'teamId': teamId,
      'isSuspended': isSuspended,
    };
  }

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      uid: json['uid'] as String? ?? '',
      name: json['name'] as String? ?? 'Player',
      email: json['email'] as String? ?? '',
      profileImage: json['profileImage'] as String? ?? 'avatar (1)',
      referralCode: json['referralCode'] as String? ?? '',
      referredBy: json['referredBy'] as String?,
      role: json['role'] == 'admin' ? UserRole.admin : UserRole.user,
      walletCoins: json['walletCoins'] as int? ?? 0,
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'] as String)
          : DateTime.now(),
      teamId: json['teamId'] as String?,
      isSuspended: json['isSuspended'] as bool? ?? false,
    );
  }
}

enum MatchMode { clashSquad, battleRoyale, loneWolf }

extension MatchModeExt on MatchMode {
  String get displayName {
    switch (this) {
      case MatchMode.clashSquad:
        return 'Clash Squad 4v4';
      case MatchMode.battleRoyale:
        return 'Battle Royale Solo';
      case MatchMode.loneWolf:
        return 'Lone Wolf';
    }
  }
}

enum TournamentStatus { upcoming, registrationClosed, live, completed, cancelled }

class MatchModel {
  final String id;
  final String title;
  final String banner;
  final MatchMode mode;
  final String map;
  final int entryFee;
  final int prizePool;
  final int perKill;
  final int booyah;
  final Map<String, int> rankRewards; // e.g. {"1": 100, "2": 50}
  final int totalSlots;
  final int filledSlots;
  final List<String> joinedUserIds; // User UIDs registered in slots
  final List<String> registeredTeamIds; // Registered team IDs
  final String tournamentType; // 'public_slot' or 'team_vs_team'
  final String? roomId;
  final String? roomPassword;
  final DateTime matchTime;
  final DateTime registrationDeadline;
  final String rules;
  final bool isCompleted;
  final List<MatchRankModel>? rankings;
  final String? videoUrl;

  TournamentStatus get status {
    if (isCompleted) return TournamentStatus.completed;
    if (DateTime.now().isAfter(matchTime)) return TournamentStatus.live;
    return TournamentStatus.upcoming;
  }

  MatchModel({
    required this.id,
    required this.title,
    required this.banner,
    required this.mode,
    required this.map,
    required this.entryFee,
    required this.prizePool,
    required this.perKill,
    required this.booyah,
    this.rankRewards = const {},
    required this.totalSlots,
    this.filledSlots = 0,
    required this.joinedUserIds,
    this.registeredTeamIds = const [],
    required this.tournamentType,
    this.roomId,
    this.roomPassword,
    required this.matchTime,
    required this.registrationDeadline,
    required this.rules,
    this.isCompleted = false,
    this.rankings,
    this.videoUrl,
  });

  int get slotsRemaining => totalSlots - filledSlots;

  MatchModel copyWith({
    String? id,
    String? title,
    String? banner,
    MatchMode? mode,
    String? map,
    int? entryFee,
    int? prizePool,
    int? perKill,
    int? booyah,
    Map<String, int>? rankRewards,
    int? totalSlots,
    int? filledSlots,
    List<String>? joinedUserIds,
    List<String>? registeredTeamIds,
    String? tournamentType,
    String? roomId,
    String? roomPassword,
    DateTime? matchTime,
    DateTime? registrationDeadline,
    String? rules,
    bool? isCompleted,
    List<MatchRankModel>? rankings,
    String? videoUrl,
  }) {
    return MatchModel(
      id: id ?? this.id,
      title: title ?? this.title,
      banner: banner ?? this.banner,
      mode: mode ?? this.mode,
      map: map ?? this.map,
      entryFee: entryFee ?? this.entryFee,
      prizePool: prizePool ?? this.prizePool,
      perKill: perKill ?? this.perKill,
      booyah: booyah ?? this.booyah,
      rankRewards: rankRewards ?? this.rankRewards,
      totalSlots: totalSlots ?? this.totalSlots,
      filledSlots: filledSlots ?? this.filledSlots,
      joinedUserIds: joinedUserIds ?? this.joinedUserIds,
      registeredTeamIds: registeredTeamIds ?? this.registeredTeamIds,
      tournamentType: tournamentType ?? this.tournamentType,
      roomId: roomId ?? this.roomId,
      roomPassword: roomPassword ?? this.roomPassword,
      matchTime: matchTime ?? this.matchTime,
      registrationDeadline: registrationDeadline ?? this.registrationDeadline,
      rules: rules ?? this.rules,
      isCompleted: isCompleted ?? this.isCompleted,
      rankings: rankings ?? this.rankings,
      videoUrl: videoUrl ?? this.videoUrl,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'banner': banner,
      'mode': mode.name,
      'map': map,
      'entryFee': entryFee,
      'prizePool': prizePool,
      'perKill': perKill,
      'booyah': booyah,
      'rankRewards': rankRewards.map((k, v) => MapEntry(k, v)),
      'totalSlots': totalSlots,
      'filledSlots': filledSlots,
      'joinedUserIds': joinedUserIds,
      'registeredTeamIds': registeredTeamIds,
      'tournamentType': tournamentType,
      'status': status.name,
      'roomId': roomId,
      'roomPassword': roomPassword,
      'matchTime': matchTime.toIso8601String(),
      'registrationDeadline': registrationDeadline.toIso8601String(),
      'rules': rules,
      'isCompleted': isCompleted,
      'rankings': rankings?.map((r) => r.toJson()).toList(),
      'videoUrl': videoUrl,
    };
  }

  factory MatchModel.fromJson(Map<String, dynamic> json) {
    // Deserialize rank rewards
    final rewardsMap = <String, int>{};
    if (json['rankRewards'] != null) {
      (json['rankRewards'] as Map).forEach((k, v) {
        rewardsMap[k.toString()] = v as int;
      });
    }

    return MatchModel(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      banner: json['banner'] as String? ?? '',
      mode: MatchMode.values.firstWhere((e) => e.name == json['mode'], orElse: () => MatchMode.loneWolf),
      map: json['map'] as String? ?? 'Bermuda',
      entryFee: json['entryFee'] as int? ?? 0,
      prizePool: json['prizePool'] as int? ?? 0,
      perKill: json['perKill'] as int? ?? 0,
      booyah: json['booyah'] as int? ?? 0,
      rankRewards: rewardsMap,
      totalSlots: json['totalSlots'] as int? ?? 0,
      filledSlots: json['filledSlots'] as int? ?? 0,
      joinedUserIds: List<String>.from(json['joinedUserIds'] as List? ?? []),
      registeredTeamIds: List<String>.from(json['registeredTeamIds'] as List? ?? []),
      tournamentType: json['tournamentType'] as String? ?? 'public_slot',
      roomId: json['roomId'] as String?,
      roomPassword: json['roomPassword'] as String?,
      matchTime: json['matchTime'] != null ? DateTime.parse(json['matchTime'] as String) : DateTime.now(),
      registrationDeadline: json['registrationDeadline'] != null ? DateTime.parse(json['registrationDeadline'] as String) : DateTime.now(),
      rules: json['rules'] as String? ?? '',
      isCompleted: json['isCompleted'] as bool? ?? false,
      rankings: json['rankings'] != null
          ? (json['rankings'] as List).map((r) => MatchRankModel.fromJson(r as Map<String, dynamic>)).toList()
          : null,
      videoUrl: json['videoUrl'] as String?,
    );
  }
}

class MatchRankModel {
  final int rank;
  final String userName;
  final String userUid;
  final int prizeCoins;
  final int kills;
  final bool isTeam;
  final String? teamName;

  MatchRankModel({
    required this.rank,
    required this.userName,
    required this.userUid,
    required this.prizeCoins,
    required this.kills,
    this.isTeam = false,
    this.teamName,
  });

  Map<String, dynamic> toJson() {
    return {
      'rank': rank,
      'userName': userName,
      'userUid': userUid,
      'prizeCoins': prizeCoins,
      'kills': kills,
      'isTeam': isTeam,
      'teamName': teamName,
    };
  }

  factory MatchRankModel.fromJson(Map<String, dynamic> json) {
    return MatchRankModel(
      rank: json['rank'] as int? ?? 0,
      userName: json['userName'] as String? ?? '',
      userUid: json['userUid'] as String? ?? '',
      prizeCoins: json['prizeCoins'] as int? ?? 0,
      kills: json['kills'] as int? ?? 0,
      isTeam: json['isTeam'] as bool? ?? false,
      teamName: json['teamName'] as String?,
    );
  }
}

class TeamModel {
  final String id;
  final String name;
  final String shortName;
  final String logo;
  final String contactNumber;
  final String telegramUsername;
  final String password;
  final List<String> memberUids;
  final String captainUid;
  final int wins;
  final int kills;
  final int matchesPlayed;

  TeamModel({
    required this.id,
    required this.name,
    required this.shortName,
    required this.logo,
    required this.contactNumber,
    required this.telegramUsername,
    required this.password,
    required this.memberUids,
    required this.captainUid,
    this.wins = 0,
    this.kills = 0,
    this.matchesPlayed = 0,
  });

  TeamModel copyWith({
    String? id,
    String? name,
    String? shortName,
    String? logo,
    String? contactNumber,
    String? telegramUsername,
    String? password,
    List<String>? memberUids,
    String? captainUid,
    int? wins,
    int? kills,
    int? matchesPlayed,
  }) {
    return TeamModel(
      id: id ?? this.id,
      name: name ?? this.name,
      shortName: shortName ?? this.shortName,
      logo: logo ?? this.logo,
      contactNumber: contactNumber ?? this.contactNumber,
      telegramUsername: telegramUsername ?? this.telegramUsername,
      password: password ?? this.password,
      memberUids: memberUids ?? this.memberUids,
      captainUid: captainUid ?? this.captainUid,
      wins: wins ?? this.wins,
      kills: kills ?? this.kills,
      matchesPlayed: matchesPlayed ?? this.matchesPlayed,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'shortName': shortName,
      'logo': logo,
      'contactNumber': contactNumber,
      'telegramUsername': telegramUsername,
      'password': password,
      'memberUids': memberUids,
      'captainUid': captainUid,
      'wins': wins,
      'kills': kills,
      'matchesPlayed': matchesPlayed,
    };
  }

  factory TeamModel.fromJson(Map<String, dynamic> json) {
    return TeamModel(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      shortName: json['shortName'] as String? ?? '',
      logo: json['logo'] as String? ?? '',
      contactNumber: json['contactNumber'] as String? ?? '',
      telegramUsername: json['telegramUsername'] as String? ?? '',
      password: json['password'] as String? ?? '',
      memberUids: List<String>.from(json['memberUids'] as List? ?? []),
      captainUid: json['captainUid'] as String? ?? '',
      wins: json['wins'] as int? ?? 0,
      kills: json['kills'] as int? ?? 0,
      matchesPlayed: json['matchesPlayed'] as int? ?? 0,
    );
  }
}

enum WalletRequestStatus { pending, approved, rejected }

class WalletRequestModel {
  final String id;
  final String userId;
  final String userName;
  final int amount;
  final String utrId;
  final WalletRequestStatus status;
  final DateTime createdAt;
  final String? rejectionReason;

  WalletRequestModel({
    required this.id,
    required this.userId,
    required this.userName,
    required this.amount,
    required this.utrId,
    required this.status,
    required this.createdAt,
    this.rejectionReason,
  });

  WalletRequestModel copyWith({
    String? id,
    String? userId,
    String? userName,
    int? amount,
    String? utrId,
    WalletRequestStatus? status,
    DateTime? createdAt,
    String? rejectionReason,
  }) {
    return WalletRequestModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      userName: userName ?? this.userName,
      amount: amount ?? this.amount,
      utrId: utrId ?? this.utrId,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      rejectionReason: rejectionReason ?? this.rejectionReason,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'userName': userName,
      'amount': amount,
      'utrId': utrId,
      'status': status.name,
      'createdAt': createdAt.toIso8601String(),
      'rejectionReason': rejectionReason,
    };
  }

  factory WalletRequestModel.fromJson(Map<String, dynamic> json) {
    return WalletRequestModel(
      id: json['id'] as String? ?? '',
      userId: json['userId'] as String? ?? '',
      userName: json['userName'] as String? ?? '',
      amount: json['amount'] as int? ?? 0,
      utrId: json['utrId'] as String? ?? '',
      status: WalletRequestStatus.values.firstWhere((e) => e.name == json['status'], orElse: () => WalletRequestStatus.pending),
      createdAt: json['createdAt'] != null ? DateTime.parse(json['createdAt'] as String) : DateTime.now(),
      rejectionReason: json['rejectionReason'] as String?,
    );
  }
}

enum TransactionType { deposit, matchEntry, reward, referralReward, withdraw, refund }

class TransactionModel {
  final String id; // unique transactionId
  final String userId;
  final int amount;
  final TransactionType type;
  final String description;
  final DateTime createdAt;

  TransactionModel({
    required this.id,
    required this.userId,
    required this.amount,
    required this.type,
    required this.description,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'amount': amount,
      'type': type.name,
      'description': description,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory TransactionModel.fromJson(Map<String, dynamic> json) {
    return TransactionModel(
      id: json['id'] as String? ?? '',
      userId: json['userId'] as String? ?? '',
      amount: json['amount'] as int? ?? 0,
      type: TransactionType.values.firstWhere((e) => e.name == json['type'], orElse: () => TransactionType.deposit),
      description: json['description'] as String? ?? '',
      createdAt: json['createdAt'] != null ? DateTime.parse(json['createdAt'] as String) : DateTime.now(),
    );
  }
}

class NotificationModel {
  final String id;
  final String title;
  final String body;
  final DateTime createdAt;
  final String? type; // 'match', 'event', 'wallet', 'general'
  final bool read;
  final String? recipientUid;
  final bool isGlobal;

  NotificationModel({
    required this.id,
    required this.title,
    required this.body,
    required this.createdAt,
    this.type,
    this.read = false,
    this.recipientUid,
    this.isGlobal = false,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'body': body,
      'createdAt': createdAt.toIso8601String(),
      'type': type,
      'read': read,
      'recipientUid': recipientUid,
      'isGlobal': isGlobal,
    };
  }

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    return NotificationModel(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      body: json['body'] as String? ?? '',
      createdAt: json['createdAt'] != null ? DateTime.parse(json['createdAt'] as String) : DateTime.now(),
      type: json['type'] as String?,
      read: json['read'] as bool? ?? false,
      recipientUid: json['recipientUid'] as String?,
      isGlobal: json['isGlobal'] as bool? ?? false,
    );
  }
}

enum PayoutAccountType { upi, bank }

class PayoutAccountModel {
  final String id;
  final PayoutAccountType type;
  final String? upiId;
  final String? holderName;
  final String? accountNumber;
  final String? ifscCode;
  final String? bankName;

  PayoutAccountModel({
    required this.id,
    required this.type,
    this.upiId,
    this.holderName,
    this.accountNumber,
    this.ifscCode,
    this.bankName,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'type': type.name,
      'upiId': upiId,
      'holderName': holderName,
      'accountNumber': accountNumber,
      'ifscCode': ifscCode,
      'bankName': bankName,
    };
  }

  factory PayoutAccountModel.fromJson(Map<String, dynamic> json) {
    return PayoutAccountModel(
      id: json['id'] as String? ?? '',
      type: PayoutAccountType.values.firstWhere((e) => e.name == json['type'], orElse: () => PayoutAccountType.upi),
      upiId: json['upiId'] as String?,
      holderName: json['holderName'] as String?,
      accountNumber: json['accountNumber'] as String?,
      ifscCode: json['ifscCode'] as String?,
      bankName: json['bankName'] as String?,
    );
  }
}

enum WithdrawStatus { pending, success, failed }

class WithdrawRequestModel {
  final String id;
  final String userUid;
  final String userName;
  final int amount;
  final PayoutAccountModel payoutAccount;
  final String upiId; // explicit UPI ID submitted
  final WithdrawStatus status;
  final DateTime createdAt;
  final String? rejectionReason;

  WithdrawRequestModel({
    required this.id,
    required this.userUid,
    required this.userName,
    required this.amount,
    required this.payoutAccount,
    required this.upiId,
    this.status = WithdrawStatus.pending,
    required this.createdAt,
    this.rejectionReason,
  });

  WithdrawRequestModel copyWith({
    String? id,
    String? userUid,
    String? userName,
    int? amount,
    PayoutAccountModel? payoutAccount,
    String? upiId,
    WithdrawStatus? status,
    DateTime? createdAt,
    String? rejectionReason,
  }) {
    return WithdrawRequestModel(
      id: id ?? this.id,
      userUid: userUid ?? this.userUid,
      userName: userName ?? this.userName,
      amount: amount ?? this.amount,
      payoutAccount: payoutAccount ?? this.payoutAccount,
      upiId: upiId ?? this.upiId,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      rejectionReason: rejectionReason ?? this.rejectionReason,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userUid': userUid,
      'userName': userName,
      'amount': amount,
      'payoutAccount': payoutAccount.toJson(),
      'upiId': upiId,
      'status': status.name,
      'createdAt': createdAt.toIso8601String(),
      'rejectionReason': rejectionReason,
    };
  }

  factory WithdrawRequestModel.fromJson(Map<String, dynamic> json) {
    return WithdrawRequestModel(
      id: json['id'] as String? ?? '',
      userUid: json['userUid'] as String? ?? '',
      userName: json['userName'] as String? ?? 'Player',
      amount: json['amount'] as int? ?? 0,
      payoutAccount: PayoutAccountModel.fromJson(json['payoutAccount'] as Map<String, dynamic>? ?? {}),
      upiId: json['upiId'] as String? ?? '',
      status: WithdrawStatus.values.firstWhere((e) => e.name == json['status'], orElse: () => WithdrawStatus.pending),
      createdAt: json['createdAt'] != null ? DateTime.parse(json['createdAt'] as String) : DateTime.now(),
      rejectionReason: json['rejectionReason'] as String?,
    );
  }
}

class AdminAuditLogModel {
  final String id;
  final String actionType; // 'create_tournament', 'publish_results', 'approve_withdrawal', etc.
  final String description;
  final String adminUid;
  final String adminName;
  final DateTime timestamp;

  AdminAuditLogModel({
    required this.id,
    required this.actionType,
    required this.description,
    required this.adminUid,
    required this.adminName,
    required this.timestamp,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'actionType': actionType,
      'description': description,
      'adminUid': adminUid,
      'adminName': adminName,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  factory AdminAuditLogModel.fromJson(Map<String, dynamic> json) {
    return AdminAuditLogModel(
      id: json['id'] as String? ?? '',
      actionType: json['actionType'] as String? ?? '',
      description: json['description'] as String? ?? '',
      adminUid: json['adminUid'] as String? ?? '',
      adminName: json['adminName'] as String? ?? '',
      timestamp: json['timestamp'] != null ? DateTime.parse(json['timestamp'] as String) : DateTime.now(),
    );
  }
}

// Stub EventModel to ensure legacy files (like the old home/matches) can compile during refactoring
class EventModel {
  final String id;
  final String title;
  final String banner;
  final String description;
  final DateTime registrationDeadline;
  final DateTime eventDate;
  final int prizePool;
  final String status;
  final List<String> registeredTeamIds;

  EventModel({
    required this.id,
    required this.title,
    required this.banner,
    required this.description,
    required this.registrationDeadline,
    required this.eventDate,
    required this.prizePool,
    required this.status,
    required this.registeredTeamIds,
  });

  Map<String, dynamic> toJson() => {};
  factory EventModel.fromJson(Map<String, dynamic> json) {
    return EventModel(
      id: '',
      title: '',
      banner: '',
      description: '',
      registrationDeadline: DateTime.now(),
      eventDate: DateTime.now(),
      prizePool: 0,
      status: '',
      registeredTeamIds: [],
    );
  }
}
