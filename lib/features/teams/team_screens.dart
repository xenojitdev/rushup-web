import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../core/theme/theme.dart';
import '../../core/state/app_state.dart';
import '../../core/models/models.dart';
import '../../core/widgets/app_avatar.dart';
import '../../core/widgets/premium_widgets.dart';

class TeamScreen extends ConsumerStatefulWidget {
  const TeamScreen({super.key});

  @override
  ConsumerState<TeamScreen> createState() => _TeamScreenState();
}

class _TeamScreenState extends ConsumerState<TeamScreen> {
  final _createFormKey = GlobalKey<FormState>();
  final _joinFormKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _shortNameController = TextEditingController();
  final _contactController = TextEditingController();
  final _telegramController = TextEditingController();
  final _passwordController = TextEditingController();

  final _joinIdController = TextEditingController();
  final _joinPasswordController = TextEditingController();

  bool _isLoading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _shortNameController.dispose();
    _contactController.dispose();
    _telegramController.dispose();
    _passwordController.dispose();
    _joinIdController.dispose();
    _joinPasswordController.dispose();
    super.dispose();
  }

  void _showCreateTeamSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: EsportsTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
            top: 20,
            left: 20,
            right: 20,
          ),
          child: SingleChildScrollView(
            child: Form(
              key: _createFormKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'CREATE CUSTOM CLAN SQUAD',
                        style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 1.2),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: EsportsTheme.textSecondary),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                  const Divider(),
                  const SizedBox(height: 12),
                  PremiumTextField(
                    controller: _nameController,
                    labelText: 'Squad Name',
                    hintText: 'e.g. GodLike eSports',
                    validator: (v) => v == null || v.trim().isEmpty ? 'Squad name is required' : null,
                  ),
                  const SizedBox(height: 12),
                  PremiumTextField(
                    controller: _shortNameController,
                    labelText: 'Squad Tag (Max 4 characters)',
                    hintText: 'e.g. GODL',
                    maxLength: 4,
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return 'Short tag is required';
                      if (v.trim().length > 4) return 'Maximum 4 characters';
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  PremiumTextField(
                    controller: _contactController,
                    labelText: 'Contact WhatsApp Number',
                    hintText: 'e.g. +919876543210',
                    keyboardType: TextInputType.phone,
                    validator: (v) => v == null || v.trim().isEmpty ? 'Contact number is required' : null,
                  ),
                  const SizedBox(height: 12),
                  PremiumTextField(
                    controller: _telegramController,
                    labelText: 'Telegram Username',
                    hintText: 'e.g. captain_freefire',
                    validator: (v) => v == null || v.trim().isEmpty ? 'Telegram handle is required' : null,
                  ),
                  const SizedBox(height: 12),
                  PremiumTextField(
                    controller: _passwordController,
                    labelText: 'Squad Joining Password',
                    obscureText: true,
                    validator: (v) => v == null || v.trim().isEmpty ? 'Joining password is required' : null,
                  ),
                  const SizedBox(height: 24),
                  PremiumButton(
                    text: 'CREATE SQUAD',
                    isLoading: _isLoading,
                    onPressed: _handleCreateTeam,
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _showJoinTeamSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: EsportsTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
            top: 20,
            left: 20,
            right: 20,
          ),
          child: SingleChildScrollView(
            child: Form(
              key: _joinFormKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'JOIN SQUAD BY ID',
                        style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 1.2),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: EsportsTheme.textSecondary),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                  const Divider(),
                  const SizedBox(height: 12),
                  PremiumTextField(
                    controller: _joinIdController,
                    labelText: 'Team ID (e.g. RU-12345)',
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return 'Team ID is required';
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  PremiumTextField(
                    controller: _joinPasswordController,
                    labelText: 'Team Password',
                    obscureText: true,
                    validator: (v) => v == null || v.trim().isEmpty ? 'Password is required' : null,
                  ),
                  const SizedBox(height: 24),
                  PremiumButton(
                    text: 'JOIN SQUAD',
                    isLoading: _isLoading,
                    onPressed: _handleJoinTeam,
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _handleCreateTeam() async {
    if (!_createFormKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    final error = await ref.read(activeTeamProvider.notifier).createTeam(
      _nameController.text,
      _shortNameController.text,
      _contactController.text,
      _telegramController.text,
      _passwordController.text,
    );

    if (mounted) {
      setState(() => _isLoading = false);
      if (error != null) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error), backgroundColor: Colors.redAccent));
      } else {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Squad Created Successfully!'), backgroundColor: EsportsTheme.secondary));
        _nameController.clear();
        _shortNameController.clear();
        _contactController.clear();
        _telegramController.clear();
        _passwordController.clear();
      }
    }
  }

  Future<void> _handleJoinTeam() async {
    if (!_joinFormKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    final error = await ref.read(activeTeamProvider.notifier).joinTeam(
      _joinIdController.text.trim().toUpperCase(),
      _joinPasswordController.text,
    );

    if (mounted) {
      setState(() => _isLoading = false);
      if (error != null) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error), backgroundColor: Colors.redAccent));
      } else {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Joined Squad Successfully!'), backgroundColor: EsportsTheme.secondary));
        _joinIdController.clear();
        _joinPasswordController.clear();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authStateProvider);
    final activeTeam = ref.watch(activeTeamProvider);

    if (user == null) return const SizedBox();

    return Scaffold(
      appBar: AppBar(
        title: const Text('MY SQUAD'),
      ),
      body: activeTeam == null
          ? _buildNoTeamView()
          : _buildActiveTeamView(activeTeam, user),
    );
  }

  Widget _buildNoTeamView() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(Icons.groups_outlined, size: 80, color: EsportsTheme.textMuted),
            const SizedBox(height: 16),
            Text(
              'NO ACTIVE CLAN SQUAD',
              style: GoogleFonts.outfit(fontSize: 22, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            const Text(
              'Join or create a custom squad containing up to 4 players to register and compete in Clan vs Clan matches.',
              textAlign: TextAlign.center,
              style: TextStyle(color: EsportsTheme.textSecondary, height: 1.4, fontSize: 13),
            ),
            const SizedBox(height: 40),
            PremiumButton(
              icon: Icons.group_add_rounded,
              text: 'CREATE A SQUAD',
              onPressed: () => _showCreateTeamSheet(context),
            ),
            const SizedBox(height: 12),
            PremiumButton(
              icon: Icons.search_rounded,
              text: 'JOIN A SQUAD BY ID',
              gradientColors: const [
                Color(0xFF2E2E35),
                Color(0xFF1F1F24),
              ],
              onPressed: () => _showJoinTeamSheet(context),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActiveTeamView(TeamModel team, UserModel user) {
    final isCaptain = team.captainUid == user.uid;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header Summary Card
          PremiumCard(
            margin: EdgeInsets.zero,
            child: Column(
              children: [
                CircleAvatar(
                  radius: 36,
                  backgroundColor: EsportsTheme.primary.withValues(alpha: 0.1),
                  backgroundImage: NetworkImage(team.logo),
                ),
                const SizedBox(height: 16),
                Text(team.name, style: GoogleFonts.outfit(fontSize: 22, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text('TAG: [${team.shortName}]', style: const TextStyle(fontWeight: FontWeight.bold, color: EsportsTheme.secondary)),
                const Divider(height: 32),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildSummaryItem('TEAM ID', team.id, copyable: true),
                    Container(width: 1.5, height: 24, color: EsportsTheme.border),
                    _buildSummaryItem('PASSWORD', team.password, copyable: true),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Members list
          Text('SQUAD MEMBERS (${team.memberUids.length}/4)', style: GoogleFonts.outfit(fontSize: 14, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          Column(
            children: team.memberUids.map((memberUid) {
              return FutureBuilder<DocumentSnapshot>(
                future: FirebaseFirestore.instance.collection('users').doc(memberUid).get(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) {
                    return const Padding(
                      padding: EdgeInsets.only(bottom: 8.0),
                      child: SkeletonLoader(width: double.infinity, height: 72, borderRadius: 20),
                    );
                  }
                  final doc = snapshot.data!;
                  if (!doc.exists) {
                    return const SizedBox();
                  }
                  final m = UserModel.fromJson(doc.data() as Map<String, dynamic>);
                  final isMemCaptain = team.captainUid == m.uid;

                  return PremiumCard(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: EdgeInsets.zero,
                    child: ListTile(
                      leading: AppAvatar(avatarId: m.profileImage, radius: 18),
                      title: Text(m.name, style: TextStyle(fontWeight: m.uid == user.uid ? FontWeight.bold : FontWeight.normal)),
                      subtitle: Text(m.email, style: const TextStyle(fontSize: 11)),
                      trailing: isMemCaptain
                          ? Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: EsportsTheme.secondary.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(4),
                                border: Border.all(color: EsportsTheme.secondary),
                              ),
                              child: const Text('CAPTAIN', style: TextStyle(color: EsportsTheme.secondary, fontSize: 8, fontWeight: FontWeight.bold)),
                            )
                          : (isCaptain
                              ? PopupMenuButton<String>(
                                  icon: const Icon(Icons.more_vert, color: EsportsTheme.textSecondary),
                                  onSelected: (val) {
                                    if (val == 'kick') {
                                      _kickMember(m.uid, m.name);
                                    } else if (val == 'captain') {
                                      _promoteCaptain(m.uid, m.name);
                                    }
                                  },
                                  itemBuilder: (context) => [
                                    const PopupMenuItem(value: 'kick', child: Text('Kick from squad', style: TextStyle(color: Colors.redAccent))),
                                    const PopupMenuItem(value: 'captain', child: Text('Promote to Captain')),
                                  ],
                                )
                              : null),
                    ),
                  );
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 24),

          // Disband / Leave Button
          PremiumButton(
            text: isCaptain ? 'DISBAND & LEAVE SQUAD' : 'LEAVE SQUAD',
            icon: Icons.exit_to_app_rounded,
            gradientColors: const [
              Colors.redAccent,
              Color(0xFFB71C1C),
            ],
            onPressed: () => _confirmExit(isCaptain),
          ),
        ],
      ),
    );
  }

  void _kickMember(String uid, String name) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: EsportsTheme.surface,
        title: const Text('Remove Member?'),
        content: Text('Are you sure you want to kick "$name" from the squad?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('CANCEL')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () async {
              Navigator.pop(context);
              await ref.read(activeTeamProvider.notifier).removeMember(uid);
            },
            child: const Text('KICK'),
          )
        ],
      ),
    );
  }

  void _promoteCaptain(String uid, String name) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: EsportsTheme.surface,
        title: const Text('Transfer Captaincy?'),
        content: Text('Are you sure you want to promote "$name" to Squad Captain? You will lose Captain controls.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('CANCEL')),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await ref.read(activeTeamProvider.notifier).transferCaptaincy(uid);
            },
            child: const Text('TRANSFER'),
          )
        ],
      ),
    );
  }

  void _confirmExit(bool isCaptain) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: EsportsTheme.surface,
        title: Text(isCaptain ? 'Disband Squad?' : 'Leave Squad?'),
        content: Text(
          isCaptain
              ? 'Warning: You are the squad captain. Leaving will automatically promote another member or disband the squad permanently if you are the last remaining member.'
              : 'Are you sure you want to leave this squad?',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('CANCEL')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () async {
              Navigator.pop(context);
              await ref.read(activeTeamProvider.notifier).leaveTeam();
            },
            child: const Text('CONFIRM'),
          )
        ],
      ),
    );
  }

  Widget _buildSummaryItem(String label, String value, {bool copyable = false}) {
    return Column(
      children: [
        Text(label, style: const TextStyle(fontSize: 9, color: EsportsTheme.textMuted, fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(value, style: GoogleFonts.outfit(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white)),
            if (copyable) ...[
              const SizedBox(width: 6),
              GestureDetector(
                onTap: () {
                  Clipboard.setData(ClipboardData(text: value));
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$label copied to clipboard!'), backgroundColor: EsportsTheme.secondary));
                },
                child: const Icon(Icons.copy_rounded, size: 14, color: EsportsTheme.primary),
              )
            ]
          ],
        )
      ],
    );
  }
}
