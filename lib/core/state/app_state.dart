import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:uuid/uuid.dart';
import '../models/models.dart';
import '../config/config.dart';

// --- FIREBASE FIRESTORE REFERENCES ---
final _db = FirebaseFirestore.instance;
final _auth = FirebaseAuth.instance;
final _storage = FirebaseStorage.instance;

// --- APP CONFIGURATION SETTINGS PROVIDER ---
class AppSettings {
  final int referralRewardCoins;
  final int newJoinerRewardCoins;
  final int minWithdrawAmount;
  final bool maintenanceMode;
  final int roomRevealMinutes;
  final int maxWalletLimit;
  final String telegramLink;

  AppSettings({
    this.referralRewardCoins = 10,
    this.newJoinerRewardCoins = 5,
    this.minWithdrawAmount = 50,
    this.maintenanceMode = false,
    this.roomRevealMinutes = 10,
    this.maxWalletLimit = 10000,
    this.telegramLink = 'https://t.me/Teamxenojit',
  });

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    return AppSettings(
      referralRewardCoins: json['referralRewardCoins'] as int? ?? 10,
      newJoinerRewardCoins: json['newJoinerRewardCoins'] as int? ?? 5,
      minWithdrawAmount: json['minWithdrawAmount'] as int? ?? 50,
      maintenanceMode: json['maintenanceMode'] as bool? ?? false,
      roomRevealMinutes: json['roomRevealMinutes'] as int? ?? 10,
      maxWalletLimit: json['maxWalletLimit'] as int? ?? 10000,
      telegramLink: json['telegramLink'] as String? ?? 'https://t.me/Teamxenojit',
    );
  }
}

// Global stream provider for settings document settings/app_config
final settingsProvider = StreamProvider<AppSettings>((ref) {
  return _db.collection('settings').doc('app_config').snapshots().map((doc) {
    if (!doc.exists) {
      // Create default configs if setting doc is missing
      _db.collection('settings').doc('app_config').set({
        'referralRewardCoins': 10,
        'newJoinerRewardCoins': 5,
        'minWithdrawAmount': 50,
        'maintenanceMode': false,
        'roomRevealMinutes': 10,
        'maxWalletLimit': 10000,
        'telegramLink': 'https://t.me/Teamxenojit',
      });
      return AppSettings();
    }
    return AppSettings.fromJson(doc.data()!);
  });
});

// Stream provider for aggregated stats document settings/stats
class AggregateStats {
  final int liveTournamentsCount;
  final int totalTeamsCount;
  final int totalPrizePool;

  AggregateStats({
    this.liveTournamentsCount = 0,
    this.totalTeamsCount = 0,
    this.totalPrizePool = 0,
  });

  factory AggregateStats.fromJson(Map<String, dynamic> json) {
    return AggregateStats(
      liveTournamentsCount: json['liveTournamentsCount'] as int? ?? 0,
      totalTeamsCount: json['totalTeamsCount'] as int? ?? 0,
      totalPrizePool: json['totalPrizePool'] as int? ?? 0,
    );
  }
}

final statsProvider = StreamProvider<AggregateStats>((ref) {
  return _db.collection('settings').doc('stats').snapshots().map((doc) {
    if (!doc.exists) {
      _db.collection('settings').doc('stats').set({
        'liveTournamentsCount': 0,
        'totalTeamsCount': 0,
        'totalPrizePool': 0,
      });
      return AggregateStats();
    }
    return AggregateStats.fromJson(doc.data()!);
  });
});

// --- AUTHENTICATION STATE NOTIFIER ---
class AuthNotifier extends StateNotifier<UserModel?> {
  StreamSubscription<User?>? _sub;

  AuthNotifier() : super(null) {
    _listenAuth();
  }

  void _listenAuth() {
    _sub = _auth.authStateChanges().listen((User? firebaseUser) async {
      if (firebaseUser == null) {
        state = null;
      } else {
        await _fetchUserProfile(firebaseUser.uid);
      }
    });
  }

  Future<void> _fetchUserProfile(String uid) async {
    try {
      final doc = await _db.collection('users').doc(uid).get();
      if (doc.exists) {
        final user = UserModel.fromJson(doc.data()!);
        if (user.isSuspended) {
          await logout();
          return;
        }
        state = user;
      } else {
        state = null;
      }
    } catch (e) {
      debugPrint("Error fetching user profile: $e");
      state = null;
    }
  }

  Future<String?> register(String name, String email, String password, String? referralCode) async {
    try {
      print('[DEBUG] [Signup] Starting registration for name: $name, email: $email');
      
      // 1. Check if email/username already taken
      print('[DEBUG] [Signup] 1. Checking if username already taken...');
      final usernameCheck = await _db.collection('users').where('name', isEqualTo: name).get();
      print('[DEBUG] [Signup] 1. Username check complete. Docs found: ${usernameCheck.docs.length}');
      if (usernameCheck.docs.isNotEmpty) {
        print('[DEBUG] [Signup] Username already taken.');
        return 'Username already taken.';
      }

      // 2. Validate referral code if provided
      String? validReferredByCode;
      if (referralCode != null && referralCode.trim().isNotEmpty) {
        print('[DEBUG] [Signup] 2. Checking referral code: $referralCode...');
        final refQuery = await _db.collection('users').where('referralCode', isEqualTo: referralCode.trim().toUpperCase()).get();
        print('[DEBUG] [Signup] 2. Referral code check complete. Docs found: ${refQuery.docs.length}');
        if (refQuery.docs.isEmpty) {
          print('[DEBUG] [Signup] Invalid referral code.');
          return 'Invalid referral code.';
        }
        validReferredByCode = referralCode.trim().toUpperCase();
      } else {
        print('[DEBUG] [Signup] 2. No referral code provided.');
      }

      // 3. Create Auth Credential
      print('[DEBUG] [Signup] 3. Calling createUserWithEmailAndPassword...');
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final uid = cred.user!.uid;
      print('[DEBUG] [Signup] 3. Auth user created successfully. UID: $uid');

      // 4. Generate unique referral code
      final uniqueSuffix = DateTime.now().millisecondsSinceEpoch % 100000;
      final cleanedName = name.replaceAll(RegExp(r'\s+'), '').toUpperCase();
      final myRefCode = "${cleanedName.substring(0, cleanedName.length > 5 ? 5 : cleanedName.length)}$uniqueSuffix";

      final newUser = UserModel(
        uid: uid,
        name: name,
        email: email.trim(),
        profileImage: 'avatar (1)',
        referralCode: myRefCode,
        referredBy: validReferredByCode,
        role: UserRole.user,
        walletCoins: 0,
        createdAt: DateTime.now(),
      );

      // 5. Write to Firestore
      print('[DEBUG] [Signup] 4. Writing user document to path: users/$uid');
      await _db.collection('users').doc(uid).set(newUser.toJson());
      print('[DEBUG] [Signup] 4. User document written successfully.');

      state = newUser;
      return null;
    } on FirebaseAuthException catch (e, stackTrace) {
      print('[DEBUG] [Signup] FirebaseAuthException caught: $e');
      print('[DEBUG] [Signup] Stack trace: $stackTrace');
      return e.message ?? 'Registration failed.';
    } catch (e, stackTrace) {
      print('[DEBUG] [Signup] Unexpected exception caught: $e');
      print('[DEBUG] [Signup] Stack trace: $stackTrace');
      return 'An unexpected error occurred: $e';
    }
  }

  Future<String?> login(String email, String password) async {
    try {
      final cred = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      // Verify suspension status
      final doc = await _db.collection('users').doc(cred.user!.uid).get();
      if (doc.exists) {
        final user = UserModel.fromJson(doc.data()!);
        if (user.isSuspended) {
          await logout();
          return 'This account is suspended by the administrator.';
        }
        state = user;
        return null;
      }
      return 'User document not found.';
    } on FirebaseAuthException catch (e) {
      return e.message ?? 'Login failed.';
    } catch (e) {
      return 'An unexpected error occurred: $e';
    }
  }

  Future<void> logout() async {
    await _auth.signOut();
    state = null;
  }

  Future<void> updateProfile(String name, String profileImg) async {
    if (state == null) return;
    final updated = state!.copyWith(name: name, profileImage: profileImg);
    await _db.collection('users').doc(state!.uid).update({
      'name': name,
      'profileImage': profileImg,
    });
    state = updated;
  }

  Future<void> refreshProfile() async {
    if (_auth.currentUser != null) {
      await _fetchUserProfile(_auth.currentUser!.uid);
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}

final authStateProvider = StateNotifierProvider<AuthNotifier, UserModel?>((ref) => AuthNotifier());

// --- TOURNAMENTS LIST PROVIDER (GET QUERY ONLY - BILLING FRIENDLY) ---
final tournamentsListProvider = FutureProvider.autoDispose<List<MatchModel>>((ref) async {
  final snap = await _db.collection('tournaments').orderBy('matchTime').get();
  return snap.docs.map((doc) => MatchModel.fromJson(doc.data())).toList();
});

// Single tournament fetch
final tournamentDetailsProvider = FutureProvider.family.autoDispose<MatchModel?, String>((ref, id) async {
  final doc = await _db.collection('tournaments').doc(id).get();
  if (!doc.exists) return null;
  return MatchModel.fromJson(doc.data()!);
});

// Live Room Details snapshot stream (allowed for countdown unblur reveal)
final liveRoomCredentialsProvider = StreamProvider.family.autoDispose<DocumentSnapshot, String>((ref, id) {
  return _db.collection('tournaments').doc(id).snapshots();
});

// User's joined matches
final myJoinedMatchesProvider = FutureProvider.autoDispose<List<MatchModel>>((ref) async {
  final user = ref.watch(authStateProvider);
  if (user == null) return [];
  final snap = await _db.collection('tournaments')
      .where('joinedUserIds', arrayContains: user.uid)
      .get();
  return snap.docs.map((doc) => MatchModel.fromJson(doc.data())).toList();
});

// --- TEAMS PROVIDER ---
class TeamNotifier extends StateNotifier<TeamModel?> {
  final Ref ref;

  TeamNotifier(this.ref) : super(null) {
    _loadUserTeam();
  }

  void _loadUserTeam() {
    ref.listen<UserModel?>(authStateProvider, (prev, current) async {
      if (current?.teamId == null) {
        state = null;
      } else {
        final doc = await _db.collection('teams').doc(current!.teamId).get();
        if (doc.exists) {
          state = TeamModel.fromJson(doc.data()!);
        } else {
          state = null;
        }
      }
    });
  }

  Future<void> fetchCurrentTeam() async {
    final user = ref.read(authStateProvider);
    if (user?.teamId != null) {
      final doc = await _db.collection('teams').doc(user!.teamId).get();
      if (doc.exists) {
        state = TeamModel.fromJson(doc.data()!);
      }
    }
  }

  Future<String?> createTeam(String name, String shortName, String contact, String telegram, String password) async {
    final user = ref.read(authStateProvider);
    if (user == null) return 'Not authenticated';
    if (user.teamId != null) return 'You are already a member of a team.';

    try {
      final rnd = const Uuid().v4().hashCode % 90000 + 10000;
      final teamId = 'RU-$rnd';

      final newTeam = TeamModel(
        id: teamId,
        name: name.trim(),
        shortName: shortName.trim().toUpperCase(),
        logo: 'https://api.dicebear.com/7.x/identicon/svg?seed=$name',
        contactNumber: contact.trim(),
        telegramUsername: telegram.trim(),
        password: password,
        memberUids: [user.uid],
        captainUid: user.uid,
      );

      // Save team and update user atomic
      final batch = _db.batch();
      batch.set(_db.collection('teams').doc(teamId), newTeam.toJson());
      batch.update(_db.collection('users').doc(user.uid), {'teamId': teamId});
      
      // Update stats aggregates
      batch.update(_db.collection('settings').doc('stats'), {
        'totalTeamsCount': FieldValue.increment(1)
      });

      await batch.commit();
      state = newTeam;
      await ref.read(authStateProvider.notifier).refreshProfile();
      return null;
    } catch (e) {
      return 'Failed to create team: $e';
    }
  }

  Future<String?> joinTeam(String teamId, String password) async {
    final user = ref.read(authStateProvider);
    if (user == null) return 'Not authenticated';
    if (user.teamId != null) return 'You must leave your current team first.';

    try {
      final doc = await _db.collection('teams').doc(teamId).get();
      if (!doc.exists) return 'Team not found.';

      final team = TeamModel.fromJson(doc.data()!);
      if (team.password != password) return 'Incorrect team password.';
      if (team.memberUids.length >= 4) return 'The squad is already full (Max 4 members).';
      if (team.memberUids.contains(user.uid)) return 'You are already in this team.';

      final updatedMembers = List<String>.from(team.memberUids)..add(user.uid);

      final batch = _db.batch();
      batch.update(_db.collection('teams').doc(teamId), {'memberUids': updatedMembers});
      batch.update(_db.collection('users').doc(user.uid), {'teamId': teamId});

      await batch.commit();
      state = team.copyWith(memberUids: updatedMembers);
      await ref.read(authStateProvider.notifier).refreshProfile();
      return null;
    } catch (e) {
      return 'Failed to join: $e';
    }
  }

  Future<void> leaveTeam() async {
    final user = ref.read(authStateProvider);
    if (user == null || user.teamId == null) return;

    try {
      final doc = await _db.collection('teams').doc(user.teamId!).get();
      if (!doc.exists) return;

      final team = TeamModel.fromJson(doc.data()!);
      final updatedMembers = List<String>.from(team.memberUids)..remove(user.uid);

      final batch = _db.batch();
      batch.update(_db.collection('users').doc(user.uid), {'teamId': null});

      if (updatedMembers.isEmpty) {
        batch.delete(_db.collection('teams').doc(team.id));
        batch.update(_db.collection('settings').doc('stats'), {
          'totalTeamsCount': FieldValue.increment(-1)
        });
      } else {
        String newCaptain = team.captainUid;
        if (team.captainUid == user.uid) {
          newCaptain = updatedMembers.first;
        }
        batch.update(_db.collection('teams').doc(team.id), {
          'memberUids': updatedMembers,
          'captainUid': newCaptain,
        });
      }

      await batch.commit();
      state = null;
      await ref.read(authStateProvider.notifier).refreshProfile();
    } catch (e) {
      debugPrint("Error leaving team: $e");
    }
  }

  Future<void> transferCaptaincy(String newCaptainUid) async {
    if (state == null) return;
    await _db.collection('teams').doc(state!.id).update({'captainUid': newCaptainUid});
    state = state!.copyWith(captainUid: newCaptainUid);
  }

  Future<void> removeMember(String memberUid) async {
    if (state == null) return;
    final updatedMembers = List<String>.from(state!.memberUids)..remove(memberUid);
    
    final batch = _db.batch();
    batch.update(_db.collection('teams').doc(state!.id), {'memberUids': updatedMembers});
    batch.update(_db.collection('users').doc(memberUid), {'teamId': null});
    
    await batch.commit();
    state = state!.copyWith(memberUids: updatedMembers);
  }

  Future<void> updateLogo(String url) async {
    if (state == null) return;
    await _db.collection('teams').doc(state!.id).update({'logo': url});
    state = state!.copyWith(logo: url);
  }
}

final activeTeamProvider = StateNotifierProvider<TeamNotifier, TeamModel?>((ref) => TeamNotifier(ref));

// --- WALLET COIN TRANSACTION & ATOMIC JOIN SYSTEM ---
class WalletController {
  /// Join match with zero client-side trust via atomic transactions.
  /// Prevents double registers and checks balance limits securely on Firestore.
  static Future<String?> joinTournament({
    required String tournamentId,
    required UserModel user,
    required WidgetRef ref,
    String? selectedTeamId,
  }) async {
    try {
      final userDocRef = _db.collection('users').doc(user.uid);
      final matchDocRef = _db.collection('tournaments').doc(tournamentId);

      // Run Transaction for atomic update
      final result = await _db.runTransaction<String?>((transaction) async {
        final userSnapshot = await transaction.get(userDocRef);
        final matchSnapshot = await transaction.get(matchDocRef);

        if (!userSnapshot.exists) return 'User account details not found.';
        if (!matchSnapshot.exists) return 'Tournament details not found.';

        final currentUser = UserModel.fromJson(userSnapshot.data()!);
        final match = MatchModel.fromJson(matchSnapshot.data()!);

        // 1. Basic Balance Check
        if (currentUser.walletCoins < match.entryFee) {
          return 'Insufficient coins. Please deposit coins first.';
        }

        // 2. Deadline check — registration is open from creation until registrationDeadline
        if (DateTime.now().isAfter(match.registrationDeadline)) {
          return 'Registration has closed for this tournament.';
        }

        // 4. Slots Check
        if (match.slotsRemaining <= 0) {
          return 'Tournament lobby is full.';
        }

        // 5. Duplicate Join Checks
        if (match.tournamentType == 'public_slot') {
          if (match.joinedUserIds.contains(currentUser.uid)) {
            return 'You have already registered for this tournament.';
          }

          final updatedJoined = List<String>.from(match.joinedUserIds)..add(currentUser.uid);
          final newBalance = currentUser.walletCoins - match.entryFee;
          final txId = "tx_${const Uuid().v4()}";

          transaction.update(matchDocRef, {
            'joinedUserIds': updatedJoined,
            'filledSlots': FieldValue.increment(1)
          });
          transaction.update(userDocRef, {'walletCoins': newBalance});

          // Log transaction
          transaction.set(_db.collection('transactions').doc(txId), TransactionModel(
            id: txId,
            userId: currentUser.uid,
            amount: -match.entryFee,
            type: TransactionType.matchEntry,
            description: 'Registered for Solo Match: ${match.title}',
            createdAt: DateTime.now(),
          ).toJson());

        } else {
          // Team vs Team Join validation
          if (selectedTeamId == null) {
            return 'Please choose a team to register.';
          }

          final teamDocRef = _db.collection('teams').doc(selectedTeamId);
          final teamSnapshot = await transaction.get(teamDocRef);
          if (!teamSnapshot.exists) return 'Selected team details not found.';

          final team = TeamModel.fromJson(teamSnapshot.data()!);
          if (team.captainUid != currentUser.uid) {
            return 'Only the Team Captain can register the squad.';
          }

          if (match.registeredTeamIds.contains(selectedTeamId)) {
            return 'Your team is already registered for this tournament.';
          }

          // Check if any squad member already in the match
          for (final memberUid in team.memberUids) {
            if (match.joinedUserIds.contains(memberUid)) {
              return 'Squad member $memberUid is already registered in this tournament.';
            }
          }

          final updatedTeams = List<String>.from(match.registeredTeamIds)..add(selectedTeamId);
          final updatedJoinedUsers = List<String>.from(match.joinedUserIds)..addAll(team.memberUids);
          final newBalance = currentUser.walletCoins - match.entryFee;
          final txId = "tx_${const Uuid().v4()}";

          transaction.update(matchDocRef, {
            'registeredTeamIds': updatedTeams,
            'joinedUserIds': updatedJoinedUsers,
            'filledSlots': FieldValue.increment(1) // Atomic slot counts increment
          });
          transaction.update(userDocRef, {'walletCoins': newBalance});

          transaction.set(_db.collection('transactions').doc(txId), TransactionModel(
            id: txId,
            userId: currentUser.uid,
            amount: -match.entryFee,
            type: TransactionType.matchEntry,
            description: 'Registered Team [${team.name}] for: ${match.title}',
            createdAt: DateTime.now(),
          ).toJson());
        }

        // Add Notification
        final notifId = const Uuid().v4();
        transaction.set(_db.collection('notifications').doc(notifId), NotificationModel(
          id: notifId,
          title: 'Registered Successfully',
          body: 'Registration validated for "${match.title}". Room ID/Pass releases 10 mins before match start!',
          createdAt: DateTime.now(),
          type: 'match',
          recipientUid: currentUser.uid,
          isGlobal: false,
        ).toJson());

        return null;
      });

      if (result == null) {
        await ref.read(authStateProvider.notifier).refreshProfile();
        ref.invalidate(tournamentsListProvider);
        ref.invalidate(myJoinedMatchesProvider);
      }
      return result;
    } catch (e) {
      return 'Registration Transaction failed: $e';
    }
  }

  /// Submit deposit request with UTR check
  static Future<String?> submitDepositRequest(int amount, String utrId, UserModel user) async {
    final cleanUtr = utrId.trim();
    if (cleanUtr.isEmpty) {
      return 'UTR ID cannot be empty.';
    }
    
    // Check uniqueness across all wallet requests
    final checkQuery = await _db
        .collection('wallet_requests')
        .where('utrId', isEqualTo: cleanUtr)
        .limit(1)
        .get();

    if (checkQuery.docs.isNotEmpty) {
      return 'This UTR ID has already been submitted.';
    }

    final reqId = const Uuid().v4();
    final newReq = WalletRequestModel(
      id: reqId,
      userId: user.uid,
      userName: user.name,
      amount: amount,
      utrId: cleanUtr,
      status: WalletRequestStatus.pending,
      createdAt: DateTime.now(),
    );
    await _db.collection('wallet_requests').doc(reqId).set(newReq.toJson());
    return null;
  }

  /// Submit withdrawal request securely via Transactions
  static Future<String?> submitWithdrawal({
    required int amount,
    required String upiId,
    required UserModel user,
    required WidgetRef ref,
  }) async {
    try {
      final userDocRef = _db.collection('users').doc(user.uid);
      final withdrawDocRef = _db.collection('withdraw_requests').doc("wr_${const Uuid().v4()}");

      final result = await _db.runTransaction<String?>((transaction) async {
        final userSnap = await transaction.get(userDocRef);
        if (!userSnap.exists) return 'User not found.';

        final currentUser = UserModel.fromJson(userSnap.data()!);

        if (currentUser.walletCoins < amount) {
          return 'Insufficient coins in wallet.';
        }

        final txId = "tx_${const Uuid().v4()}";
        final newBalance = currentUser.walletCoins - amount;

        transaction.update(userDocRef, {'walletCoins': newBalance});

        // Set withdrawal request
        transaction.set(withdrawDocRef, WithdrawRequestModel(
          id: withdrawDocRef.id,
          userUid: currentUser.uid,
          userName: currentUser.name,
          amount: amount,
          payoutAccount: PayoutAccountModel(id: 'manual', type: PayoutAccountType.upi, upiId: upiId),
          upiId: upiId,
          status: WithdrawStatus.pending,
          createdAt: DateTime.now(),
        ).toJson());

        // Log transaction
        transaction.set(_db.collection('transactions').doc(txId), TransactionModel(
          id: txId,
          userId: currentUser.uid,
          amount: -amount,
          type: TransactionType.withdraw,
          description: 'Withdrawal request submitted',
          createdAt: DateTime.now(),
        ).toJson());

        return null;
      });

      if (result == null) {
        await ref.read(authStateProvider.notifier).refreshProfile();
        ref.invalidate(withdrawRequestsListProvider);
        ref.invalidate(transactionsListProvider);
      }
      return result;
    } catch (e) {
      return 'Withdrawal Transaction failed: $e';
    }
  }
}

// Transaction history (get query only)
final transactionsListProvider = FutureProvider.autoDispose<List<TransactionModel>>((ref) async {
  final user = ref.watch(authStateProvider);
  if (user == null) return [];
  final snap = await _db.collection('transactions')
      .where('userId', isEqualTo: user.uid)
      .get();
  
  final list = snap.docs.map((doc) => TransactionModel.fromJson(doc.data())).toList();
  list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
  return list;
});

// Notifications count badge (Stream allowed for real-time unreads count)
final unreadNotificationsCountProvider = StreamProvider.autoDispose<int>((ref) {
  final user = ref.watch(authStateProvider);
  if (user == null) return Stream.value(0);
  return _db.collection('notifications')
      .where('read', isEqualTo: false)
      .snapshots()
      .map((snap) => snap.docs
          .map((doc) => NotificationModel.fromJson(doc.data()))
          .where((n) => n.isGlobal || n.recipientUid == user.uid)
          .length);
});

// Notifications list (get query only)
final notificationsListProvider = FutureProvider.autoDispose<List<NotificationModel>>((ref) async {
  final user = ref.watch(authStateProvider);
  if (user == null) return [];
  final snap = await _db.collection('notifications').get();
  final list = snap.docs
      .map((doc) => NotificationModel.fromJson(doc.data()))
      .where((n) => n.isGlobal || n.recipientUid == user.uid)
      .toList();
  list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
  return list;
});

// Withdrawal requests user list (get query only)
final withdrawRequestsListProvider = FutureProvider.autoDispose<List<WithdrawRequestModel>>((ref) async {
  final user = ref.watch(authStateProvider);
  if (user == null) return [];
  final snap = await _db.collection('withdraw_requests')
      .where('userUid', isEqualTo: user.uid)
      .get();
  final list = snap.docs.map((doc) => WithdrawRequestModel.fromJson(doc.data())).toList();
  list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
  return list;
});

// --- ADMIN DASHBOARD READS (GET ONCE) & MUTATIONS ---
final adminWalletRequestsProvider = FutureProvider.autoDispose<List<WalletRequestModel>>((ref) async {
  final snap = await _db.collection('wallet_requests').get();
  final list = snap.docs.map((doc) => WalletRequestModel.fromJson(doc.data())).toList();
  list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
  return list;
});

final adminWithdrawalRequestsProvider = FutureProvider.autoDispose<List<WithdrawRequestModel>>((ref) async {
  final snap = await _db.collection('withdraw_requests').get();
  final list = snap.docs.map((doc) => WithdrawRequestModel.fromJson(doc.data())).toList();
  list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
  return list;
});

final adminUsersListProvider = FutureProvider.autoDispose<List<UserModel>>((ref) async {
  final snap = await _db.collection('users').get();
  return snap.docs.map((doc) => UserModel.fromJson(doc.data())).toList();
});

class AdminController {
  static Future<void> writeAuditLog(String action, String desc, UserModel admin) async {
    final logId = const Uuid().v4();
    await _db.collection('audit_logs').doc(logId).set(AdminAuditLogModel(
      id: logId,
      actionType: action,
      description: desc,
      adminUid: admin.uid,
      adminName: admin.name,
      timestamp: DateTime.now(),
    ).toJson());
  }

  static Future<void> createTournament(MatchModel tournament, UserModel admin) async {
    final batch = _db.batch();
    batch.set(_db.collection('tournaments').doc(tournament.id), tournament.toJson());
    batch.update(_db.collection('settings').doc('stats'), {
      'liveTournamentsCount': FieldValue.increment(1),
      'totalPrizePool': FieldValue.increment(tournament.prizePool),
    });
    await batch.commit();
    await writeAuditLog('create_tournament', 'Created tournament "${tournament.title}"', admin);
  }

  static Future<void> updateTournament(MatchModel tournament, UserModel admin) async {
    await _db.collection('tournaments').doc(tournament.id).update(tournament.toJson());
    await writeAuditLog('update_tournament', 'Updated tournament params for "${tournament.title}"', admin);
  }

  static Future<void> deleteTournament(String id, String title, UserModel admin) async {
    final doc = await _db.collection('tournaments').doc(id).get();
    if (!doc.exists) return;
    
    final t = MatchModel.fromJson(doc.data()!);
    final batch = _db.batch();
    batch.delete(_db.collection('tournaments').doc(id));
    batch.update(_db.collection('settings').doc('stats'), {
      'liveTournamentsCount': FieldValue.increment(-1),
      'totalPrizePool': FieldValue.increment(-t.prizePool),
    });
    
    await batch.commit();
    await writeAuditLog('delete_tournament', 'Deleted tournament "$title"', admin);
  }

  /// Publish results and credit prizes safely via Transactions.
  /// Prevents double-credits by checking the 'isCompleted' flag inside the transaction.
  static Future<String?> publishResults({
    required String tournamentId,
    required List<MatchRankModel> rankings,
    required UserModel admin,
    String? videoUrl,
  }) async {
    try {
      final result = await _db.runTransaction<String?>((transaction) async {
        final matchDocRef = _db.collection('tournaments').doc(tournamentId);
        final matchSnapshot = await transaction.get(matchDocRef);
        if (!matchSnapshot.exists) return 'Tournament details not found.';

        final match = MatchModel.fromJson(matchSnapshot.data()!);
        if (match.isCompleted) return 'Results are already published for this match.';

        // Credit players atomically
        for (final rank in rankings) {
          if (rank.prizeCoins > 0) {
            final userDocRef = _db.collection('users').doc(rank.userUid);
            final userSnapshot = await transaction.get(userDocRef);
            if (userSnapshot.exists) {
              final user = UserModel.fromJson(userSnapshot.data()!);
              final updatedCoins = user.walletCoins + rank.prizeCoins;
              transaction.update(userDocRef, {'walletCoins': updatedCoins});

              // Log unique transactionId
              final txId = "tx_${const Uuid().v4()}";
              transaction.set(_db.collection('transactions').doc(txId), TransactionModel(
                id: txId,
                userId: rank.userUid,
                amount: rank.prizeCoins,
                type: TransactionType.reward,
                description: 'Rank #${rank.rank} Prize in Match: ${match.title}',
                createdAt: DateTime.now(),
              ).toJson());
            }
          }
        }

        // Complete the match
        transaction.update(matchDocRef, {
          'isCompleted': true,
          'status': TournamentStatus.completed.name,
          'rankings': rankings.map((r) => r.toJson()).toList(),
          if (videoUrl != null && videoUrl.isNotEmpty) 'videoUrl': videoUrl,
        });

        // Trigger Notification
        final notifId = const Uuid().v4();
        transaction.set(_db.collection('notifications').doc(notifId), NotificationModel(
          id: notifId,
          title: 'Tournament Standings Published',
          body: 'Leaderboards for "${match.title}" are now available. Check the winners standings!',
          createdAt: DateTime.now(),
          type: 'general',
          isGlobal: true,
        ).toJson());

        return null;
      });

      if (result == null) {
        await writeAuditLog('publish_results', 'Published standings for match ID $tournamentId', admin);
      }
      return result;
    } catch (e) {
      return 'Failed to publish results: $e';
    }
  }

  /// Approve deposit request securely
  static Future<String?> approveDepositRequest(String requestId, UserModel admin, int referralRewardCoins, int newJoinerRewardCoins) async {
    try {
      final reqDocRef = _db.collection('wallet_requests').doc(requestId);
      
      final result = await _db.runTransaction<String?>((transaction) async {
        final reqSnapshot = await transaction.get(reqDocRef);
        if (!reqSnapshot.exists) return 'Request not found.';

        final req = WalletRequestModel.fromJson(reqSnapshot.data()!);
        if (req.status != WalletRequestStatus.pending) return 'Request is already processed.';

        final userDocRef = _db.collection('users').doc(req.userId);
        final userSnapshot = await transaction.get(userDocRef);
        if (!userSnapshot.exists) return 'User account details missing.';

        final targetUser = UserModel.fromJson(userSnapshot.data()!);

        // Determine if this is their first approved deposit
        final previousDepositsQuery = await _db.collection('wallet_requests')
            .where('userId', isEqualTo: req.userId)
            .where('status', isEqualTo: WalletRequestStatus.approved.name)
            .get();

        final isFirstDeposit = previousDepositsQuery.docs.isEmpty;

        int finalUserBalance = targetUser.walletCoins + req.amount;
        bool referralEligible = false;
        UserModel? referrerUser;

        if (isFirstDeposit && targetUser.referredBy != null) {
          final refQuery = await _db.collection('users')
              .where('referralCode', isEqualTo: targetUser.referredBy)
              .get();
          
          if (refQuery.docs.isNotEmpty) {
            referrerUser = UserModel.fromJson(refQuery.docs.first.data());
            referralEligible = true;
          }
        }

        // Credit target user
        transaction.update(userDocRef, {'walletCoins': finalUserBalance});

        // Set approved status
        transaction.update(reqDocRef, {'status': WalletRequestStatus.approved.name});

        // Log deposit transaction
        final txId = "tx_${const Uuid().v4()}";
        transaction.set(_db.collection('transactions').doc(txId), TransactionModel(
          id: txId,
          userId: req.userId,
          amount: req.amount,
          type: TransactionType.deposit,
          description: 'Wallet cash deposit approved',
          createdAt: DateTime.now(),
        ).toJson());

        // Handle referral bonuses atomically
        if (referralEligible && referrerUser != null) {
          // Credit referrer
          final referrerDocRef = _db.collection('users').doc(referrerUser.uid);
          transaction.update(referrerDocRef, {'walletCoins': referrerUser.walletCoins + referralRewardCoins});

          // Log referrer transaction
          final refTxId = "tx_${const Uuid().v4()}";
          transaction.set(_db.collection('transactions').doc(refTxId), TransactionModel(
            id: refTxId,
            userId: referrerUser.uid,
            amount: referralRewardCoins,
            type: TransactionType.referralReward,
            description: 'Referral bonus from player: ${targetUser.name}',
            createdAt: DateTime.now(),
          ).toJson());

          // Credit referee
          transaction.update(userDocRef, {'walletCoins': finalUserBalance + newJoinerRewardCoins});

          // Log referee transaction
          final refereeTxId = "tx_${const Uuid().v4()}";
          transaction.set(_db.collection('transactions').doc(refereeTxId), TransactionModel(
            id: refereeTxId,
            userId: req.userId,
            amount: newJoinerRewardCoins,
            type: TransactionType.referralReward,
            description: 'Referral signup coins rewards credited',
            createdAt: DateTime.now(),
          ).toJson());
        }

        // Notify user
        final notifId = const Uuid().v4();
        transaction.set(_db.collection('notifications').doc(notifId), NotificationModel(
          id: notifId,
          title: 'Deposit Approved',
          body: 'Your deposit of ${req.amount} coins is verified. Have fun, survivor!',
          createdAt: DateTime.now(),
          type: 'wallet',
          recipientUid: req.userId,
          isGlobal: false,
        ).toJson());

        return null;
      });

      if (result == null) {
        await writeAuditLog('approve_deposit', 'Approved deposit request ID: $requestId for amount', admin);
      }
      return result;
    } catch (e) {
      return 'Failed to approve: $e';
    }
  }

  static Future<void> rejectDepositRequest(String requestId, String reason, UserModel admin) async {
    final doc = await _db.collection('wallet_requests').doc(requestId).get();
    if (!doc.exists) return;
    final req = WalletRequestModel.fromJson(doc.data()!);

    final batch = _db.batch();
    batch.update(_db.collection('wallet_requests').doc(requestId), {
      'status': WalletRequestStatus.rejected.name,
      'rejectionReason': reason,
    });

    // Notify user
    final notifId = const Uuid().v4();
    batch.set(_db.collection('notifications').doc(notifId), NotificationModel(
      id: notifId,
      title: 'Deposit Rejected',
      body: 'Your deposit of ${req.amount} coins was rejected: $reason',
      createdAt: DateTime.now(),
      type: 'wallet',
      recipientUid: req.userId,
      isGlobal: false,
    ).toJson());

    await batch.commit();
    await writeAuditLog('reject_deposit', 'Rejected deposit request ID: $requestId (Reason: $reason)', admin);
  }

  static Future<String?> approveWithdrawalRequest(String withdrawId, UserModel admin) async {
    try {
      final docRef = _db.collection('withdraw_requests').doc(withdrawId);
      final result = await _db.runTransaction<String?>((transaction) async {
        final snap = await transaction.get(docRef);
        if (!snap.exists) return 'Withdrawal details not found.';

        final w = WithdrawRequestModel.fromJson(snap.data()!);
        if (w.status != WithdrawStatus.pending) return 'Request already processed.';

        // Set approved
        transaction.update(docRef, {'status': WithdrawStatus.success.name});

        // Notify user
        final notifId = const Uuid().v4();
        transaction.set(_db.collection('notifications').doc(notifId), NotificationModel(
          id: notifId,
          title: 'Withdrawal Successful',
          body: 'Your cashout of INR ${w.amount} is processed successfully.',
          createdAt: DateTime.now(),
          type: 'wallet',
          recipientUid: w.userUid,
          isGlobal: false,
        ).toJson());

        return null;
      });

      if (result == null) {
        await writeAuditLog('approve_withdrawal', 'Approved cashout request ID: $withdrawId', admin);
      }
      return result;
    } catch (e) {
      return 'Failed to approve cashout: $e';
    }
  }

  static Future<String?> rejectWithdrawalRequest(String withdrawId, String reason, UserModel admin) async {
    try {
      final docRef = _db.collection('withdraw_requests').doc(withdrawId);
      final result = await _db.runTransaction<String?>((transaction) async {
        final snap = await transaction.get(docRef);
        if (!snap.exists) return 'Withdrawal details not found.';

        final w = WithdrawRequestModel.fromJson(snap.data()!);
        if (w.status != WithdrawStatus.pending) return 'Request already processed.';

        final userDocRef = _db.collection('users').doc(w.userUid);
        final userSnap = await transaction.get(userDocRef);
        if (!userSnap.exists) return 'User account not found.';

        final user = UserModel.fromJson(userSnap.data()!);
        final refundedCoins = user.walletCoins + w.amount;

        // Refund coins and update status
        transaction.update(userDocRef, {'walletCoins': refundedCoins});
        transaction.update(docRef, {
          'status': WithdrawStatus.failed.name,
          'rejectionReason': reason,
        });

        // Log refund transaction
        final txId = "tx_${const Uuid().v4()}";
        transaction.set(_db.collection('transactions').doc(txId), TransactionModel(
          id: txId,
          userId: w.userUid,
          amount: w.amount,
          type: TransactionType.refund,
          description: 'Withdrawal rejected: refund coins',
          createdAt: DateTime.now(),
        ).toJson());

        // Notify user
        final notifId = const Uuid().v4();
        transaction.set(_db.collection('notifications').doc(notifId), NotificationModel(
          id: notifId,
          title: 'Withdrawal Rejected - Refunded',
          body: 'Your cashout of INR ${w.amount} was rejected: $reason. Coins refunded.',
          createdAt: DateTime.now(),
          type: 'wallet',
          recipientUid: w.userUid,
          isGlobal: false,
        ).toJson());

        return null;
      });

      if (result == null) {
        await writeAuditLog('reject_withdrawal', 'Rejected cashout request ID: $withdrawId (Reason: $reason)', admin);
      }
      return result;
    } catch (e) {
      return 'Failed to reject cashout: $e';
    }
  }

  static Future<void> toggleUserSuspension(String uid, bool suspend, UserModel admin) async {
    await _db.collection('users').doc(uid).update({'isSuspended': suspend});
    await writeAuditLog('toggle_suspend', 'Suspension of user UID $uid changed to $suspend', admin);
  }

  static Future<void> updateSettings(AppSettings settings, UserModel admin) async {
    await _db.collection('settings').doc('app_config').set({
      'referralRewardCoins': settings.referralRewardCoins,
      'newJoinerRewardCoins': settings.newJoinerRewardCoins,
      'minWithdrawAmount': settings.minWithdrawAmount,
      'maintenanceMode': settings.maintenanceMode,
      'roomRevealMinutes': settings.roomRevealMinutes,
      'maxWalletLimit': settings.maxWalletLimit,
      'telegramLink': settings.telegramLink,
    });
    await writeAuditLog('update_settings', 'Updated global AppConfig parameters', admin);
  }

  static Future<void> broadcastNotification(String title, String body, UserModel admin) async {
    final notifId = const Uuid().v4();
    await _db.collection('notifications').doc(notifId).set(NotificationModel(
      id: notifId,
      title: title,
      body: body,
      createdAt: DateTime.now(),
      type: 'general',
      isGlobal: true,
    ).toJson());
    await writeAuditLog('broadcast_notification', 'Broadcasted notification: "$title"', admin);
  }
}
