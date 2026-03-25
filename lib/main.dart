import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:project_prm/providers/app_providers.dart';
import 'package:project_prm/database/database_helper.dart';
import 'package:project_prm/screens/customer/customer_main_screen.dart';
import 'package:project_prm/screens/home_screen.dart';
import 'package:project_prm/screens/login_screen.dart';
import 'package:project_prm/screens/register_screen.dart';
import 'package:project_prm/screens/reset_password_screen.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (kIsWeb) {
    databaseFactory = databaseFactoryFfiWeb;
  }
  // Reset seed data once after local schema/UI iterations.
  const seedResetKey = 'prm_local_seed_reset_v1';
  const seedResetValue = 1;
  final prefs = await SharedPreferences.getInstance();
  if (prefs.getInt(seedResetKey) != seedResetValue) {
    try {
      await DatabaseHelper().resetLocalSeedData();
      await prefs.setInt(seedResetKey, seedResetValue);
    } catch (e) {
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
        ChangeNotifierProvider(create: (_) => UserProvider()),
        ChangeNotifierProvider(create: (_) => CategoryProvider()),
        ChangeNotifierProvider(create: (_) => ProductProvider()),
        ChangeNotifierProvider(create: (_) => TagProvider()),
        ChangeNotifierProvider(create: (_) => InventoryProvider()),
        ChangeNotifierProvider(create: (_) => OrderProvider()),
        ChangeNotifierProvider(create: (_) => StockMovementProvider()),
        ChangeNotifierProvider(create: (_) => ChatProvider()),
        ChangeNotifierProvider(create: (_) => NotificationProvider()),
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
      return const CustomerMainScreen();
    }
    return const HomeScreen();
  }
}
