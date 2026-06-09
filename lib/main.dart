import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'core/theme/theme.dart';
import 'core/widgets/firebase_setup_error_screen.dart';
import 'features/auth/splash_screen.dart';
import 'firebase_options.dart';

// Provider to hold any Firebase initialization error string
final firebaseErrorProvider = StateProvider<String?>((ref) => null);

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  String? firebaseInitError;
  try {
    await Firebase.initializeApp(
  options: DefaultFirebaseOptions.currentPlatform,
   );

  } catch (e, stack) {
    firebaseInitError = "$e\n\n$stack";
  }

  runApp(
    ProviderScope(
      child: RushUpApp(initialError: firebaseInitError),
    ),
  );
}

class RushUpApp extends ConsumerStatefulWidget {
  final String? initialError;

  const RushUpApp({super.key, this.initialError});

  @override
  ConsumerState<RushUpApp> createState() => _RushUpAppState();
}

class _RushUpAppState extends ConsumerState<RushUpApp> {
  @override
  void initState() {
    super.initState();
    // Schedule state update after first frame to avoid provider modification errors during build
    if (widget.initialError != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ref.read(firebaseErrorProvider.notifier).state = widget.initialError;
      });
    }
  }

  Future<void> _handleRetry() async {
    ref.read(firebaseErrorProvider.notifier).state = null;
    try {
    await Firebase.initializeApp(
  options: DefaultFirebaseOptions.currentPlatform,
    );
    } catch (e, stack) {
      ref.read(firebaseErrorProvider.notifier).state = "$e\n\n$stack";
    }
  }

  @override
  Widget build(BuildContext context) {
    final initError = ref.watch(firebaseErrorProvider);

    return MaterialApp(
      title: 'RushUp eSports',
      debugShowCheckedModeBanner: false,
      theme: EsportsTheme.darkTheme,
      home: initError != null
          ? FirebaseSetupErrorScreen(
              errorMessage: initError,
              onRetry: _handleRetry,
            )
          : const SplashScreen(),
    );
  }
}
