import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../core/theme/theme.dart';
import '../../core/state/app_state.dart';
import '../../core/models/models.dart';
import '../../core/widgets/premium_widgets.dart';

class WalletScreen extends ConsumerStatefulWidget {
  const WalletScreen({super.key});

  @override
  ConsumerState<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends ConsumerState<WalletScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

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

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authStateProvider);
    final transactionsAsync = ref.watch(transactionsListProvider);
    final withdrawsAsync = ref.watch(withdrawRequestsListProvider);

    if (user == null) return const SizedBox();

    return Scaffold(
      appBar: AppBar(
        title: const Text('COIN WALLET'),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: EsportsTheme.secondary,
          labelColor: EsportsTheme.secondary,
          unselectedLabelColor: EsportsTheme.textSecondary,
          labelStyle: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 13, letterSpacing: 1),
          tabs: const [
            Tab(text: 'HISTORY'),
            Tab(text: 'DEPOSITS'),
            Tab(text: 'WITHDRAWALS'),
          ],
        ),
      ),
      body: Column(
        children: [
          // Balance Summary Header
          Container(
            padding: const EdgeInsets.all(20),
            color: EsportsTheme.surfaceDark,
            child: Column(
              children: [
                const Icon(Icons.stars_rounded, color: EsportsTheme.secondary, size: 48),
                const SizedBox(height: 10),
                Text(
                  'AVAILABLE COINS',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: EsportsTheme.textMuted,
                    fontFamily: GoogleFonts.outfit().fontFamily,
                  ),
                ),
                Text(
                  '${user.walletCoins} Coins',
                  style: GoogleFonts.outfit(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.white),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Value Conversion: 1 Coin = ₹1.00 INR',
                  style: TextStyle(color: EsportsTheme.textSecondary, fontSize: 11),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: PremiumButton(
                        text: 'BUY COINS',
                        icon: Icons.add_circle_outline_rounded,
                        height: 50,
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (context) => const DepositRequestScreen()),
                          ).then((_) {
                            ref.invalidate(transactionsListProvider);
                          });
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: PremiumButton(
                        text: 'WITHDRAW',
                        icon: Icons.outbox_rounded,
                        height: 50,
                        gradientColors: const [
                          Color(0xFF2E2E35),
                          Color(0xFF1F1F24),
                        ],
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (context) => const WithdrawRequestScreen()),
                          ).then((_) {
                            ref.invalidate(transactionsListProvider);
                            ref.invalidate(withdrawRequestsListProvider);
                          });
                        },
                      ),
                    ),
                  ],
                )
              ],
            ),
          ),

          // Log Lists TabBarView
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                // 1. Transaction History
                transactionsAsync.when(
                  data: (list) => _buildTransactionList(list),
                  loading: () => ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: 3,
                    itemBuilder: (context, index) => const Padding(
                      padding: EdgeInsets.only(bottom: 8),
                      child: SkeletonLoader(width: double.infinity, height: 70, borderRadius: 20),
                    ),
                  ),
                  error: (e, s) => Center(child: Text('Error: $e')),
                ),

                // 2. Deposit Requests
                _buildDepositRequestsLogList(user),

                // 3. Withdrawal Requests
                withdrawsAsync.when(
                  data: (list) => _buildWithdrawalRequestsList(list),
                  loading: () => ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: 3,
                    itemBuilder: (context, index) => const Padding(
                      padding: EdgeInsets.only(bottom: 8),
                      child: SkeletonLoader(width: double.infinity, height: 70, borderRadius: 20),
                    ),
                  ),
                  error: (e, s) => Center(child: Text('Error: $e')),
                ),
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _buildTransactionList(List<TransactionModel> list) {
    if (list.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.receipt_long_rounded, color: EsportsTheme.textMuted, size: 40),
            const SizedBox(height: 8),
            const Text('No transaction logs recorded yet.', style: TextStyle(color: EsportsTheme.textSecondary)),
          ],
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: list.length,
      itemBuilder: (context, index) {
        final tx = list[index];
        final isPositive = tx.amount > 0;
        return PremiumCard(
          margin: const EdgeInsets.only(bottom: 8),
          padding: EdgeInsets.zero,
          child: ListTile(
            title: Text(tx.description, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
            subtitle: Text(
              '${tx.type.name.toUpperCase()} • ${tx.createdAt.day}/${tx.createdAt.month} at ${tx.createdAt.hour.toString().padLeft(2, '0')}:${tx.createdAt.minute.toString().padLeft(2, '0')}',
              style: const TextStyle(fontSize: 10, color: EsportsTheme.textSecondary),
            ),
            trailing: Text(
              '${isPositive ? "+" : ""}₹${tx.amount}',
              style: GoogleFonts.outfit(
                fontWeight: FontWeight.bold,
                fontSize: 14,
                color: isPositive ? EsportsTheme.secondary : Colors.white,
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildDepositRequestsLogList(UserModel user) {
    return FutureBuilder<QuerySnapshot>(
      future: FirebaseFirestore.instance
          .collection('wallet_requests')
          .where('userId', isEqualTo: user.uid)
          .get(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: 3,
            itemBuilder: (context, index) => const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: SkeletonLoader(width: double.infinity, height: 70, borderRadius: 20),
            ),
          );
        }
        final docs = snapshot.data!.docs;
        if (docs.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.upload_file_rounded, color: EsportsTheme.textMuted, size: 40),
                const SizedBox(height: 8),
                const Text('No deposit requests submitted.', style: TextStyle(color: EsportsTheme.textSecondary)),
              ],
            ),
          );
        }

        final list = docs.map((d) => WalletRequestModel.fromJson(d.data() as Map<String, dynamic>)).toList();
        list.sort((a, b) => b.createdAt.compareTo(a.createdAt));

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: list.length,
          itemBuilder: (context, index) {
            final req = list[index];
            final statusColor = req.status == WalletRequestStatus.approved
                ? EsportsTheme.secondary
                : (req.status == WalletRequestStatus.rejected ? Colors.redAccent : Colors.amber);

            return PremiumCard(
              margin: const EdgeInsets.only(bottom: 8),
              padding: EdgeInsets.zero,
              child: ListTile(
                title: Text('Purchase Request: ₹${req.amount}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 4),
                    Text('UTR: ${req.utrId}', style: const TextStyle(fontSize: 11, color: Colors.white70)),
                    const SizedBox(height: 2),
                    Text(
                      'Date: ${req.createdAt.day}/${req.createdAt.month}/${req.createdAt.year} • Status: ${req.status.name.toUpperCase()}',
                      style: TextStyle(fontSize: 10, color: statusColor, fontWeight: FontWeight.bold),
                    ),
                    if (req.status == WalletRequestStatus.rejected && req.rejectionReason != null) ...[
                      const SizedBox(height: 4),
                      Text('Reason: ${req.rejectionReason}', style: const TextStyle(fontSize: 11, color: Colors.redAccent, fontWeight: FontWeight.bold)),
                    ],
                  ],
                ),
                trailing: const Icon(Icons.receipt_rounded, size: 18, color: EsportsTheme.textSecondary),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildWithdrawalRequestsList(List<WithdrawRequestModel> list) {
    if (list.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.outbox_rounded, color: EsportsTheme.textMuted, size: 40),
            const SizedBox(height: 8),
            const Text('No withdrawal requests logged yet.', style: TextStyle(color: EsportsTheme.textSecondary)),
          ],
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: list.length,
      itemBuilder: (context, index) {
        final req = list[index];
        final statusColor = req.status == WithdrawStatus.success
            ? EsportsTheme.secondary
            : (req.status == WithdrawStatus.failed ? Colors.redAccent : Colors.amber);

        return PremiumCard(
          margin: const EdgeInsets.only(bottom: 8),
          padding: EdgeInsets.zero,
          child: ListTile(
            title: Text('Withdrawal request: ₹${req.amount}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
            subtitle: Text(
              'UPI ID: ${req.upiId}\nRequested: ${req.createdAt.day}/${req.createdAt.month}',
              style: const TextStyle(fontSize: 10, color: EsportsTheme.textSecondary),
            ),
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.1),
                border: Border.all(color: statusColor),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                req.status.name.toUpperCase(),
                style: TextStyle(color: statusColor, fontSize: 8, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        );
      },
    );
  }
}

class DepositRequestScreen extends ConsumerStatefulWidget {
  const DepositRequestScreen({super.key});

  @override
  ConsumerState<DepositRequestScreen> createState() => _DepositRequestScreenState();
}

class _DepositRequestScreenState extends ConsumerState<DepositRequestScreen> {
  final _amountController = TextEditingController();
  final _utrController = TextEditingController();
  final _presets = [50, 100, 250, 500];
  bool _hasPaid = false;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _amountController.dispose();
    _utrController.dispose();
    super.dispose();
  }

  Future<void> _launchUPIApp() async {
    final amount = int.tryParse(_amountController.text.trim());
    if (amount == null || amount < 20) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Minimum deposit amount is ₹20.'), backgroundColor: Colors.redAccent),
      );
      return;
    }

    final upiUri = 'upi://pay?pa=7908552763@ybl&pn=RushUp%20Esports&am=$amount&cu=INR';
    final uri = Uri.parse(upiUri);

    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
      setState(() {
        _hasPaid = true;
      });
    } catch (_) {
      setState(() {
        _hasPaid = true;
      });
    }
  }

  Future<void> _submitRequest(UserModel user) async {
    final amount = int.tryParse(_amountController.text.trim());
    if (amount == null || amount < 20) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Minimum deposit amount is ₹20.'), backgroundColor: Colors.redAccent),
      );
      return;
    }

    final utr = _utrController.text.trim();
    if (utr.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter your 12-digit UTR ID.'), backgroundColor: Colors.redAccent),
      );
      return;
    }

    if (utr.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid Transaction / UTR ID.'), backgroundColor: Colors.redAccent),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final error = await WalletController.submitDepositRequest(amount, utr, user);

      if (!mounted) return;
      setState(() => _isSubmitting = false);

      if (error != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error), backgroundColor: Colors.redAccent),
        );
        return;
      }

      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          backgroundColor: EsportsTheme.surface,
          title: const Icon(Icons.hourglass_bottom_rounded, color: EsportsTheme.secondary, size: 48),
          content: Text(
            'DEPOSIT REQUEST SUBMITTED!\n\nYour request for ₹$amount (UTR: $utr) is logged for verification. An administrator will verify the transaction ID and credit your balance.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white, fontSize: 13, height: 1.4),
          ),
          actions: [
            Center(
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  Navigator.pop(context);
                },
                child: const Text('CONFIRM'),
              ),
            )
          ],
        ),
      );
    } catch (e) {
      if (mounted) {
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: Colors.redAccent));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authStateProvider);

    if (user == null) return const SizedBox();

    return Scaffold(
      appBar: AppBar(
        title: const Text('DEPOSIT COINS'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child: !_hasPaid
              ? Column(
                  key: const ValueKey('step_pay'),
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Instructions
                    PremiumCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('SELECT DEPOSIT AMOUNT', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 14)),
                          const SizedBox(height: 8),
                          const Text(
                            'Choose or enter the amount of coins you want to deposit. Min deposit amount is ₹20. After clicking Pay, make your payment and submit your transaction UTR ID.',
                            style: TextStyle(color: EsportsTheme.textSecondary, fontSize: 12, height: 1.5),
                          )
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Presets
                    Row(
                      children: _presets.map((p) {
                        return Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4.0),
                            child: InkWell(
                              onTap: () => setState(() => _amountController.text = p.toString()),
                              child: Container(
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                decoration: BoxDecoration(
                                  color: EsportsTheme.surfaceDark,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: EsportsTheme.border),
                                ),
                                child: Center(
                                  child: Text('₹$p', style: const TextStyle(fontWeight: FontWeight.bold)),
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),

                    // Input
                    PremiumTextField(
                      controller: _amountController,
                      labelText: 'Custom Purchase Amount (Min ₹20)',
                      keyboardType: TextInputType.number,
                    ),
                    const SizedBox(height: 24),

                    // Pay Button
                    PremiumButton(
                      text: 'PAY VIA UPI APP',
                      height: 50,
                      onPressed: _launchUPIApp,
                    ),
                    const SizedBox(height: 12),
                    PremiumButton(
                      text: 'PAY MANUALLY (WEB / QR / UPI)',
                      height: 50,
                      gradientColors: const [
                        Color(0xFF2E2E35),
                        Color(0xFF1F1F24),
                      ],
                      onPressed: () {
                        final amt = int.tryParse(_amountController.text.trim());
                        if (amt == null || amt < 20) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Minimum deposit amount is ₹20.'), backgroundColor: Colors.redAccent),
                          );
                          return;
                        }
                        setState(() {
                          _hasPaid = true;
                        });
                      },
                    ),
                  ],
                )
              : Column(
                  key: const ValueKey('step_utr'),
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Payment Info Card
                    PremiumCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('PAYMENT DETAILS', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 14)),
                              Text('₹${_amountController.text}', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 18, color: EsportsTheme.secondary)),
                            ],
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Please complete the payment using the details below:',
                            style: TextStyle(fontSize: 12, color: Colors.white70),
                          ),
                          const SizedBox(height: 8),
                          const Row(
                            children: [
                              Text('UPI ID: ', style: TextStyle(color: EsportsTheme.textSecondary, fontSize: 12)),
                              SelectableText('7908552763@ybl', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 13)),
                            ],
                          ),
                          const SizedBox(height: 4),
                          const Row(
                            children: [
                              Text('Account Name: ', style: TextStyle(color: EsportsTheme.textSecondary, fontSize: 12)),
                              Text('RushUp Esports', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 13)),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Instructions
                    const Text(
                      'After completing the transaction, enter the 12-digit UTR ID (or Transaction ID) from your bank/UPI app (GPay, PhonePe, Paytm, BHIM, etc.) below:',
                      style: TextStyle(color: EsportsTheme.textSecondary, fontSize: 12, height: 1.4),
                    ),
                    const SizedBox(height: 16),

                    // Input UTR
                    PremiumTextField(
                      controller: _utrController,
                      labelText: 'Enter 12-Digit UTR ID / Transaction ID',
                      hintText: 'e.g. 314987654321',
                    ),
                    const SizedBox(height: 24),

                    PremiumButton(
                      text: 'SUBMIT DEPOSIT REQUEST',
                      isLoading: _isSubmitting,
                      onPressed: () => _submitRequest(user),
                    ),
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: () => setState(() => _hasPaid = false),
                      child: const Text('Change Amount / Go Back', style: TextStyle(color: EsportsTheme.textSecondary)),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

class WithdrawRequestScreen extends ConsumerStatefulWidget {
  const WithdrawRequestScreen({super.key});

  @override
  ConsumerState<WithdrawRequestScreen> createState() => _WithdrawRequestScreenState();
}

class _WithdrawRequestScreenState extends ConsumerState<WithdrawRequestScreen> {
  final _amountController = TextEditingController();
  final _upiController = TextEditingController();
  bool _isSubmitting = false;

  @override
  void dispose() {
    _amountController.dispose();
    _upiController.dispose();
    super.dispose();
  }

  Future<void> _handleWithdraw(UserModel user, int minWithdrawAmount) async {
    final amount = int.tryParse(_amountController.text.trim());
    final upiId = _upiController.text.trim();

    if (amount == null || amount < minWithdrawAmount) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Minimum withdrawal is ₹$minWithdrawAmount Coins.'), backgroundColor: Colors.redAccent),
      );
      return;
    }

    if (user.walletCoins < amount) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Insufficient balance in coin wallet.'), backgroundColor: Colors.redAccent),
      );
      return;
    }

    if (upiId.isEmpty || !upiId.contains('@')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid UPI address (e.g. name@upi)'), backgroundColor: Colors.redAccent),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    final error = await WalletController.submitWithdrawal(
      amount: amount,
      upiId: upiId,
      user: user,
      ref: ref,
    );

    if (mounted) {
      setState(() => _isSubmitting = false);
      if (error != null) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error), backgroundColor: Colors.redAccent));
      } else {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            backgroundColor: EsportsTheme.surface,
            title: const Icon(Icons.check_circle_outline_rounded, color: EsportsTheme.secondary, size: 48),
            content: Text(
              'WITHDRAWAL LOGGED!\n\nYour request for ₹$amount has been submitted successfully. Funds will arrive in your UPI account within 24 hours.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white, fontSize: 13, height: 1.4),
            ),
            actions: [
              Center(
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                    Navigator.pop(context);
                  },
                  child: const Text('DISMISS'),
                ),
              )
            ],
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authStateProvider);
    final settingsAsync = ref.watch(settingsProvider);

    if (user == null) return const SizedBox();

    return Scaffold(
      appBar: AppBar(
        title: const Text('WITHDRAW FUNDS'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: settingsAsync.when(
        data: (settings) => SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PremiumCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('WITHDRAWAL LIMITS', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 14)),
                    const SizedBox(height: 8),
                    Text(
                      '• Minimum payout: ₹${settings.minWithdrawAmount} Coins.\n• 1 Coin translates to ₹1 INR.\n• Enter a valid UPI Address to ensure successful payment transfer.',
                      style: const TextStyle(color: EsportsTheme.textSecondary, fontSize: 12, height: 1.5),
                    )
                  ],
                ),
              ),
              const SizedBox(height: 24),

              PremiumTextField(
                controller: _amountController,
                labelText: 'Withdrawal Amount (Min ₹${settings.minWithdrawAmount})',
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 16),

              PremiumTextField(
                controller: _upiController,
                labelText: 'Receiving UPI ID Address (e.g. name@upi)',
                hintText: 'name@upi',
              ),
              const SizedBox(height: 32),

              PremiumButton(
                text: 'SUBMIT WITHDRAW REQUEST',
                isLoading: _isSubmitting,
                onPressed: () => _handleWithdraw(user, settings.minWithdrawAmount),
              )
            ],
          ),
        ),
        loading: () => const Padding(
          padding: EdgeInsets.all(16.0),
          child: SkeletonLoader(width: double.infinity, height: 300, borderRadius: 20),
        ),
        error: (e, s) => Center(child: Text('Error: $e')),
      ),
    );
  }
}
