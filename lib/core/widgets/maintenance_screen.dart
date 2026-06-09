import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import '../theme/theme.dart';
import '../config/config.dart';

class MaintenanceScreen extends StatelessWidget {
  const MaintenanceScreen({super.key});

  Future<void> _launchSupport() async {
    final url = Uri.parse(AppConfig.telegramLink);
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: Container(
        color: EsportsTheme.background,
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 500),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Shield or Server Down Icon
                    Center(
                      child: Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: EsportsTheme.secondary.withValues(alpha: 0.1),
                          shape: BoxShape.circle,
                          border: Border.all(color: EsportsTheme.secondary, width: 2),
                          boxShadow: [
                            BoxShadow(
                              color: EsportsTheme.secondary.withValues(alpha: 0.15),
                              blurRadius: 20,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.construction_rounded,
                          size: 64,
                          color: EsportsTheme.secondary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),

                    // Title
                    Text(
                      'SYSTEM UNDER MAINTENANCE',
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
                      'Commanders, our custom room engines are currently undergoing tactical optimization and system updates.',
                      style: textTheme.bodyLarge?.copyWith(color: EsportsTheme.textSecondary, height: 1.5),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'All active matches are safe. We will be back online shortly to continue the tournament schedule!',
                      style: textTheme.bodyMedium?.copyWith(color: EsportsTheme.textMuted, height: 1.4),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 40),

                    // Support Button
                    ElevatedButton.icon(
                      onPressed: _launchSupport,
                      icon: const Icon(Icons.telegram_rounded),
                      label: const Text('JOIN SUPPORT CHANNEL'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: EsportsTheme.primary,
                        padding: const EdgeInsets.symmetric(vertical: 18),
                      ),
                    ),
                    const SizedBox(height: 16),
                    OutlinedButton(
                      onPressed: () {
                        // Exit or retry check
                      },
                      child: const Text('RETRY CONNECTION'),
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
}
