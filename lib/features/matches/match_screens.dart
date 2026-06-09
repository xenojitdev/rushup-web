import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/theme/theme.dart';
import '../../core/state/app_state.dart';
import '../../core/models/models.dart';
import '../../core/widgets/premium_widgets.dart';

class MatchesScreen extends ConsumerStatefulWidget {
  const MatchesScreen({super.key});

  @override
  ConsumerState<MatchesScreen> createState() => _MatchesScreenState();
}

class _MatchesScreenState extends ConsumerState<MatchesScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  MatchMode _selectedMode = MatchMode.loneWolf;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _watchMatch(BuildContext context, String? videoUrl) async {
    if (videoUrl == null || videoUrl.isEmpty) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          backgroundColor: EsportsTheme.surface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: EsportsTheme.border)),
          title: Text('VIDEO NOT AVAILABLE', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: Colors.white)),
          content: const Text('This match recording has not been uploaded yet or is unavailable.', style: TextStyle(color: EsportsTheme.textSecondary)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK', style: TextStyle(color: EsportsTheme.secondary)),
            ),
          ],
        ),
      );
    } else {
      final uri = Uri.parse(videoUrl);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open video URL.'), backgroundColor: Colors.redAccent),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final tournamentsAsync = ref.watch(tournamentsListProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('BATTLE ARENA'),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: EsportsTheme.secondary,
          labelColor: EsportsTheme.secondary,
          unselectedLabelColor: EsportsTheme.textSecondary,
          labelStyle: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 13, letterSpacing: 1),
          tabs: const [
            Tab(text: 'UPCOMING'),
            Tab(text: 'ONGOING'),
            Tab(text: 'RESULTS'),
          ],
        ),
      ),
      body: Column(
        children: [
          _buildModeFilterChips(),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                // 1. Upcoming Tab
                tournamentsAsync.when(
                  data: (tournaments) {
                    final filtered = tournaments
                        .where((t) => t.mode == _selectedMode && t.status == TournamentStatus.upcoming)
                        .toList();
                    return _buildTournamentList(filtered, 0);
                  },
                  loading: () => const Center(child: CircularProgressIndicator(color: EsportsTheme.primary)),
                  error: (e, s) => Center(child: Text('Error: $e')),
                ),

                // 2. Ongoing Tab
                tournamentsAsync.when(
                  data: (tournaments) {
                    final filtered = tournaments
                        .where((t) => t.mode == _selectedMode && t.status == TournamentStatus.live)
                        .toList();
                    return _buildTournamentList(filtered, 1);
                  },
                  loading: () => const Center(child: CircularProgressIndicator(color: EsportsTheme.primary)),
                  error: (e, s) => Center(child: Text('Error: $e')),
                ),

                // 3. Results Tab
                tournamentsAsync.when(
                  data: (tournaments) {
                    final filtered = tournaments
                        .where((t) => t.mode == _selectedMode && t.status == TournamentStatus.completed)
                        .toList();
                    return _buildTournamentList(filtered, 2);
                  },
                  loading: () => const Center(child: CircularProgressIndicator(color: EsportsTheme.primary)),
                  error: (e, s) => Center(child: Text('Error: $e')),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModeFilterChips() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      color: EsportsTheme.surfaceDark,
      child: Row(
        children: MatchMode.values.map((mode) {
          final isSelected = _selectedMode == mode;
          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4.0),
              child: ChoiceChip(
                label: Text(
                  mode.displayName.toUpperCase(),
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: isSelected ? EsportsTheme.background : EsportsTheme.textPrimary,
                  ),
                ),
                selected: isSelected,
                selectedColor: EsportsTheme.secondary,
                backgroundColor: EsportsTheme.surface,
                onSelected: (val) {
                  if (val) setState(() => _selectedMode = mode);
                },
                showCheckmark: false,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildTournamentList(List<MatchModel> list, int tabIndex) {
    if (list.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.sports_esports_outlined, color: EsportsTheme.textMuted, size: 48),
            const SizedBox(height: 12),
            Text('No active matches found.', style: TextStyle(color: EsportsTheme.textSecondary, fontFamily: GoogleFonts.outfit().fontFamily)),
          ],
        ),
      );
    }

    final currentUser = ref.watch(authStateProvider);

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: list.length,
      itemBuilder: (context, index) {
        final match = list[index];
        final registrationClosed = DateTime.now().isAfter(match.registrationDeadline);
        final statusColor = match.status == TournamentStatus.live
            ? Colors.redAccent
            : (registrationClosed ? Colors.amber : EsportsTheme.secondary);

        final hasJoined = currentUser != null && match.joinedUserIds.contains(currentUser.uid);

        return PremiumCard(
          margin: const EdgeInsets.only(bottom: 16),
          padding: EdgeInsets.zero,
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => TournamentDetailsScreen(tournamentId: match.id)),
              );
            },
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: statusColor.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: statusColor.withValues(alpha: 0.5)),
                            ),
                            child: Text(
                              match.status == TournamentStatus.live
                                  ? 'ONGOING'
                                  : (match.status == TournamentStatus.completed ? 'COMPLETED' : 'UPCOMING'),
                              style: TextStyle(color: statusColor, fontSize: 8, fontWeight: FontWeight.bold),
                            ),
                          ),
                          Text(
                            'Time: ${match.matchTime.day}/${match.matchTime.month} at ${match.matchTime.hour.toString().padLeft(2, '0')}:${match.matchTime.minute.toString().padLeft(2, '0')}',
                            style: const TextStyle(fontSize: 11, color: EsportsTheme.textSecondary),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        match.title,
                        style: GoogleFonts.outfit(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Map: ${match.map} • Type: ${match.tournamentType == 'public_slot' ? 'Solo Slots' : 'Clan vs Clan'}',
                        style: const TextStyle(color: EsportsTheme.textSecondary, fontSize: 12),
                      ),
                      
                      // Countdown for Upcoming Tab
                      if (tabIndex == 0) ...[
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            const Icon(Icons.timer_outlined, color: EsportsTheme.secondary, size: 14),
                            const SizedBox(width: 6),
                            const Text('Starts in: ', style: TextStyle(color: EsportsTheme.textSecondary, fontSize: 12)),
                            CountdownWidget(
                              targetTime: match.matchTime,
                              style: GoogleFonts.outfit(color: EsportsTheme.secondary, fontWeight: FontWeight.bold, fontSize: 13),
                            ),
                          ],
                        ),
                      ],

                      // Live message for Ongoing Tab
                      if (tabIndex == 1) ...[
                        const SizedBox(height: 12),
                        Row(
                          children: const [
                            Icon(Icons.sensors, color: Colors.redAccent, size: 14),
                            SizedBox(width: 6),
                            Text(
                              'MATCH IS LIVE',
                              style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold, fontSize: 12),
                            ),
                            Text(
                              ' - Result will be uploaded soon.',
                              style: TextStyle(color: EsportsTheme.textSecondary, fontSize: 12),
                            ),
                          ],
                        ),
                      ],

                      // Results info for Results Tab
                      if (tabIndex == 2 && match.rankings != null && match.rankings!.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: EsportsTheme.surfaceDark,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: EsportsTheme.border),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '🏆 WINNER: ${match.rankings!.first.userName}',
                                style: GoogleFonts.outfit(color: EsportsTheme.secondary, fontWeight: FontWeight.bold, fontSize: 13),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Winner Kills: ${match.rankings!.first.kills} • Coins Won: ${match.rankings!.first.prizeCoins}',
                                style: const TextStyle(color: EsportsTheme.textSecondary, fontSize: 11),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                Container(
                  color: EsportsTheme.surfaceDark,
                  padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildStatRow('BOOYAH REWARD', '₹${match.booyah}', Icons.military_tech, EsportsTheme.secondary),
                      Container(width: 1.5, height: 24, color: EsportsTheme.border),
                      _buildStatRow('ENTRY FEE', match.entryFee == 0 ? 'FREE' : '${match.entryFee} Coins', Icons.stars, EsportsTheme.primary),
                    ],
                  ),
                ),
                
                // Action Buttons Footer
                Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Row(
                    children: [
                      if (tabIndex == 0) ...[
                        Expanded(
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: EsportsTheme.secondary),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (context) => TournamentDetailsScreen(tournamentId: match.id)),
                              );
                            },
                            child: const Text('MATCH DETAILS', style: TextStyle(color: EsportsTheme.secondary, fontSize: 11, fontWeight: FontWeight.bold)),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: hasJoined ? EsportsTheme.surfaceLight : EsportsTheme.secondary,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                            onPressed: hasJoined
                                ? null
                                : () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(builder: (context) => TournamentDetailsScreen(tournamentId: match.id)),
                                    );
                                  },
                            child: Text(
                              hasJoined ? 'JOINED' : 'JOIN MATCH',
                              style: TextStyle(
                                color: hasJoined ? EsportsTheme.textSecondary : EsportsTheme.background,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ] else if (tabIndex == 1) ...[
                        Expanded(
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: EsportsTheme.secondary,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (context) => TournamentDetailsScreen(tournamentId: match.id)),
                              );
                            },
                            child: const Text('MATCH DETAILS', style: TextStyle(color: EsportsTheme.background, fontSize: 11, fontWeight: FontWeight.bold)),
                          ),
                        ),
                      ] else if (tabIndex == 2) ...[
                        Expanded(
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: EsportsTheme.primary),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                            onPressed: () => _watchMatch(context, match.videoUrl),
                            child: const Text('WATCH MATCH', style: TextStyle(color: EsportsTheme.primary, fontSize: 11, fontWeight: FontWeight.bold)),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: EsportsTheme.secondary,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (context) => ResultDetailsScreen(match: match)),
                              );
                            },
                            child: const Text('VIEW RESULTS', style: TextStyle(color: EsportsTheme.background, fontSize: 11, fontWeight: FontWeight.bold)),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildStatRow(String label, String value, IconData icon, Color color) {
    return Row(
      children: [
        Icon(icon, color: color, size: 18),
        const SizedBox(width: 6),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontSize: 8, color: EsportsTheme.textMuted, fontWeight: FontWeight.bold)),
            Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.white)),
          ],
        )
      ],
    );
  }
}

class ResultDetailsScreen extends StatelessWidget {
  final MatchModel match;
  const ResultDetailsScreen({super.key, required this.match});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('${match.title} - RESULTS'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Title Card
            PremiumCard(
              child: Column(
                children: [
                  Text(match.title, style: GoogleFonts.outfit(fontSize: 20, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  Text('${match.mode.displayName} • ${match.map}', style: const TextStyle(color: EsportsTheme.textSecondary, fontSize: 13)),
                  const SizedBox(height: 6),
                  Text('Prize Pool: ₹${match.prizePool} Coins • Entry Fee: ${match.entryFee} Coins', style: const TextStyle(color: EsportsTheme.secondary, fontSize: 13, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Text('FINAL STANDINGS', style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
            const SizedBox(height: 12),
            if (match.rankings == null || match.rankings!.isEmpty)
              const Center(child: Text('No results recorded for this match.', style: TextStyle(color: EsportsTheme.textMuted)))
            else
              ...match.rankings!.map((rank) {
                final isWinner = rank.rank == 1;
                return PremiumCard(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: isWinner ? EsportsTheme.secondary : EsportsTheme.surfaceDark,
                        foregroundColor: isWinner ? EsportsTheme.background : Colors.white,
                        child: Text('#${rank.rank}', style: const TextStyle(fontWeight: FontWeight.bold)),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              rank.userName,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.white),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Kills: ${rank.kills}',
                              style: const TextStyle(color: EsportsTheme.textSecondary, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '+${rank.prizeCoins} Coins',
                        style: GoogleFonts.outfit(fontWeight: FontWeight.w900, color: EsportsTheme.secondary, fontSize: 16),
                      ),
                    ],
                  ),
                );
              }).toList(),
          ],
        ),
      ),
    );
  }
}

class TournamentDetailsScreen extends ConsumerStatefulWidget {
  final String tournamentId;
  const TournamentDetailsScreen({super.key, required this.tournamentId});

  @override
  ConsumerState<TournamentDetailsScreen> createState() => _TournamentDetailsScreenState();
}

class _TournamentDetailsScreenState extends ConsumerState<TournamentDetailsScreen> {
  bool _isProcessing = false;
  String? _teamDropdownValue;
  Timer? _countdownTimer;
  Duration _timeUntilReveal = Duration.zero;

  @override
  void initState() {
    super.initState();
    _startCountdown();
  }

  void _startCountdown() {
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      final matchDetails = ref.read(tournamentDetailsProvider(widget.tournamentId)).value;
      if (matchDetails == null) return;

      final revealTime = matchDetails.matchTime.subtract(const Duration(minutes: 10));
      final difference = revealTime.difference(DateTime.now());

      if (mounted) {
        setState(() {
          _timeUntilReveal = difference;
        });
      }
    });
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  String _formatDate(DateTime dt) {
    final months = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
    return '${dt.day.toString().padLeft(2, '0')} ${months[dt.month - 1]} ${dt.year}';
  }

  String _formatTime(DateTime dt) {
    final hr = dt.hour > 12 ? dt.hour - 12 : (dt.hour == 0 ? 12 : dt.hour);
    final ampm = dt.hour >= 12 ? 'PM' : 'AM';
    return '${hr.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')} $ampm';
  }

  Future<void> _handleJoin(MatchModel match, UserModel user) async {
    setState(() => _isProcessing = true);

    String? error;
    if (match.tournamentType == 'public_slot') {
      error = await WalletController.joinTournament(
        tournamentId: match.id,
        user: user,
        ref: ref,
      );
    } else {
      // Team Join
      if (_teamDropdownValue == null) {
        error = 'Please select a team to join.';
      } else {
        error = await WalletController.joinTournament(
          tournamentId: match.id,
          user: user,
          ref: ref,
          selectedTeamId: _teamDropdownValue,
        );
      }
    }

    if (!mounted) return;
    setState(() => _isProcessing = false);

    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error), backgroundColor: Colors.redAccent),
      );
    } else {
      _showSuccessDialog();
    }
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: EsportsTheme.surface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: EsportsTheme.secondary)),
          title: const Center(child: Icon(Icons.verified_user_rounded, color: EsportsTheme.secondary, size: 48)),
          content: const Text(
            'REGISTRATION VERIFIED!\n\nYour slot in the tournament lobby is successfully locked. Review the room credentials in the detail card 10 minutes prior to kickoff.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white, fontSize: 13, height: 1.4),
          ),
          actions: [
            Center(
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  ref.invalidate(myJoinedMatchesProvider);
                  ref.invalidate(tournamentsListProvider);
                },
                child: const Text('UNDERSTOOD'),
              ),
            )
          ],
        );
      },
    );
  }

  Widget _buildCredentialRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text('$label:', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white70)),
        Row(
          children: [
            Text(value, style: const TextStyle(fontWeight: FontWeight.bold, color: EsportsTheme.secondary)),
            IconButton(
              icon: const Icon(Icons.copy_rounded, size: 18, color: EsportsTheme.textSecondary),
              onPressed: () {
                Clipboard.setData(ClipboardData(text: value));
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$label copied!')));
              },
            )
          ],
        )
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authStateProvider);
    final detailsAsync = ref.watch(tournamentDetailsProvider(widget.tournamentId));
    final activeTeam = ref.watch(activeTeamProvider);

    if (user == null) return const SizedBox();

    return Scaffold(
      appBar: AppBar(
        title: const Text('TOURNAMENT LOBBY'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: detailsAsync.when(
        data: (match) {
          if (match == null) {
            return const Center(child: Text('Tournament details not found.'));
          }

          final hasJoined = match.joinedUserIds.contains(user.uid);
          final showCredentials = hasJoined && match.roomId != null && match.roomId!.isNotEmpty;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. Large Highlighted Match Start Time Card
                PremiumCard(
                  backgroundColor: EsportsTheme.primary.withValues(alpha: 0.15),
                  border: Border.all(color: EsportsTheme.primary, width: 1.5),
                  margin: const EdgeInsets.only(bottom: 20),
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    children: [
                      const Icon(Icons.alarm_on_rounded, color: EsportsTheme.primary, size: 36),
                      const SizedBox(height: 10),
                      const Text(
                        'MATCH STARTS AT',
                        style: TextStyle(color: EsportsTheme.textMuted, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 2),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _formatDate(match.matchTime),
                        style: GoogleFonts.outfit(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _formatTime(match.matchTime),
                        style: GoogleFonts.outfit(fontSize: 28, fontWeight: FontWeight.w900, color: EsportsTheme.primary, letterSpacing: 1),
                      ),
                    ],
                  ),
                ),

                // 2. Highlighted Room Available Status Card (if revealed)
                if (showCredentials && !match.isCompleted) ...[
                  PremiumCard(
                    backgroundColor: EsportsTheme.secondary.withValues(alpha: 0.15),
                    border: Border.all(color: EsportsTheme.secondary, width: 1.5),
                    margin: const EdgeInsets.only(bottom: 20),
                    padding: const EdgeInsets.all(20.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: const [
                            Icon(Icons.check_circle_outline_rounded, color: EsportsTheme.secondary, size: 24),
                            SizedBox(width: 8),
                            Text(
                              'ROOM AVAILABLE NOW',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: EsportsTheme.secondary, letterSpacing: 1.2),
                            ),
                          ],
                        ),
                        const Divider(height: 24, color: Colors.white24),
                        _buildCredentialRow('Room ID', match.roomId!),
                        const SizedBox(height: 6),
                        _buildCredentialRow('Password', match.roomPassword!),
                        const SizedBox(height: 16),
                        Center(
                          child: Text(
                            'Match Starts At: ${_formatTime(match.matchTime)}',
                            style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: Colors.white70, fontSize: 14),
                          ),
                        ),
                        const SizedBox(height: 8),
                        if (DateTime.now().isBefore(match.matchTime)) ...[
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Text('Match Starts In: ', style: TextStyle(color: EsportsTheme.textSecondary, fontSize: 12)),
                              CountdownWidget(
                                targetTime: match.matchTime,
                                style: GoogleFonts.outfit(color: EsportsTheme.secondary, fontWeight: FontWeight.bold, fontSize: 13),
                              ),
                            ],
                          ),
                        ] else ...[
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: const [
                              Icon(Icons.circle, color: Colors.redAccent, size: 8),
                              SizedBox(width: 6),
                              Text(
                                'MATCH IS LIVE',
                                style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold),
                              ),
                              Text(
                                ' - Result will be uploaded soon.',
                                style: TextStyle(color: EsportsTheme.textSecondary, fontSize: 12),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ] else if (hasJoined && !match.isCompleted) ...[
                  // Locked Room reveal countdown
                  PremiumCard(
                    backgroundColor: EsportsTheme.surfaceDark,
                    margin: const EdgeInsets.only(bottom: 20),
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      children: [
                        const Icon(Icons.lock_clock_outlined, color: EsportsTheme.primary, size: 36),
                        const SizedBox(height: 8),
                        Text(
                          'Room ID reveals in: ${_timeUntilReveal.isNegative ? "00:00" : "${_timeUntilReveal.inMinutes.toString().padLeft(2, '0')}:${(_timeUntilReveal.inSeconds % 60).toString().padLeft(2, '0')}"}',
                          style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: EsportsTheme.primary, fontSize: 16),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Room details are locked until 10 minutes prior to kickoff.',
                          style: TextStyle(color: EsportsTheme.textSecondary, fontSize: 11),
                          textAlign: TextAlign.center,
                        )
                      ],
                    ),
                  ),
                ],

                // 3. Ongoing Banner status (when not joined but live)
                if (!hasJoined && !match.isCompleted && DateTime.now().isAfter(match.matchTime)) ...[
                  Container(
                    margin: const EdgeInsets.only(bottom: 20),
                    padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                    decoration: BoxDecoration(
                      color: Colors.redAccent.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.redAccent.withValues(alpha: 0.5)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: const [
                        Icon(Icons.circle, color: Colors.redAccent, size: 8),
                        SizedBox(width: 6),
                        Text(
                          'MATCH IS LIVE',
                          style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold),
                        ),
                        Text(
                          ' - Result will be uploaded soon.',
                          style: TextStyle(color: EsportsTheme.textSecondary, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ],

                // Match details card
                PremiumCard(
                  margin: EdgeInsets.zero,
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(match.title, style: GoogleFonts.outfit(fontSize: 22, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 12),
                      _buildInfoRow('Lobby Type', match.tournamentType == 'public_slot' ? 'Solo Public Slot' : 'Clan Battle vs Team'),
                      _buildInfoRow('Game Mode', match.mode.displayName),
                      _buildInfoRow('Map Name', match.map),
                      _buildInfoRow('Lobby Entry Fee', match.entryFee == 0 ? 'Free' : '${match.entryFee} Coins'),
                      _buildInfoRow('Prize Pool Coins', '₹${match.prizePool} Coins'),
                      _buildInfoRow('Booyah Reward', '₹${match.booyah} Coins'),
                      _buildInfoRow('Per Kill Reward', '₹${match.perKill} Coins'),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Completed Rankings
                if (match.isCompleted) ...[
                  Text('STANDINGS & EARNINGS', style: GoogleFonts.outfit(fontSize: 14, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  match.rankings == null || match.rankings!.isEmpty
                      ? const PremiumCard(child: Text('No results compiled yet.', style: TextStyle(color: EsportsTheme.textMuted)))
                      : Column(
                          children: match.rankings!.map((r) {
                            return PremiumCard(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              margin: const EdgeInsets.only(bottom: 8),
                              child: ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: r.rank == 1 ? EsportsTheme.secondary : EsportsTheme.surfaceDark,
                                  foregroundColor: r.rank == 1 ? EsportsTheme.background : Colors.white,
                                  child: Text('#${r.rank}'),
                                ),
                                title: Text(r.userName),
                                subtitle: Text('Kills: ${r.kills}'),
                                trailing: Text('+${r.prizeCoins}c', style: const TextStyle(fontWeight: FontWeight.bold, color: EsportsTheme.secondary)),
                              ),
                            );
                          }).toList(),
                        ),
                  const SizedBox(height: 20),
                ],

                // Rules
                Text('LOBBY RULES', style: GoogleFonts.outfit(fontSize: 14, fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                Text(
                  match.rules.isNotEmpty ? match.rules : 'No custom rules posted. Standard Free Fire competitive rules apply.',
                  style: const TextStyle(color: EsportsTheme.textSecondary, fontSize: 13, height: 1.4),
                ),
                const SizedBox(height: 32),

                // Join button wrapper
                if (!match.isCompleted) ...[
                  if (hasJoined) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 18),
                      decoration: BoxDecoration(
                        color: EsportsTheme.secondary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: EsportsTheme.secondary),
                      ),
                      child: const Center(
                        child: Text('REGISTERED PARTICIPANT', style: TextStyle(fontWeight: FontWeight.bold, color: EsportsTheme.secondary)),
                      ),
                    )
                  ] else if (DateTime.now().isAfter(match.registrationDeadline)) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 18),
                      decoration: BoxDecoration(
                        color: Colors.redAccent.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.redAccent),
                      ),
                      child: const Center(
                        child: Text('REGISTRATION CLOSED', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.redAccent)),
                      ),
                    )
                  ] else ...[
                    // Team registration input fields
                    if (match.tournamentType == 'team_vs_team') ...[
                      if (activeTeam == null) ...[
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: EsportsTheme.primary.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: EsportsTheme.primary),
                          ),
                          child: const Text(
                            'You must create or join a team in the Team Tab before you can register for this Clan tournament.',
                            style: TextStyle(color: EsportsTheme.primary, fontSize: 13, fontWeight: FontWeight.bold),
                          ),
                        ),
                        const SizedBox(height: 16),
                      ] else if (activeTeam.captainUid != user.uid) ...[
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: EsportsTheme.primary.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: EsportsTheme.primary),
                          ),
                          child: const Text(
                            'Only the Team Captain can register the squad for this tournament.',
                            style: TextStyle(color: EsportsTheme.primary, fontSize: 13, fontWeight: FontWeight.bold),
                          ),
                        ),
                        const SizedBox(height: 16),
                      ] else ...[
                        Container(
                          decoration: BoxDecoration(
                            color: EsportsTheme.surfaceLight,
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: DropdownButtonFormField<String>(
                            value: _teamDropdownValue,
                            decoration: const InputDecoration(
                              labelText: 'SELECT REGISTERING SQUAD',
                              contentPadding: EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                            ),
                            dropdownColor: EsportsTheme.surface,
                            style: const TextStyle(color: Colors.white, fontSize: 15),
                            items: [
                              DropdownMenuItem(
                                value: activeTeam.id,
                                child: Text(activeTeam.name, style: const TextStyle(color: Colors.white)),
                              )
                            ],
                            onChanged: (val) => setState(() => _teamDropdownValue = val),
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                    ],

                    PremiumButton(
                      text: 'REGISTER LOBBY (₹${match.entryFee}c)',
                      isLoading: _isProcessing,
                      onPressed: (match.tournamentType == 'team_vs_team' && activeTeam?.captainUid != user.uid)
                          ? null
                          : () => _handleJoin(match, user),
                    ),
                  ],
                ],
              ],
            ),
          );
        },
        loading: () => const Center(child: SkeletonLoader(width: double.infinity, height: 400, borderRadius: 20)),
        error: (e, s) => Center(child: Text('Error: $e')),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: EsportsTheme.textSecondary, fontSize: 13)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
        ],
      ),
    );
  }
}

class CountdownWidget extends StatefulWidget {
  final DateTime targetTime;
  final TextStyle? style;
  const CountdownWidget({super.key, required this.targetTime, this.style});

  @override
  State<CountdownWidget> createState() => _CountdownWidgetState();
}

class _CountdownWidgetState extends State<CountdownWidget> {
  late Timer _timer;
  late Duration _remaining;

  @override
  void initState() {
    super.initState();
    _remaining = widget.targetTime.difference(DateTime.now());
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      setState(() {
        _remaining = widget.targetTime.difference(DateTime.now());
      });
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_remaining.isNegative) {
      return Text('STARTED', style: widget.style ?? const TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold));
    }
    final hours = _remaining.inHours.toString().padLeft(2, '0');
    final minutes = (_remaining.inMinutes % 60).toString().padLeft(2, '0');
    final seconds = (_remaining.inSeconds % 60).toString().padLeft(2, '0');
    return Text('${hours}h ${minutes}m ${seconds}s', style: widget.style);
  }
}
