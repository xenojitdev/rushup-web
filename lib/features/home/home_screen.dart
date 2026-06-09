import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../core/theme/theme.dart';
import '../../core/state/app_state.dart';
import '../../core/models/models.dart';
import '../../core/widgets/responsive_layout.dart';
import '../../core/widgets/app_avatar.dart';
import '../../core/widgets/premium_widgets.dart';
import '../../core/widgets/maintenance_screen.dart';

// Import sibling features
import '../matches/match_screens.dart';
import '../wallet/wallet_screens.dart';
import '../teams/team_screens.dart';
import '../profile/profile_support.dart';
import '../admin/admin_dashboard.dart';

final navigationIndexProvider = StateProvider<int>((ref) => 0);

class MainDashboard extends ConsumerWidget {
  const MainDashboard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedIndex = ref.watch(navigationIndexProvider);
    final user = ref.watch(authStateProvider);
    final settingsAsync = ref.watch(settingsProvider);

    if (user == null) {
      return const Scaffold(
        backgroundColor: EsportsTheme.background,
        body: Center(
          child: CircularProgressIndicator(color: EsportsTheme.primary),
        ),
      );
    }

    // 1. Check Maintenance Mode (Redirect non-admins)
    final settings = settingsAsync.value;
    if (settings != null && settings.maintenanceMode && user.role != UserRole.admin) {
      return const MaintenanceScreen();
    }

    final List<Widget> screens = [
      const HomeScreen(),
      const MatchesScreen(),
      const WalletScreen(),
      const TeamScreen(),
      const ProfileScreen(),
    ];

    final navigationItems = [
      const NavigationItem(icon: Icons.home_filled, label: 'Home'),
      const NavigationItem(icon: Icons.emoji_events_outlined, label: 'Tournaments'),
      const NavigationItem(icon: Icons.account_balance_wallet_outlined, label: 'Wallet'),
      const NavigationItem(icon: Icons.groups_outlined, label: 'Team'),
      const NavigationItem(icon: Icons.person_outline, label: 'Profile'),
    ];

    return ResponsiveLayout(
      currentIndex: selectedIndex,
      onTabSelected: (index) => ref.read(navigationIndexProvider.notifier).state = index,
      items: navigationItems,
      body: IndexedStack(
        index: selectedIndex,
        children: screens,
      ),
    );
  }
}

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final PageController _bannerController = PageController();
  int _bannerIndex = 0;
  Timer? _bannerTimer;
  List<Map<String, dynamic>> _defaultBanners = [
    {
      'imageUrl': 'https://images.unsplash.com/photo-1542751371-adc38448a05e?q=80&w=600',
      'title': 'RUSHUP MEGA LEAGUE',
      'description': 'Register today to claim your share of the mega pool!',
    },
    {
      'imageUrl': 'https://images.unsplash.com/photo-1553481187-be93c21490a9?q=80&w=600',
      'title': 'CLAN CLASH SEASON 4',
      'description': 'Bring your squad and conquer the battlefields.',
    }
  ];

  @override
  void initState() {
    super.initState();
    _startBannerTimer();
  }

  void _startBannerTimer() {
    _bannerTimer = Timer.periodic(const Duration(seconds: 5), (timer) {
      if (!mounted) return;
      final pageCount = _defaultBanners.length;
      if (pageCount > 0) {
        final nextPage = (_bannerIndex + 1) % pageCount;
        setState(() => _bannerIndex = nextPage);
        if (_bannerController.hasClients) {
          _bannerController.animateToPage(
            nextPage,
            duration: const Duration(milliseconds: 600),
            curve: Curves.easeInOut,
          );
        }
      }
    });
  }

  @override
  void dispose() {
    _bannerTimer?.cancel();
    _bannerController.dispose();
    super.dispose();
  }

  void _showNotificationDrawer(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: EsportsTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Consumer(
          builder: (context, ref, child) {
            final notifsAsync = ref.watch(notificationsListProvider);

            return Container(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'NOTIFICATIONS',
                        style: GoogleFonts.outfit(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.2,
                          color: Colors.white,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: EsportsTheme.textSecondary),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                  const Divider(),
                  Expanded(
                    child: notifsAsync.when(
                      data: (notifications) {
                        if (notifications.isEmpty) {
                          return const Center(
                            child: Text(
                              'No notifications yet.',
                              style: TextStyle(color: EsportsTheme.textMuted),
                            ),
                          );
                        }
                        return ListView.builder(
                          itemCount: notifications.length,
                          itemBuilder: (context, index) {
                            final notif = notifications[index];
                            IconData notifIcon = Icons.notifications_none;
                            Color iconColor = EsportsTheme.textSecondary;
                            if (notif.type == 'match') {
                              notifIcon = Icons.sports_esports_outlined;
                              iconColor = EsportsTheme.primary;
                            } else if (notif.type == 'wallet') {
                              notifIcon = Icons.account_balance_wallet_outlined;
                              iconColor = EsportsTheme.secondary;
                            }

                            return PremiumCard(
                              margin: const EdgeInsets.only(bottom: 10),
                              padding: EdgeInsets.zero,
                              backgroundColor: EsportsTheme.surfaceDark,
                              child: ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: iconColor.withValues(alpha: 0.1),
                                  child: Icon(notifIcon, color: iconColor, size: 20),
                                ),
                                title: Text(
                                  notif.title,
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.white),
                                ),
                                subtitle: Text(
                                  notif.body,
                                  style: const TextStyle(fontSize: 11, color: EsportsTheme.textSecondary, height: 1.4),
                                ),
                              ),
                            );
                          },
                        );
                      },
                      loading: () => Column(
                        children: const [
                          SkeletonLoader(width: double.infinity, height: 60, borderRadius: 12),
                          SizedBox(height: 10),
                          SkeletonLoader(width: double.infinity, height: 60, borderRadius: 12),
                        ],
                      ),
                      error: (e, s) => Center(child: Text('Error loading inbox: $e', style: const TextStyle(color: Colors.red))),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authStateProvider);
    final statsAsync = ref.watch(statsProvider);
    final tournamentsAsync = ref.watch(tournamentsListProvider);
    final unreadCountAsync = ref.watch(unreadNotificationsCountProvider);

    if (user == null) return const SizedBox();

    return Scaffold(
      appBar: AppBar(
        centerTitle: false,
        titleSpacing: 16.0,
        title: Image.asset(
          'assets/rushup_logo.png',
          height: 32,
          fit: BoxFit.contain,
          errorBuilder: (context, error, stackTrace) => RichText(
            text: TextSpan(
              text: 'RUSH',
              style: GoogleFonts.outfit(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: Colors.white,
                letterSpacing: 1.5,
              ),
              children: const [
                TextSpan(
                  text: 'UP',
                  style: TextStyle(color: EsportsTheme.primary),
                ),
              ],
            ),
          ),
        ),
        actions: [
          // Admin shortcut
          if (user.role == UserRole.admin)
            Padding(
              padding: const EdgeInsets.only(right: 4.0),
              child: IconButton(
                icon: const Icon(Icons.admin_panel_settings_rounded, color: EsportsTheme.secondary, size: 24),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const AdminDashboardScreen()),
                  );
                },
              ),
            ),

          // Notifications Bell
          Stack(
            children: [
              IconButton(
                icon: const Icon(Icons.notifications_none_rounded, color: Colors.white, size: 26),
                onPressed: () => _showNotificationDrawer(context),
              ),
              unreadCountAsync.when(
                data: (count) {
                  if (count == 0) return const SizedBox();
                  return Positioned(
                    right: 6,
                    top: 6,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: Colors.redAccent,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '$count',
                        style: const TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold),
                      ),
                    ),
                  );
                },
                loading: () => const SizedBox(),
                error: (e, s) => const SizedBox(),
              ),
            ],
          ),

          // User Profile
          Padding(
            padding: const EdgeInsets.only(right: 16.0, left: 8.0),
            child: GestureDetector(
              onTap: () => ref.read(navigationIndexProvider.notifier).state = 4,
              child: AppAvatar(avatarId: user.profileImage, radius: 18),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(tournamentsListProvider);
          ref.invalidate(statsProvider);
          await ref.read(authStateProvider.notifier).refreshProfile();
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. Banner Slider (Firebase Controlled or default fallback)
              Container(
                height: 180,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: EsportsTheme.border, width: 1.5),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: PageView.builder(
                    controller: _bannerController,
                    onPageChanged: (idx) => setState(() => _bannerIndex = idx),
                    itemCount: _defaultBanners.length,
                    itemBuilder: (context, index) {
                      final banner = _defaultBanners[index];
                      return Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.network(
                            banner['imageUrl'],
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) => Container(
                              color: EsportsTheme.surface,
                              child: const Icon(Icons.broken_image, color: EsportsTheme.textMuted),
                            ),
                          ),
                          Container(
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                colors: [Colors.black87, Colors.transparent],
                                begin: Alignment.bottomCenter,
                                end: Alignment.center,
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(20.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                Text(
                                  banner['title'],
                                  style: GoogleFonts.outfit(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w900,
                                    color: Colors.white,
                                    letterSpacing: 1.5,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  banner['description'],
                                  style: const TextStyle(color: EsportsTheme.textSecondary, fontSize: 12),
                                ),
                              ],
                            ),
                          )
                        ],
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Quick Balance Overview
              PremiumCard(
                margin: EdgeInsets.zero,
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'WALLET COINS BALANCE',
                          style: TextStyle(color: EsportsTheme.textMuted, fontSize: 11, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            const Icon(Icons.stars_rounded, color: EsportsTheme.secondary, size: 24),
                            const SizedBox(width: 6),
                            Text(
                              '${user.walletCoins} Coins',
                              style: GoogleFonts.outfit(
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    SizedBox(
                      width: 130,
                      child: PremiumButton(
                        text: 'DEPOSIT',
                        icon: Icons.add_rounded,
                        height: 44,
                        gradientColors: const [EsportsTheme.secondary, Color(0xFFD97706)],
                        onPressed: () => ref.read(navigationIndexProvider.notifier).state = 2,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // 2. Statistics Aggregate section
              Text(
                'PLATFORM STATUS',
                style: GoogleFonts.outfit(fontSize: 14, fontWeight: FontWeight.w800, letterSpacing: 1.2),
              ),
              const SizedBox(height: 12),
              statsAsync.when(
                data: (stats) => Row(
                  children: [
                    _buildStatCard('LIVE ARENAS', '${stats.liveTournamentsCount}', Icons.sports_esports_outlined, EsportsTheme.primary),
                    const SizedBox(width: 12),
                    _buildStatCard('CLANS / TEAMS', '${stats.totalTeamsCount}', Icons.shield_outlined, EsportsTheme.secondary),
                    const SizedBox(width: 12),
                    _buildStatCard('TOTAL POOL', '₹${stats.totalPrizePool}', Icons.military_tech_outlined, Colors.white),
                  ],
                ),
                loading: () => Row(
                  children: const [
                    Expanded(child: SkeletonLoader(width: double.infinity, height: 80, borderRadius: 12)),
                    SizedBox(width: 12),
                    Expanded(child: SkeletonLoader(width: double.infinity, height: 80, borderRadius: 12)),
                    SizedBox(width: 12),
                    Expanded(child: SkeletonLoader(width: double.infinity, height: 80, borderRadius: 12)),
                  ],
                ),
                error: (e, s) => Text('Error loading stats: $e', style: const TextStyle(color: Colors.red)),
              ),
              const SizedBox(height: 28),

              // 3. Live & Upcoming tournaments section
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'LIVE & UPCOMING ARENAS',
                    style: GoogleFonts.outfit(fontSize: 14, fontWeight: FontWeight.w800, letterSpacing: 1.2),
                  ),
                  const Icon(Icons.sensors, color: Colors.redAccent, size: 18),
                ],
              ),
              const SizedBox(height: 12),
              tournamentsAsync.when(
                data: (matches) {
                  final activeMatches = matches.where((m) => m.status == TournamentStatus.live || m.status == TournamentStatus.upcoming).toList();
                  if (activeMatches.isEmpty) {
                    return Container(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: EsportsTheme.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: EsportsTheme.border),
                      ),
                      child: const Text('No arenas live or upcoming right now.', style: TextStyle(color: EsportsTheme.textMuted, fontSize: 13)),
                    );
                  }
                  return Column(
                    children: activeMatches.map((match) => _buildTournamentRowCard(context, match)).toList(),
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator(color: EsportsTheme.primary)),
                error: (e, s) => const SizedBox(),
              ),
              const SizedBox(height: 28),

              // 4. Upcoming Tournaments
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'UPCOMING ARENAS',
                    style: GoogleFonts.outfit(fontSize: 14, fontWeight: FontWeight.w800, letterSpacing: 1.2),
                  ),
                  TextButton(
                    onPressed: () => ref.read(navigationIndexProvider.notifier).state = 1,
                    child: const Text('VIEW ALL', style: TextStyle(color: EsportsTheme.secondary, fontSize: 12)),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              tournamentsAsync.when(
                data: (matches) {
                  final upcoming = matches.where((m) => m.status == TournamentStatus.upcoming).take(3).toList();
                  if (upcoming.isEmpty) {
                    return Container(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: EsportsTheme.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: EsportsTheme.border),
                      ),
                      child: const Text('No upcoming tournaments.', style: TextStyle(color: EsportsTheme.textMuted, fontSize: 13)),
                    );
                  }
                  return Column(
                    children: upcoming.map((match) => _buildTournamentRowCard(context, match)).toList(),
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator(color: EsportsTheme.primary)),
                error: (e, s) => const SizedBox(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatCard(String title, String val, IconData icon, Color accentColor) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: EsportsTheme.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: EsportsTheme.border, width: 1.5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: accentColor, size: 20),
            const SizedBox(height: 8),
            Text(val, style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
            const SizedBox(height: 2),
            Text(title, style: const TextStyle(fontSize: 9, color: EsportsTheme.textSecondary, letterSpacing: 0.5)),
          ],
        ),
      ),
    );
  }

  Widget _buildTournamentRowCard(BuildContext context, MatchModel match) {
    final registrationClosed = DateTime.now().isAfter(match.registrationDeadline);
    final statusColor = match.status == TournamentStatus.live
        ? Colors.redAccent
        : (registrationClosed ? Colors.amber : EsportsTheme.secondary);

    return PremiumCard(
      margin: const EdgeInsets.only(bottom: 12),
      padding: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => TournamentDetailsScreen(tournamentId: match.id)),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(14.0),
          child: Row(
            children: [
              // Mode Emblem
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: EsportsTheme.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: EsportsTheme.primary.withValues(alpha: 0.3)),
                ),
                child: Icon(
                  match.tournamentType == 'public_slot' ? Icons.person_outline : Icons.groups_outlined,
                  color: EsportsTheme.primary,
                  size: 24,
                ),
              ),
              const SizedBox(width: 14),

              // Title and details
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      match.title,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.white),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${match.mode.displayName} • ${match.map}',
                      style: const TextStyle(color: EsportsTheme.textSecondary, fontSize: 11),
                    ),
                    const SizedBox(height: 6),
                    // Progress Bar Slots
                    Row(
                      children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: match.totalSlots > 0 ? (match.filledSlots / match.totalSlots) : 0,
                              backgroundColor: EsportsTheme.surfaceDark,
                              color: EsportsTheme.secondary,
                              minHeight: 5,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${match.filledSlots}/${match.totalSlots}',
                          style: const TextStyle(color: EsportsTheme.textMuted, fontSize: 10),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),

              // Join details & Action
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    match.entryFee == 0 ? 'FREE' : '₹${match.entryFee}',
                    style: GoogleFonts.outfit(
                      fontWeight: FontWeight.w900,
                      color: EsportsTheme.secondary,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: statusColor.withValues(alpha: 0.5)),
                    ),
                    child: Text(
                      match.status.name.toUpperCase(),
                      style: TextStyle(color: statusColor, fontSize: 8, fontWeight: FontWeight.bold),
                    ),
                  ),
                  if (match.status == TournamentStatus.upcoming) ...[
                    const SizedBox(height: 6),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.timer_outlined, color: EsportsTheme.secondary, size: 12),
                        const SizedBox(width: 4),
                        CountdownWidget(
                          targetTime: match.matchTime,
                          style: GoogleFonts.outfit(color: EsportsTheme.secondary, fontSize: 10, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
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
