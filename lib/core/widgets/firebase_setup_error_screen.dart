import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/theme.dart';

class FirebaseSetupErrorScreen extends StatelessWidget {
  final String errorMessage;
  final VoidCallback onRetry;

  const FirebaseSetupErrorScreen({
    super.key,
    required this.errorMessage,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          color: EsportsTheme.background,
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 32.0),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Warning Shield Icon
                    Center(
                      child: Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: EsportsTheme.primary.withValues(alpha: 0.1),
                          shape: BoxShape.circle,
                          border: Border.all(color: EsportsTheme.primary, width: 2),
                          boxShadow: [
                            BoxShadow(
                              color: EsportsTheme.primary.withValues(alpha: 0.2),
                              blurRadius: 20,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.warning_amber_rounded,
                          size: 64,
                          color: EsportsTheme.primary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),

                    // Title
                    Text(
                      'FIREBASE CONFIGURATION REQUIRED',
                      style: GoogleFonts.outfit(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        color: EsportsTheme.textPrimary,
                        letterSpacing: 1.5,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'This application is configured for production-grade security. Fake mock databases and local fallbacks have been removed.',
                      style: textTheme.bodyMedium?.copyWith(color: EsportsTheme.textSecondary, height: 1.5),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 32),

                    // Setup Steps Card
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: EsportsTheme.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: EsportsTheme.border, width: 1.5),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'HOW TO INITIALIZE:',
                            style: textTheme.titleMedium?.copyWith(
                              color: EsportsTheme.secondary,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.0,
                            ),
                          ),
                          const SizedBox(height: 12),
                          _buildStep(context, '1', 'Place google-services.json inside android/app/'),
                          _buildStep(context, '2', 'Place GoogleService-Info.plist inside ios/Runner/'),
                          _buildStep(context, '3', 'Register web configs inside lib/firebase_options.dart'),
                          _buildStep(context, '4', 'Verify Firestore Security Rules are uploaded'),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Error Log Card
                    Text(
                      'DIAGNOSTIC LOGS:',
                      style: textTheme.titleMedium?.copyWith(color: EsportsTheme.textSecondary, fontSize: 12),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(12),
                      constraints: const BoxConstraints(maxHeight: 120),
                      decoration: BoxDecoration(
                        color: EsportsTheme.surfaceDark,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: EsportsTheme.border),
                      ),
                      child: SingleChildScrollView(
                        child: Text(
                          errorMessage,
                          style: GoogleFonts.firaCode(fontSize: 11, color: Colors.redAccent),
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),

                    // Retry Button
                    ElevatedButton.icon(
                      onPressed: onRetry,
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('RETRY INITIALIZATION'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: EsportsTheme.primary,
                        padding: const EdgeInsets.symmetric(vertical: 18),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStep(BuildContext context, String num, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: EsportsTheme.primary.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: EsportsTheme.primary.withValues(alpha: 0.5)),
            ),
            child: Text(
              num,
              style: const TextStyle(color: EsportsTheme.primary, fontSize: 12, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: EsportsTheme.textPrimary),
            ),
          ),
        ],
      ),
    );
  }
}
