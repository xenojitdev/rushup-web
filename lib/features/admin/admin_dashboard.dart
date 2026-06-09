import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:uuid/uuid.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../core/theme/theme.dart';
import '../../core/state/app_state.dart';
import '../../core/models/models.dart';
import '../../core/widgets/app_avatar.dart';

class AdminDashboardScreen extends ConsumerWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Fetch live firebase collections asynchronously
    final usersAsync = ref.watch(adminUsersListProvider);
    final tournamentsAsync = ref.watch(tournamentsListProvider);
    final depositsAsync = ref.watch(adminWalletRequestsProvider);
    final withdrawsAsync = ref.watch(adminWithdrawalRequestsProvider);
    final statsAsync = ref.watch(statsProvider);

    final currentUser = ref.watch(authStateProvider);
    if (currentUser == null || currentUser.role != UserRole.admin) {
      return const Scaffold(
        body: Center(child: Text('Access Denied: Administrator permissions required.', style: TextStyle(color: Colors.redAccent))),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('CONTROL PANEL', style: GoogleFonts.outfit(fontWeight: FontWeight.w900, letterSpacing: 2, fontSize: 16)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Admin Welcome/Header Banner
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [EsportsTheme.primary, Color(0xFF5B21B6)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: EsportsTheme.primary.withValues(alpha: 0.2),
                    blurRadius: 15,
                    offset: const Offset(0, 5),
                  )
                ],
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 30,
                    backgroundColor: Colors.white24,
                    child: AppAvatar(avatarId: currentUser.profileImage, radius: 26),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Welcome, ${currentUser.name}',
                          style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: EsportsTheme.secondary,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'PLATFORM SYSTEM ADMIN',
                            style: GoogleFonts.outfit(fontSize: 8, fontWeight: FontWeight.w900, color: Colors.black),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),

            // Stats Section
            _buildSectionHeader('PLATFORM STATISTICS'),
            const SizedBox(height: 12),
            statsAsync.when(
              data: (stats) => GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.5,
                children: [
                  usersAsync.when(
                    data: (list) => _buildStatCard(context, 'Total Players', '${list.length}', Icons.people, EsportsTheme.primary),
                    loading: () => _buildStatLoadingCard(context, 'Total Players'),
                    error: (_, __) => _buildStatCard(context, 'Total Players', 'Error', Icons.people, EsportsTheme.primary),
                  ),
                  tournamentsAsync.when(
                    data: (list) => _buildStatCard(
                      context,
                      'Active Matches',
                      '${list.where((m) => m.status != TournamentStatus.completed && m.status != TournamentStatus.cancelled).length}',
                      Icons.sports_esports,
                      EsportsTheme.secondary,
                    ),
                    loading: () => _buildStatLoadingCard(context, 'Active Matches'),
                    error: (_, __) => _buildStatCard(context, 'Active Matches', 'Error', Icons.sports_esports, EsportsTheme.secondary),
                  ),
                  _buildStatCard(context, 'Live Rooms', '${stats.liveTournamentsCount}', Icons.military_tech, const Color(0xFF10B981)),
                  _buildStatCard(context, 'Total Prize Pool', '₹${stats.totalPrizePool}', Icons.workspace_premium_rounded, EsportsTheme.secondary),
                ],
              ),
              loading: () => const Center(child: CircularProgressIndicator(color: EsportsTheme.primary)),
              error: (e, s) => Text('Error loading stats: $e', style: const TextStyle(color: Colors.redAccent)),
            ),
            const SizedBox(height: 32),

            // Group 1: Matches
            _buildSectionHeader('TOURNAMENTS & LOBBIES'),
            const SizedBox(height: 12),
            _buildModuleTile(
              context,
              title: 'Match Management',
              subtitle: 'Create matches, publish room credentials, disburse payouts',
              icon: Icons.sports_esports_outlined,
              color: EsportsTheme.primary,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const AdminMatchesScreen()),
                );
              },
            ),
            const SizedBox(height: 24),

            // Group 2: Financial
            _buildSectionHeader('FINANCIAL VERIFICATION'),
            const SizedBox(height: 12),
            _buildModuleTile(
              context,
              title: 'Wallet Deposits Requests',
              subtitle: 'Verify UTR status and approve coins deposits',
              icon: Icons.account_balance_wallet_outlined,
              color: EsportsTheme.secondary,
              badgeAsync: depositsAsync.whenData((list) => list.where((r) => r.status == WalletRequestStatus.pending).length),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const AdminWalletRequestsScreen()),
                ).then((_) {
                  ref.invalidate(adminWalletRequestsProvider);
                });
              },
            ),
            _buildModuleTile(
              context,
              title: 'Withdrawal Approvals',
              subtitle: 'Process manual payouts to player UPI targets',
              icon: Icons.outbox_rounded,
              color: Colors.orangeAccent,
              badgeAsync: withdrawsAsync.whenData((list) => list.where((w) => w.status == WithdrawStatus.pending).length),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const AdminWithdrawRequestsScreen()),
                ).then((_) {
                  ref.invalidate(adminWithdrawalRequestsProvider);
                });
              },
            ),
            const SizedBox(height: 24),

            // Group 3: System
            _buildSectionHeader('SYSTEM CONFIGURATIONS'),
            const SizedBox(height: 12),
            _buildModuleTile(
              context,
              title: 'Player Access Control',
              subtitle: 'Manage user profiles and suspend accounts',
              icon: Icons.people_outline,
              color: const Color(0xFF8B5CF6),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const AdminUsersScreen()),
                );
              },
            ),
            _buildModuleTile(
              context,
              title: 'Global Platform Settings',
              subtitle: 'Configure referrals, wallet limits & maintenance locks',
              icon: Icons.settings_applications_outlined,
              color: const Color(0xFF10B981),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const AdminSettingsScreen()),
                );
              },
            ),
            _buildModuleTile(
              context,
              title: 'Announcements Broadcast',
              subtitle: 'Send global notifications to dashboard inboxes',
              icon: Icons.campaign_outlined,
              color: const Color(0xFF06B6D4),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const AdminBroadcastScreen()),
                );
              },
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 16,
          decoration: BoxDecoration(
            color: EsportsTheme.secondary,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          title,
          style: GoogleFonts.outfit(
            fontSize: 12,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.5,
            color: Colors.white.withOpacity(0.85),
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard(BuildContext context, String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: EsportsTheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: EsportsTheme.border, width: 1.5),
        gradient: LinearGradient(
          colors: [
            EsportsTheme.surface,
            EsportsTheme.surfaceLight.withValues(alpha: 0.5),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title.toUpperCase(),
                style: GoogleFonts.outfit(fontSize: 10, fontWeight: FontWeight.bold, color: EsportsTheme.textMuted),
              ),
              CircleAvatar(
                radius: 14,
                backgroundColor: color.withValues(alpha: 0.1),
                child: Icon(icon, color: color, size: 14),
              ),
            ],
          ),
          Text(
            value,
            style: GoogleFonts.outfit(fontSize: 22, fontWeight: FontWeight.w900, color: Colors.white),
          ),
        ],
      ),
    );
  }

  Widget _buildStatLoadingCard(BuildContext context, String title) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: EsportsTheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: EsportsTheme.border, width: 1.5),
      ),
      child: const Center(child: CircularProgressIndicator(color: EsportsTheme.primary)),
    );
  }

  Widget _buildModuleTile(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
    AsyncValue<int>? badgeAsync,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      color: EsportsTheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: EsportsTheme.border, width: 1.5),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        onTap: onTap,
        leading: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        title: Row(
          children: [
            Expanded(child: Text(title, style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 14))),
            if (badgeAsync != null)
              badgeAsync.when(
                data: (count) => count > 0
                    ? Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: EsportsTheme.primary,
                          borderRadius: BorderRadius.circular(8),
                          boxShadow: [
                            BoxShadow(
                              color: EsportsTheme.primary.withValues(alpha: 0.3),
                              blurRadius: 6,
                            )
                          ],
                        ),
                        child: Text(
                          '$count PENDING',
                          style: GoogleFonts.outfit(fontSize: 8, fontWeight: FontWeight.w900, color: Colors.white),
                        ),
                      )
                    : const SizedBox(),
                loading: () => const SizedBox(),
                error: (_, __) => const SizedBox(),
              ),
          ],
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4.0),
          child: Text(subtitle, style: const TextStyle(fontSize: 11, color: EsportsTheme.textSecondary)),
        ),
        trailing: const Icon(Icons.arrow_forward_ios_rounded, color: EsportsTheme.textMuted, size: 14),
      ),
    );
  }
}

// Helper function to fetch user profiles dynamically by UID list without using MockDatabase
Future<List<UserModel>> _fetchJoinedPlayers(List<String> uids) async {
  if (uids.isEmpty) return [];
  try {
    final futures = uids.map((uid) => FirebaseFirestore.instance.collection('users').doc(uid).get());
    final docs = await Future.wait(futures);
    return docs
        .where((doc) => doc.exists)
        .map((doc) => UserModel.fromJson(doc.data()!))
        .toList();
  } catch (e) {
    debugPrint('Error loading players profiles: $e');
    return [];
  }
}

// --- 1. ADMIN MATCHES CONTROLLER ---
class AdminMatchesScreen extends ConsumerStatefulWidget {
  const AdminMatchesScreen({super.key});

  @override
  ConsumerState<AdminMatchesScreen> createState() => _AdminMatchesScreenState();
}

class _AdminMatchesScreenState extends ConsumerState<AdminMatchesScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _entryController = TextEditingController();
  final _prizeController = TextEditingController();
  final _slotsController = TextEditingController();
  final _perKillController = TextEditingController(text: '2');
  final _booyahController = TextEditingController(text: '20');
  final _mapController = TextEditingController(text: 'Bermuda');
  final _rulesController = TextEditingController(text: 'Standard Competitive tournament play rules.');
  
  MatchMode _selectedMode = MatchMode.loneWolf;
  String _selectedType = 'public_slot'; // public_slot or team_vs_team
  DateTime _selectedTime = DateTime.now().add(const Duration(hours: 4));
  DateTime _selectedDeadline = DateTime.now().add(const Duration(hours: 3));

  @override
  void dispose() {
    _titleController.dispose();
    _entryController.dispose();
    _prizeController.dispose();
    _slotsController.dispose();
    _perKillController.dispose();
    _booyahController.dispose();
    _mapController.dispose();
    _rulesController.dispose();
    super.dispose();
  }

  void _showCreateMatchDialog(UserModel admin) {
    _titleController.clear();
    _entryController.clear();
    _prizeController.clear();
    _slotsController.clear();
    _perKillController.text = '2';
    _booyahController.text = '20';
    _selectedTime = DateTime.now().add(const Duration(hours: 4));
    _selectedDeadline = DateTime.now().add(const Duration(hours: 3));

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: EsportsTheme.surface,
              title: Text(
                'CREATE NEW MATCH',
                style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              content: SingleChildScrollView(
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextFormField(
                        controller: _titleController,
                        decoration: const InputDecoration(labelText: 'Match Title'),
                        validator: (v) => v == null || v.trim().isEmpty ? 'Required' : null,
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                        value: _selectedType,
                        decoration: const InputDecoration(labelText: 'Tournament Category'),
                        items: const [
                          DropdownMenuItem(value: 'public_slot', child: Text('Solo (Public Slots)')),
                          DropdownMenuItem(value: 'team_vs_team', child: Text('Squad Match (Team VS Team)')),
                        ],
                        onChanged: (val) {
                          if (val != null) {
                            setDialogState(() => _selectedType = val);
                          }
                        },
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<MatchMode>(
                        value: _selectedMode,
                        decoration: const InputDecoration(labelText: 'Game Mode'),
                        items: MatchMode.values.map((mode) {
                          return DropdownMenuItem(value: mode, child: Text(mode.displayName));
                        }).toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setDialogState(() => _selectedMode = val);
                          }
                        },
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: _mapController,
                        decoration: const InputDecoration(labelText: 'Map Name'),
                        validator: (v) => v == null || v.trim().isEmpty ? 'Required' : null,
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: _entryController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Entry Fee Coins'),
                        validator: (v) => v == null || int.tryParse(v) == null ? 'Invalid' : null,
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: _prizeController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Prize Pool Coins'),
                        validator: (v) => v == null || int.tryParse(v) == null ? 'Invalid' : null,
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: _perKillController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Per Kill Reward Coins'),
                        validator: (v) => v == null || int.tryParse(v) == null ? 'Invalid' : null,
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: _booyahController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Booyah Reward Coins'),
                        validator: (v) => v == null || int.tryParse(v) == null ? 'Invalid' : null,
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: _slotsController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Max Slots / Capacity'),
                        validator: (v) => v == null || int.tryParse(v) == null ? 'Invalid' : null,
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Match Schedule:', style: TextStyle(fontSize: 11)),
                          OutlinedButton(
                            onPressed: () async {
                              final pickedDate = await showDatePicker(
                                context: context,
                                initialDate: _selectedTime,
                                firstDate: DateTime.now(),
                                lastDate: DateTime.now().add(const Duration(days: 30)),
                              );
                              if (pickedDate != null) {
                                if (!context.mounted) return;
                                final pickedTime = await showTimePicker(
                                  context: context,
                                  initialTime: TimeOfDay.fromDateTime(_selectedTime),
                                );
                                if (pickedTime != null) {
                                  setDialogState(() {
                                    _selectedTime = DateTime(
                                      pickedDate.year,
                                      pickedDate.month,
                                      pickedDate.day,
                                      pickedTime.hour,
                                      pickedTime.minute,
                                    );
                                  });
                                }
                              }
                            },
                            child: Text(
                              '${_selectedTime.day}/${_selectedTime.month} at ${_selectedTime.hour}:${_selectedTime.minute.toString().padLeft(2, '0')}',
                              style: const TextStyle(fontSize: 10),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Registration Close:', style: TextStyle(fontSize: 11)),
                          OutlinedButton(
                            onPressed: () async {
                              final pickedDate = await showDatePicker(
                                context: context,
                                initialDate: _selectedDeadline,
                                firstDate: DateTime.now(),
                                lastDate: DateTime.now().add(const Duration(days: 30)),
                              );
                              if (pickedDate != null) {
                                if (!context.mounted) return;
                                final pickedTime = await showTimePicker(
                                  context: context,
                                  initialTime: TimeOfDay.fromDateTime(_selectedDeadline),
                                );
                                if (pickedTime != null) {
                                  setDialogState(() {
                                    _selectedDeadline = DateTime(
                                      pickedDate.year,
                                      pickedDate.month,
                                      pickedDate.day,
                                      pickedTime.hour,
                                      pickedTime.minute,
                                    );
                                  });
                                }
                              }
                            },
                            child: Text(
                              '${_selectedDeadline.day}/${_selectedDeadline.month} at ${_selectedDeadline.hour}:${_selectedDeadline.minute.toString().padLeft(2, '0')}',
                              style: const TextStyle(fontSize: 10),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('CANCEL', style: TextStyle(color: EsportsTheme.textSecondary)),
                ),
                ElevatedButton(
                  onPressed: () async {
                    if (!_formKey.currentState!.validate()) return;
                    
                    final newMatch = MatchModel(
                      id: const Uuid().v4(),
                      title: _titleController.text.trim(),
                      banner: 'assets/banner.png',
                      mode: _selectedMode,
                      map: _mapController.text.trim(),
                      entryFee: int.parse(_entryController.text),
                      prizePool: int.parse(_prizeController.text),
                      perKill: int.parse(_perKillController.text),
                      booyah: int.parse(_booyahController.text),
                      totalSlots: int.parse(_slotsController.text),
                      joinedUserIds: [],
                      registeredTeamIds: [],
                      tournamentType: _selectedType,
                      matchTime: _selectedTime,
                      registrationDeadline: _selectedDeadline,
                      rules: _rulesController.text.trim(),
                    );

                    await AdminController.createTournament(newMatch, admin);
                    if (context.mounted) {
                      Navigator.pop(context);
                      ref.invalidate(tournamentsListProvider);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('New match lobby successfully created!'), backgroundColor: EsportsTheme.secondary),
                      );
                    }
                  },
                  child: const Text('CREATE'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showPublishCredentialsDialog(String matchId, UserModel admin) {
    final roomController = TextEditingController();
    final pwdController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: EsportsTheme.surface,
          title: Text(
            'PUBLISH ROOM CREDENTIALS',
            style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: roomController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Custom Room ID'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: pwdController,
                decoration: const InputDecoration(labelText: 'Room Password'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('CANCEL', style: TextStyle(color: EsportsTheme.textSecondary)),
            ),
            ElevatedButton(
              onPressed: () async {
                if (roomController.text.trim().isEmpty) return;
                
                await FirebaseFirestore.instance.collection('tournaments').doc(matchId).update({
                  'roomId': roomController.text.trim(),
                  'roomPassword': pwdController.text.trim(),
                  'status': TournamentStatus.live.name, // update match status to Live
                });

                await AdminController.writeAuditLog(
                  'publish_credentials', 
                  'Published Room credentials for match ID $matchId', 
                  admin,
                );

                if (context.mounted) {
                  Navigator.pop(context);
                  ref.invalidate(tournamentsListProvider);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Room ID and Password successfully published!'), backgroundColor: EsportsTheme.secondary),
                  );
                }
              },
              child: const Text('PUBLISH'),
            ),
          ],
        );
      },
    );
  }

  void _showCompileResultsDialog(MatchModel match, UserModel admin) async {
    if (match.joinedUserIds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cannot compile results: lobby is empty.'), backgroundColor: Colors.redAccent),
      );
      return;
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator(color: EsportsTheme.primary)),
    );

    final playersList = await _fetchJoinedPlayers(match.joinedUserIds);

    if (!mounted) return;
    Navigator.pop(context); // Pop loading indicator

    if (playersList.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to load registered players.'), backgroundColor: Colors.redAccent),
      );
      return;
    }

    String? firstPlaceUid = playersList.first.uid;
    String? secondPlaceUid = playersList.length > 1 ? playersList[1].uid : null;
    
    final firstKillsController = TextEditingController(text: '4');
    final secondKillsController = TextEditingController(text: '2');
    final videoUrlController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: EsportsTheme.surface,
              title: Text(
                'COMPILE & PUBLISH STANDINGS',
                style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Rank 1
                    const Text('🥇 1ST PLACE WINNER:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: EsportsTheme.secondary)),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      initialValue: firstPlaceUid,
                      items: playersList.map((p) {
                        return DropdownMenuItem(value: p.uid, child: Text(p.name));
                      }).toList(),
                      onChanged: (val) => setDialogState(() => firstPlaceUid = val),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: firstKillsController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Winner Kills Count'),
                    ),
                    const SizedBox(height: 16),

                    // Rank 2 (Optional)
                    if (secondPlaceUid != null) ...[
                      const Text('🥈 2ND PLACE WINNER:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Color(0xFFC0C0C0))),
                      const SizedBox(height: 6),
                      DropdownButtonFormField<String>(
                        initialValue: secondPlaceUid,
                        items: playersList.map((p) {
                          return DropdownMenuItem(value: p.uid, child: Text(p.name));
                        }).toList(),
                        onChanged: (val) => setDialogState(() => secondPlaceUid = val),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: secondKillsController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: '2nd Place Kills Count'),
                      ),
                      const SizedBox(height: 16),
                    ],

                    // Video URL (Optional)
                    const Text('📹 MATCH RECORDING VIDEO URL (OPTIONAL):', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: EsportsTheme.textSecondary)),
                    const SizedBox(height: 6),
                    TextField(
                      controller: videoUrlController,
                      keyboardType: TextInputType.url,
                      decoration: const InputDecoration(
                        labelText: 'YouTube/Video Link',
                        hintText: 'https://youtube.com/watch?v=...',
                      ),
                    ),

                    const Divider(height: 32),
                    Text(
                      'Disbursement Summary:\n'
                      '• Rank 1 (Booyah + Kills): ₹${match.booyah} + (Winner Kills * ₹${match.perKill}) Coins\n'
                      '• Rank 2 (Kills): (2nd Place Kills * ₹${match.perKill}) Coins',
                      style: const TextStyle(color: EsportsTheme.textMuted, fontSize: 11, height: 1.4),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('CANCEL', style: TextStyle(color: EsportsTheme.textSecondary)),
                ),
                ElevatedButton(
                  onPressed: () async {
                    final rankings = <MatchRankModel>[];
                    
                    // 1st place
                    final p1 = playersList.firstWhere((p) => p.uid == firstPlaceUid);
                    final p1Kills = int.tryParse(firstKillsController.text) ?? 0;
                    final p1Prize = match.booyah + (p1Kills * match.perKill);
                    rankings.add(MatchRankModel(
                      rank: 1,
                      userName: p1.name,
                      userUid: p1.uid,
                      prizeCoins: p1Prize,
                      kills: p1Kills,
                    ));

                    // 2nd place
                    if (secondPlaceUid != null) {
                      final p2 = playersList.firstWhere((p) => p.uid == secondPlaceUid);
                      final p2Kills = int.tryParse(secondKillsController.text) ?? 0;
                      final p2Prize = p2Kills * match.perKill;
                      rankings.add(MatchRankModel(
                        rank: 2,
                        userName: p2.name,
                        userUid: p2.uid,
                        prizeCoins: p2Prize,
                        kills: p2Kills,
                      ));
                    }

                    final err = await AdminController.publishResults(
                      tournamentId: match.id,
                      rankings: rankings,
                      admin: admin,
                      videoUrl: videoUrlController.text.trim(),
                    );

                    if (context.mounted) {
                      Navigator.pop(context);
                      if (err != null) {
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err), backgroundColor: Colors.redAccent));
                      } else {
                        ref.invalidate(tournamentsListProvider);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Match results officially published! Prizes disbursed.'), backgroundColor: EsportsTheme.secondary),
                        );
                      }
                    }
                  },
                  child: const Text('DISBURSE PRIZES'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final matchesAsync = ref.watch(tournamentsListProvider);
    final adminUser = ref.watch(authStateProvider);

    if (adminUser == null) return const SizedBox();

    return Scaffold(
      appBar: AppBar(
        title: const Text('MATCH LOBBIES'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.add, size: 24, color: EsportsTheme.primary),
            onPressed: () => _showCreateMatchDialog(adminUser),
          ),
        ],
      ),
      body: matchesAsync.when(
        data: (matches) => matches.isEmpty
            ? const Center(child: Text('No match lobbies scheduled.'))
            : ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: matches.length,
                itemBuilder: (context, index) {
                  final match = matches[index];

                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '${match.tournamentType.toUpperCase()} • ${match.mode.displayName.toUpperCase()}',
                                style: const TextStyle(fontWeight: FontWeight.bold, color: EsportsTheme.primary, fontSize: 10),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: match.status == TournamentStatus.completed
                                      ? EsportsTheme.secondary.withValues(alpha: 0.1)
                                      : EsportsTheme.primary.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  match.status.name.toUpperCase(),
                                  style: TextStyle(
                                    fontSize: 8,
                                    fontWeight: FontWeight.bold,
                                    color: match.status == TournamentStatus.completed ? EsportsTheme.secondary : EsportsTheme.primary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(match.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                          const SizedBox(height: 4),
                          Text(
                            'Bookings: ${match.filledSlots}/${match.totalSlots} Slots • Entry: ${match.entryFee}c • Map: ${match.map}',
                            style: const TextStyle(fontSize: 12, color: EsportsTheme.textSecondary),
                          ),
                          const Divider(height: 24),
                          if (!match.isCompleted) ...[
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent, size: 20),
                                  onPressed: () async {
                                    await AdminController.deleteTournament(match.id, match.title, adminUser);
                                    ref.invalidate(tournamentsListProvider);
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Tournament deleted.')));
                                    }
                                  },
                                ),
                                const SizedBox(width: 8),
                                OutlinedButton(
                                  style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4)),
                                  onPressed: () => _showPublishCredentialsDialog(match.id, adminUser),
                                  child: const Text('ROOM ID', style: TextStyle(fontSize: 10)),
                                ),
                                const SizedBox(width: 8),
                                ElevatedButton(
                                  style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4)),
                                  onPressed: () => _showCompileResultsDialog(match, adminUser),
                                  child: const Text('DISBURSE RESULTS', style: TextStyle(fontSize: 10)),
                                ),
                              ],
                            ),
                          ] else ...[
                            const Row(
                              children: [
                                Icon(Icons.verified_user_rounded, color: EsportsTheme.secondary, size: 16),
                                SizedBox(width: 6),
                                Text('Prizes disbursed, match completed.', style: TextStyle(color: EsportsTheme.textSecondary, fontSize: 11)),
                              ],
                            )
                          ]
                        ],
                      ),
                    ),
                  );
                },
              ),
        loading: () => const Center(child: CircularProgressIndicator(color: EsportsTheme.primary)),
        error: (e, s) => Center(child: Text('Error: $e')),
      ),
    );
  }
}

// --- 2. ADMIN PLATFORM CONFIGURATION SETTINGS SCREEN ---
class AdminSettingsScreen extends ConsumerStatefulWidget {
  const AdminSettingsScreen({super.key});

  @override
  ConsumerState<AdminSettingsScreen> createState() => _AdminSettingsScreenState();
}

class _AdminSettingsScreenState extends ConsumerState<AdminSettingsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _refCoinsController = TextEditingController();
  final _joinerCoinsController = TextEditingController();
  final _minWithdrawController = TextEditingController();
  final _revealMinController = TextEditingController();
  final _walletLimitController = TextEditingController();
  final _telegramController = TextEditingController();
  bool _maintenanceMode = false;
  bool _isSaving = false;

  @override
  void dispose() {
    _refCoinsController.dispose();
    _joinerCoinsController.dispose();
    _minWithdrawController.dispose();
    _revealMinController.dispose();
    _walletLimitController.dispose();
    _telegramController.dispose();
    super.dispose();
  }

  void _initFields(AppSettings settings) {
    _refCoinsController.text = settings.referralRewardCoins.toString();
    _joinerCoinsController.text = settings.newJoinerRewardCoins.toString();
    _minWithdrawController.text = settings.minWithdrawAmount.toString();
    _revealMinController.text = settings.roomRevealMinutes.toString();
    _walletLimitController.text = settings.maxWalletLimit.toString();
    _telegramController.text = settings.telegramLink;
    _maintenanceMode = settings.maintenanceMode;
  }

  Future<void> _saveSettings(UserModel admin) async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    try {
      final updated = AppSettings(
        referralRewardCoins: int.parse(_refCoinsController.text),
        newJoinerRewardCoins: int.parse(_joinerCoinsController.text),
        minWithdrawAmount: int.parse(_minWithdrawController.text),
        roomRevealMinutes: int.parse(_revealMinController.text),
        maxWalletLimit: int.parse(_walletLimitController.text),
        telegramLink: _telegramController.text.trim(),
        maintenanceMode: _maintenanceMode,
      );

      await AdminController.updateSettings(updated, admin);
      ref.invalidate(settingsProvider);

      if (mounted) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('App configurations successfully saved.'), backgroundColor: EsportsTheme.secondary),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Save failed: $e'), backgroundColor: Colors.redAccent));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final settingsAsync = ref.watch(settingsProvider);
    final adminUser = ref.watch(authStateProvider);

    if (adminUser == null) return const SizedBox();

    return Scaffold(
      appBar: AppBar(
        title: const Text('GLOBAL APP SETTINGS'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: settingsAsync.when(
        data: (settings) {
          // Pre-populate fields once if empty
          if (_refCoinsController.text.isEmpty) {
            _initFields(settings);
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SwitchListTile(
                    title: const Text('MAINTENANCE MODE'),
                    subtitle: const Text('Toggle lock screen blocking non-admin user access'),
                    value: _maintenanceMode,
                    activeColor: EsportsTheme.primary,
                    onChanged: (val) => setState(() => _maintenanceMode = val),
                  ),
                  const Divider(height: 24),
                  TextFormField(
                    controller: _refCoinsController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Referrer Reward Coins Amount'),
                    validator: (v) => v == null || int.tryParse(v) == null ? 'Invalid integer' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _joinerCoinsController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'New Member SignUp Coins Reward'),
                    validator: (v) => v == null || int.tryParse(v) == null ? 'Invalid integer' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _minWithdrawController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Minimum Coin Cashout Threshold'),
                    validator: (v) => v == null || int.tryParse(v) == null ? 'Invalid integer' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _revealMinController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Room Reveal Countdown Duration (Minutes)'),
                    validator: (v) => v == null || int.tryParse(v) == null ? 'Invalid integer' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _walletLimitController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Maximum User Wallet Coins Balance Limit'),
                    validator: (v) => v == null || int.tryParse(v) == null ? 'Invalid integer' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _telegramController,
                    decoration: const InputDecoration(labelText: 'Customer Telegram Support Link Url'),
                    validator: (v) => v == null || !v.startsWith('http') ? 'Must enter complete url protocol (http/https)' : null,
                  ),
                  const SizedBox(height: 40),
                  ElevatedButton(
                    onPressed: _isSaving ? null : () => _saveSettings(adminUser),
                    child: _isSaving
                        ? const CircularProgressIndicator(color: Colors.white)
                        : const Text('SAVE APP CONFIGURATIONS'),
                  )
                ],
              ),
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator(color: EsportsTheme.primary)),
        error: (e, s) => Center(child: Text('Error: $e')),
      ),
    );
  }
}

// --- 3. ADMIN WALLET APPROVALS CONTROLLER ---
class AdminWalletRequestsScreen extends ConsumerWidget {
  const AdminWalletRequestsScreen({super.key});

  void _rejectRequest(BuildContext context, String reqId, UserModel admin, WidgetRef ref) {
    final reasonController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: EsportsTheme.surface,
        title: const Text('REJECT DEPOSIT REQUEST'),
        content: TextField(
          controller: reasonController,
          decoration: const InputDecoration(labelText: 'Rejection Reason (e.g. Invalid transaction screenshot)'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('CANCEL'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (reasonController.text.trim().isEmpty) return;
              await AdminController.rejectDepositRequest(reqId, reasonController.text.trim(), admin);
              ref.invalidate(adminWalletRequestsProvider);
              if (context.mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Deposit rejected.')));
              }
            },
            child: const Text('CONFIRM REJECT'),
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final requestsAsync = ref.watch(adminWalletRequestsProvider);
    final adminUser = ref.watch(authStateProvider);
    final settingsAsync = ref.watch(settingsProvider);

    if (adminUser == null) return const SizedBox();

    return Scaffold(
      appBar: AppBar(
        title: const Text('DEPOSIT REQUESTS'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: requestsAsync.when(
        data: (requests) => requests.isEmpty
            ? const Center(child: Text('No deposit verification requests found.'))
            : ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: requests.length,
                itemBuilder: (context, index) {
                  final req = requests[index];
                  final isPending = req.status == WalletRequestStatus.pending;

                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'TXID: ${req.id.substring(0, 8).toUpperCase()}',
                                style: const TextStyle(fontSize: 10, color: EsportsTheme.textMuted, fontWeight: FontWeight.bold),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: req.status == WalletRequestStatus.approved
                                      ? EsportsTheme.secondary.withValues(alpha: 0.1)
                                      : (req.status == WalletRequestStatus.rejected ? Colors.redAccent.withValues(alpha: 0.1) : Colors.amber.withValues(alpha: 0.1)),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  req.status.name.toUpperCase(),
                                  style: TextStyle(
                                    fontSize: 8,
                                    fontWeight: FontWeight.bold,
                                    color: req.status == WalletRequestStatus.approved
                                        ? EsportsTheme.secondary
                                        : (req.status == WalletRequestStatus.rejected ? Colors.redAccent : Colors.amber),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text('Player Account Name: ${req.userName}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                          const SizedBox(height: 4),
                          Text('Deposit Amount: ₹${req.amount} INR', style: const TextStyle(color: EsportsTheme.secondary, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              const Text('UTR ID: ', style: TextStyle(color: EsportsTheme.textSecondary, fontSize: 12)),
                              SelectableText(
                                req.utrId,
                                style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 13),
                              ),
                            ],
                          ),
                          if (req.status == WalletRequestStatus.rejected && req.rejectionReason != null) ...[
                            const SizedBox(height: 8),
                            Text('Rejection Reason: ${req.rejectionReason}', style: const TextStyle(color: Colors.redAccent, fontSize: 12, fontWeight: FontWeight.bold)),
                          ],
                          const Divider(height: 24),
                          if (isPending) ...[
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                OutlinedButton(
                                  style: OutlinedButton.styleFrom(foregroundColor: Colors.redAccent, side: const BorderSide(color: Colors.redAccent)),
                                  onPressed: () => _rejectRequest(context, req.id, adminUser, ref),
                                  child: const Text('REJECT', style: TextStyle(fontSize: 11)),
                                ),
                                const SizedBox(width: 12),
                                settingsAsync.when(
                                  data: (settings) => ElevatedButton(
                                    style: ElevatedButton.styleFrom(backgroundColor: EsportsTheme.secondary, foregroundColor: Colors.black),
                                    onPressed: () async {
                                      final err = await AdminController.approveDepositRequest(
                                        req.id,
                                        adminUser,
                                        settings.referralRewardCoins,
                                        settings.newJoinerRewardCoins,
                                      );
                                      ref.invalidate(adminWalletRequestsProvider);
                                      if (context.mounted) {
                                        if (err != null) {
                                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err), backgroundColor: Colors.redAccent));
                                        } else {
                                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Deposit approved! Coins credited.'), backgroundColor: EsportsTheme.secondary));
                                        }
                                      }
                                    },
                                    child: const Text('APPROVE & CREDIT', style: TextStyle(fontSize: 11)),
                                  ),
                                  loading: () => const CircularProgressIndicator(),
                                  error: (_, __) => const SizedBox(),
                                ),
                              ],
                            ),
                          ]
                        ],
                      ),
                    ),
                  );
                },
              ),
        loading: () => const Center(child: CircularProgressIndicator(color: EsportsTheme.primary)),
        error: (e, s) => Center(child: Text('Error: $e')),
      ),
    );
  }
}

// --- 4. ADMIN WITHDRAW APPROVALS SCREEN ---
class AdminWithdrawRequestsScreen extends ConsumerWidget {
  const AdminWithdrawRequestsScreen({super.key});

  void _rejectWithdraw(BuildContext context, String reqId, UserModel admin, WidgetRef ref) {
    final reasonController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: EsportsTheme.surface,
        title: const Text('REJECT WITHDRAW REQUEST'),
        content: TextField(
          controller: reasonController,
          decoration: const InputDecoration(labelText: 'Reason (e.g. Invalid UPI ID address format)'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('CANCEL'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (reasonController.text.trim().isEmpty) return;
              final err = await AdminController.rejectWithdrawalRequest(reqId, reasonController.text.trim(), admin);
              ref.invalidate(adminWithdrawalRequestsProvider);
              if (context.mounted) {
                Navigator.pop(context);
                if (err != null) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err), backgroundColor: Colors.redAccent));
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Withdrawal request rejected. Balance refunded.')));
                }
              }
            },
            child: const Text('CONFIRM REJECT'),
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final withdrawsAsync = ref.watch(adminWithdrawalRequestsProvider);
    final adminUser = ref.watch(authStateProvider);

    if (adminUser == null) return const SizedBox();

    return Scaffold(
      appBar: AppBar(
        title: const Text('WITHDRAW APPROVALS'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: withdrawsAsync.when(
        data: (requests) => requests.isEmpty
            ? const Center(child: Text('No withdraw cashout requests found.'))
            : ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: requests.length,
                itemBuilder: (context, index) {
                  final req = requests[index];
                  final isPending = req.status == WithdrawStatus.pending;
                  final statusColor = req.status == WithdrawStatus.success
                      ? EsportsTheme.secondary
                      : (req.status == WithdrawStatus.failed ? Colors.redAccent : Colors.amber);

                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'WITHDRAW ID: ${req.id.substring(0, 8).toUpperCase()}',
                                style: const TextStyle(fontSize: 10, color: EsportsTheme.textMuted, fontWeight: FontWeight.bold),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: statusColor.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  req.status.name.toUpperCase(),
                                  style: TextStyle(
                                    fontSize: 8,
                                    fontWeight: FontWeight.bold,
                                    color: statusColor,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text('Player Account Name: ${req.userName}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                          const SizedBox(height: 4),
                          Text('Requested Payout: ₹${req.amount} INR', style: const TextStyle(color: EsportsTheme.secondary, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 4),
                          Text('Receiving UPI Address: ${req.upiId}', style: const TextStyle(color: Colors.white, fontSize: 12)),
                          const Divider(height: 24),
                          if (isPending) ...[
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                OutlinedButton(
                                  style: OutlinedButton.styleFrom(foregroundColor: Colors.redAccent, side: const BorderSide(color: Colors.redAccent)),
                                  onPressed: () => _rejectWithdraw(context, req.id, adminUser, ref),
                                  child: const Text('REJECT & REFUND', style: TextStyle(fontSize: 11)),
                                ),
                                const SizedBox(width: 12),
                                ElevatedButton(
                                  style: ElevatedButton.styleFrom(backgroundColor: EsportsTheme.secondary, foregroundColor: Colors.black),
                                  onPressed: () async {
                                    final err = await AdminController.approveWithdrawalRequest(req.id, adminUser);
                                    ref.invalidate(adminWithdrawalRequestsProvider);
                                    if (context.mounted) {
                                      if (err != null) {
                                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err), backgroundColor: Colors.redAccent));
                                      } else {
                                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Withdrawal payout marked successful.'), backgroundColor: EsportsTheme.secondary));
                                      }
                                    }
                                  },
                                  child: const Text('APPROVE PAYOUT', style: TextStyle(fontSize: 11)),
                                ),
                              ],
                            ),
                          ]
                        ],
                      ),
                    ),
                  );
                },
              ),
        loading: () => const Center(child: CircularProgressIndicator(color: EsportsTheme.primary)),
        error: (e, s) => Center(child: Text('Error: $e')),
      ),
    );
  }
}

// --- 5. ADMIN USERS ACCESS CONTROLLERS ---
class AdminUsersScreen extends ConsumerWidget {
  const AdminUsersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final usersAsync = ref.watch(adminUsersListProvider);
    final adminUser = ref.watch(authStateProvider);

    if (adminUser == null) return const SizedBox();

    return Scaffold(
      appBar: AppBar(
        title: const Text('PLAYER ACCESS CONTROL'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: usersAsync.when(
        data: (users) => users.isEmpty
            ? const Center(child: Text('No users registered on RushUp.'))
            : ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: users.length,
                itemBuilder: (context, index) {
                  final u = users[index];
                  final isTargetAdmin = u.role == UserRole.admin;

                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: AppAvatar(
                        avatarId: u.profileImage,
                        radius: 20,
                      ),
                      title: Text(u.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                      subtitle: Text(
                        'Email: ${u.email}\nCoins: ${u.walletCoins} c • Code: ${u.referralCode}',
                        style: const TextStyle(fontSize: 11),
                      ),
                      isThreeLine: true,
                      trailing: isTargetAdmin
                          ? const Text('ADMIN', style: TextStyle(color: EsportsTheme.secondary, fontWeight: FontWeight.bold, fontSize: 10))
                          : OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: u.isSuspended ? EsportsTheme.secondary : EsportsTheme.primary,
                                side: BorderSide(color: u.isSuspended ? EsportsTheme.secondary : EsportsTheme.primary),
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                              ),
                              onPressed: () async {
                                final toggleVal = !u.isSuspended;
                                await AdminController.toggleUserSuspension(u.uid, toggleVal, adminUser);
                                ref.invalidate(adminUsersListProvider);
                              },
                              child: Text(
                                u.isSuspended ? 'UNBAN' : 'SUSPEND',
                                style: const TextStyle(fontSize: 10),
                              ),
                            ),
                    ),
                  );
                },
              ),
        loading: () => const Center(child: CircularProgressIndicator(color: EsportsTheme.primary)),
        error: (e, s) => Center(child: Text('Error: $e')),
      ),
    );
  }
}

// --- 6. ADMIN GLOBAL NOTIFICATION BROADCAST CENTER ---
class AdminBroadcastScreen extends ConsumerStatefulWidget {
  const AdminBroadcastScreen({super.key});

  @override
  ConsumerState<AdminBroadcastScreen> createState() => _AdminBroadcastScreenState();
}

class _AdminBroadcastScreenState extends ConsumerState<AdminBroadcastScreen> {
  final _titleController = TextEditingController();
  final _bodyController = TextEditingController();
  bool _isSending = false;

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  Future<void> _handleSend(UserModel admin) async {
    final title = _titleController.text.trim();
    final body = _bodyController.text.trim();

    if (title.isEmpty || body.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('All fields are required!'), backgroundColor: Colors.redAccent),
      );
      return;
    }

    setState(() => _isSending = true);

    await AdminController.broadcastNotification(title, body, admin);

    if (mounted) {
      setState(() => _isSending = false);
      _titleController.clear();
      _bodyController.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Global announcement broadcasted successfully!'), backgroundColor: EsportsTheme.secondary),
      );
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final adminUser = ref.watch(authStateProvider);

    if (adminUser == null) return const SizedBox();

    return Scaffold(
      appBar: AppBar(
        title: const Text('GLOBAL BROADCAST'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Card(
              margin: EdgeInsets.zero,
              color: EsportsTheme.surfaceDark,
              child: Padding(
                padding: EdgeInsets.all(16.0),
                child: Text(
                  '💡 Broadcasted announcements are pushed globally into the notifications inbox stream of all active user clients.',
                  style: TextStyle(color: EsportsTheme.secondary, fontSize: 11, height: 1.4, fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'Announcement Header Title',
                hintText: 'e.g. Mega Tournament Season Kickoff',
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _bodyController,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Broadcast Announcement Body Content',
                hintText: 'Provide full guidelines here...',
              ),
            ),
            const SizedBox(height: 36),
            ElevatedButton.icon(
              icon: const Icon(Icons.campaign),
              label: _isSending
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Text('BROADCAST ANNOUNCEMENT NOW'),
              onPressed: _isSending ? null : () => _handleSend(adminUser),
            ),
          ],
        ),
      ),
    );
  }
}
