import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:project_prm/providers/app_providers.dart';
import 'package:project_prm/database/database_helper.dart';
import 'package:project_prm/screens/customer_home_screen.dart';
import 'package:project_prm/screens/home_screen.dart';
import 'package:project_prm/screens/login_screen.dart';
import 'package:project_prm/screens/register_screen.dart';
import 'package:project_prm/screens/reset_password_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Reset seed data once after local schema/UI iterations.
  const seedResetKey = 'prm_local_seed_reset_v1';
  const seedResetValue = 1;
  final prefs = await SharedPreferences.getInstance();
  if (prefs.getInt(seedResetKey) != seedResetValue) {
    try {
      await DatabaseHelper().resetLocalSeedData();
      await prefs.setInt(seedResetKey, seedResetValue);
    } catch (e) {
      // Don't block app start if reset fails; user can still use normal flows.
      // ignore: avoid_print
      print('Local seed reset failed: $e');
    }
  }
  runApp(const ProjectPrmLocalApp());
}

class ProjectPrmLocalApp extends StatelessWidget {
  const ProjectPrmLocalApp({super.key});

  @override
  Widget build(BuildContext context) {
    final baseTheme = ThemeData(useMaterial3: true);
    final colorScheme = baseTheme.colorScheme.copyWith(
      primary: Colors.blueAccent,
      secondary: Colors.orange,
    );
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => UserProvider()..load()),
        ChangeNotifierProvider(create: (_) => CategoryProvider()..load()),
        ChangeNotifierProvider(create: (_) => ProductProvider()..load()),
        ChangeNotifierProvider(create: (_) => TagProvider()..load()),
        ChangeNotifierProvider(create: (_) => InventoryProvider()..load()),
        ChangeNotifierProvider(create: (_) => OrderProvider()..load()),
        ChangeNotifierProvider(create: (_) => StockMovementProvider()..load()),
        ChangeNotifierProvider(create: (_) => LoadingNotifier()),
        ChangeNotifierProvider(create: (_) => CartProvider()),
      ],
      child: MaterialApp(
        title: 'PRM Local SQLite Demo',
        theme: baseTheme.copyWith(
          colorScheme: colorScheme,
          scaffoldBackgroundColor: Colors.white,
          textTheme: GoogleFonts.robotoTextTheme(baseTheme.textTheme),
          elevatedButtonTheme: ElevatedButtonThemeData(
            style: ElevatedButton.styleFrom(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
        ),
        debugShowCheckedModeBanner: false,
        initialRoute: '/',
        routes: {
          '/': (context) => const RootScreen(),
          '/login': (context) => const LoginScreen(),
          '/register': (context) => const RegisterScreen(),
          '/reset': (context) => const ResetPasswordScreen(),
        },
      ),
    );
  }
}

class RootScreen extends StatelessWidget {
  const RootScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    if (!auth.isAuthenticated) {
      return const LoginScreen();
    }
    final role = auth.user?.role.toLowerCase();
    if (role == 'customer') {
      return const CustomerHomeScreen();
    }
    return const HomeScreen();
  }
}
