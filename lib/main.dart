import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'data/app_config.dart';
import 'data/repositories/auth_provider.dart';
import 'data/repositories/auth_service.dart';
import 'data/repositories/firestore_service.dart';
import 'data/repositories/investigation_provider.dart';
import 'data/repositories/osint_search_service.dart';
import 'data/repositories/theme_provider.dart';
import 'firebase_options.dart';
import 'ui/app_theme.dart';
import 'ui/screens/create_investigation_screen.dart';
import 'ui/screens/dashboard_screen.dart';
import 'ui/screens/login_screen.dart';
import 'ui/screens/register_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (AppConfig.firebaseConfigured && !AppConfig.useDemoData) {
    final opts = DefaultFirebaseOptions.currentPlatform;
    if (opts != null) {
      await Firebase.initializeApp(options: opts);
    }
  }
  runApp(const TrustMeBroApp());
}

class TrustMeBroApp extends StatelessWidget {
  const TrustMeBroApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>(
          create: (_) => AuthProvider(AuthService()),
        ),
        ChangeNotifierProvider<InvestigationProvider>(
          create: (_) => InvestigationProvider(
            FirestoreService(),
            OsintSearchService(),
          ),
        ),
        ChangeNotifierProvider<ThemeProvider>(
          create: (_) => ThemeProvider(),
        ),
      ],
      child: Consumer<ThemeProvider>(
        builder: (BuildContext context, ThemeProvider theme, _) {
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            title: AppConfig.appName,
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: theme.themeMode,
            initialRoute: '/login',
            routes: <String, WidgetBuilder>{
              '/login': (_) => const LoginScreen(),
              '/register': (_) => const RegisterScreen(),
              '/dashboard': (_) => const DashboardScreen(),
              '/investigation/create': (_) =>
                  const CreateInvestigationScreen(),
            },
          );
        },
      ),
    );
  }
}