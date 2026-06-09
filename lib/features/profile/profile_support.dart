import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/theme/theme.dart';
import '../../core/state/app_state.dart';
import '../../core/config/config.dart';
import '../../core/models/models.dart';
import '../../core/widgets/app_avatar.dart';
import '../../core/widgets/premium_widgets.dart';
import '../auth/auth_screens.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _nameController = TextEditingController();

  void _showEditProfileDialog(BuildContext context, String currentName, String currentAvatar) {
    _nameController.text = currentName;

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: EsportsTheme.surface,
          title: Text(
            'EDIT USERNAME',
            style: GoogleFonts.outfit(fontWeight: FontWeight.bold, letterSpacing: 1),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                PremiumTextField(
                  controller: _nameController,
                  labelText: 'Ingame Username',
                  prefixIcon: Icons.person_outline,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('CANCEL', style: TextStyle(color: EsportsTheme.textSecondary)),
            ),
            SizedBox(
              width: 100,
              height: 40,
              child: PremiumButton(
                text: 'SAVE',
                height: 40,
                onPressed: () {
                  ref.read(authStateProvider.notifier).updateProfile(
                    _nameController.text,
                    currentAvatar,
                  );
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Profile updated successfully!'),
                      backgroundColor: EsportsTheme.secondary,
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }

  void _showAvatarSelectionDialog(BuildContext context, UserModel user) {
    showDialog(
      context: context,
      builder: (context) {
        return Dialog(
          backgroundColor: EsportsTheme.surfaceDark,
          insetPadding: const EdgeInsets.all(16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'SELECT YOUR AVATAR',
                      style: GoogleFonts.outfit(
                        fontWeight: FontWeight.w900,
                        fontSize: 18,
                        letterSpacing: 1.5,
                        color: Colors.white,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.white),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, color: EsportsTheme.border),
              Expanded(
                child: GridView.builder(
                  padding: const EdgeInsets.all(16),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 4,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                  ),
                  itemCount: 8,
                  itemBuilder: (context, index) {
                    final avatarId = 'avatar (${index + 1})';
                    final isSelected = user.profileImage == avatarId;
                    return InkWell(
                      onTap: () {
                        ref.read(authStateProvider.notifier).updateProfile(user.name, avatarId);
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Avatar updated to Avatar ${index + 1}!'),
                            backgroundColor: EsportsTheme.secondary,
                            duration: const Duration(seconds: 2),
                          ),
                        );
                      },
                      child: Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isSelected ? EsportsTheme.primary : Colors.transparent,
                            width: 3,
                          ),
                        ),
                        child: ClipOval(
                          child: Image.asset(
                            'assets/avatar/$avatarId.webp',
                            fit: BoxFit.cover,
                            errorBuilder: (c, e, s) => const Icon(Icons.person, size: 24, color: Colors.white),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authStateProvider);
    final textTheme = Theme.of(context).textTheme;

    if (user == null) return const SizedBox();

    // Watch match history asynchronously
    final userMatchesAsync = ref.watch(myJoinedMatchesProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('PLAYER PROFILE'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout_rounded, color: Colors.redAccent),
            onPressed: () {
              ref.read(authStateProvider.notifier).logout();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Logged out of Arena.'),
                  backgroundColor: EsportsTheme.primary,
                ),
              );
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (context) => const LoginScreen()),
                (route) => false,
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header Card
            PremiumCard(
              margin: EdgeInsets.zero,
              padding: const EdgeInsets.all(20.0),
              backgroundColor: EsportsTheme.surfaceDark,
              child: Column(
                  children: [
                    Stack(
                      alignment: Alignment.bottomRight,
                      children: [
                        AppAvatar(
                          avatarId: user.profileImage,
                          radius: 40,
                          onTap: () => _showAvatarSelectionDialog(context, user),
                        ),
                        GestureDetector(
                          onTap: () => _showAvatarSelectionDialog(context, user),
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: const BoxDecoration(
                              color: EsportsTheme.primary,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.edit, size: 14, color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          user.name,
                          style: textTheme.headlineMedium,
                        ),
                        IconButton(
                          icon: const Icon(Icons.edit_note, size: 20, color: EsportsTheme.textSecondary),
                          onPressed: () => _showEditProfileDialog(context, user.name, user.profileImage),
                          tooltip: 'Edit Username',
                        ),
                        if (user.role == UserRole.admin) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: EsportsTheme.primary,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              'ADMIN',
                              style: textTheme.bodySmall?.copyWith(fontWeight: FontWeight.bold, fontSize: 9, color: Colors.white),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      user.email,
                      style: textTheme.bodyMedium?.copyWith(color: EsportsTheme.textMuted),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _buildStatsBadge(context, 'Wallet Balance', '${user.walletCoins} Coins', Icons.account_balance_wallet_outlined),
                        _buildStatsBadge(context, 'Current Team', user.teamId ?? 'No Team', Icons.groups_outlined),
                      ],
                    ),
                  ],
                ),
            ),
            const SizedBox(height: 20),

            // Referral Section
            PremiumCard(
              margin: EdgeInsets.zero,
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.card_giftcard, color: EsportsTheme.secondary, size: 24),
                      const SizedBox(width: 10),
                      Text(
                        'REFER & EARN COINS',
                        style: textTheme.titleLarge?.copyWith(letterSpacing: 1),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Invite your friends to compete. Share your code below! Once they verify their first wallet coin deposit, you instantly receive referral coins rewards.',
                    style: textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: EsportsTheme.surfaceDark,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: EsportsTheme.border),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'YOUR REFERRAL CODE',
                              style: textTheme.bodySmall?.copyWith(color: EsportsTheme.textMuted),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              user.referralCode,
                              style: GoogleFonts.outfit(
                                fontSize: 20,
                                fontWeight: FontWeight.w900,
                                color: EsportsTheme.secondary,
                                letterSpacing: 1.5,
                              ),
                            ),
                          ],
                        ),
                        IconButton(
                          icon: const Icon(Icons.copy, color: EsportsTheme.primary),
                          onPressed: () {
                            Clipboard.setData(ClipboardData(text: user.referralCode));
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Referral code copied to clipboard!'),
                                backgroundColor: EsportsTheme.secondary,
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Help Desk Navigation
            PremiumCard(
              margin: EdgeInsets.zero,
              padding: EdgeInsets.zero,
              child: ListTile(
                leading: const Icon(Icons.help_outline_rounded, color: EsportsTheme.primary),
                title: Text('SUPPORT & FAQ DESK', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 13)),
                subtitle: const Text('Contact admin support or view common topics', style: TextStyle(fontSize: 10, color: EsportsTheme.textSecondary)),
                trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14),
                onTap: () {
                  Navigator.push(context, MaterialPageRoute(builder: (context) => const SupportScreen()));
                },
              ),
            ),
            const SizedBox(height: 24),

            // Match History Section
            Row(
              children: [
                const Icon(Icons.history, color: EsportsTheme.primary, size: 24),
                const SizedBox(width: 10),
                Text(
                  'MATCH PARTICIPATION',
                  style: textTheme.titleLarge?.copyWith(letterSpacing: 1),
                ),
              ],
            ),
            const SizedBox(height: 10),
            userMatchesAsync.when(
              data: (userMatches) {
                if (userMatches.isEmpty) {
                  return Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: EsportsTheme.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: EsportsTheme.border),
                    ),
                    child: Center(
                      child: Text(
                        'You haven\'t joined any matches yet.\nBrowse active rooms in the Matches arena!',
                        textAlign: TextAlign.center,
                        style: textTheme.bodyMedium?.copyWith(color: EsportsTheme.textMuted),
                      ),
                    ),
                  );
                }
                return ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: userMatches.length,
                  itemBuilder: (context, index) {
                    final match = userMatches[index];
                    final isWon = match.rankings?.any((r) => r.userUid == user.uid && r.prizeCoins > 0) ?? false;
                    final userRank = match.rankings?.firstWhere((r) => r.userUid == user.uid,
                        orElse: () => MatchRankModel(rank: 0, userName: '', userUid: '', prizeCoins: 0, kills: 0));

                    return PremiumCard(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: EdgeInsets.zero,
                      child: ListTile(
                        title: Text(match.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                        subtitle: Text(
                          'Joined: ${match.mode.displayName} • ${match.matchTime.day}/${match.matchTime.month}/${match.matchTime.year}',
                          style: const TextStyle(fontSize: 11),
                        ),
                        trailing: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: match.isCompleted
                               ? (isWon ? EsportsTheme.secondary.withValues(alpha: 0.15) : EsportsTheme.surfaceDark)
                                : EsportsTheme.primary.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: match.isCompleted
                                  ? (isWon ? EsportsTheme.secondary : EsportsTheme.border)
                                  : EsportsTheme.primary,
                            ),
                          ),
                          child: Text(
                            match.isCompleted
                                ? (isWon ? 'Rank #${userRank?.rank} (+${userRank?.prizeCoins}c)' : 'Completed')
                                : 'Registered',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: match.isCompleted
                                  ? (isWon ? EsportsTheme.secondary : EsportsTheme.textSecondary)
                                  : EsportsTheme.primary,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
              loading: () => ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: 2,
                itemBuilder: (context, index) => const Padding(
                  padding: EdgeInsets.only(bottom: 10),
                  child: SkeletonLoader(width: double.infinity, height: 72, borderRadius: 20),
                ),
              ),
              error: (e, s) => Center(child: Text('Error loading matches: $e')),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatsBadge(BuildContext context, String title, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: EsportsTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: EsportsTheme.border),
      ),
      child: Row(
        children: [
          Icon(icon, color: EsportsTheme.primary, size: 20),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(fontSize: 10, color: EsportsTheme.textMuted),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.white),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class SupportScreen extends StatelessWidget {
  const SupportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('SUPPORT & FAQ'),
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
            // Contact Channels
            PremiumCard(
              margin: EdgeInsets.zero,
              backgroundColor: EsportsTheme.surfaceDark,
              child: Column(
                children: [
                  Text(
                    'NEED ASSISTANCE?',
                    style: textTheme.titleLarge?.copyWith(letterSpacing: 1.5),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Our customer success squad is active 24/7 to solve payment queries, room issues or disputes.',
                    style: textTheme.bodyMedium?.copyWith(color: EsportsTheme.textMuted),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 20),
                  PremiumButton(
                    icon: Icons.telegram,
                    text: 'CONTACT TELEGRAM SUPPORT',
                    gradientColors: const [
                      Color(0xFF0088CC),
                      Color(0xFF006699),
                    ],
                    onPressed: () async {
                      final supportUri = Uri.parse(AppConfig.telegramLink);
                      if (await canLaunchUrl(supportUri)) {
                        await launchUrl(supportUri, mode: LaunchMode.externalApplication);
                      } else {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Could not launch Telegram. Please search for @Teamxenojit.'),
                              backgroundColor: EsportsTheme.primary,
                            ),
                          );
                        }
                      }
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),

            // FAQ Header
            Row(
              children: [
                const Icon(Icons.question_answer_outlined, color: EsportsTheme.primary, size: 24),
                const SizedBox(width: 10),
                Text(
                  'FREQUENTLY ASKED QUESTIONS',
                  style: textTheme.titleLarge?.copyWith(letterSpacing: 1),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // FAQ Items accordion
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: AppConfig.faqs.length,
              itemBuilder: (context, index) {
                final faq = AppConfig.faqs[index];
                return PremiumCard(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: EdgeInsets.zero,
                  child: ExpansionTile(
                    iconColor: EsportsTheme.primary,
                    collapsedIconColor: EsportsTheme.textSecondary,
                    title: Text(
                      faq['question']!,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.white),
                    ),
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(left: 16, right: 16, bottom: 16),
                        child: Text(
                          faq['answer']!,
                          style: const TextStyle(color: EsportsTheme.textSecondary, height: 1.4, fontSize: 12),
                        ),
                      )
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
