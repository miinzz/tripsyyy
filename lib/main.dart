import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'pages/auth_page.dart';
import 'pages/day_detail_page.dart';
import 'pages/explore_detail_page.dart';
import 'pages/explore_page.dart';
import 'pages/home_page.dart';
import 'pages/itinerary_ai_page.dart';
import 'pages/itinerary_detail_page.dart';
import 'pages/itinerary_form_page.dart';
import 'pages/itinerary_list_page.dart';
import 'pages/profile_page.dart';
import 'config/env.dart';
import 'theme.dart';

// Kredensial dari lib/config/env.dart (gitignored, salin dari
// env.example.dart). Bisa ditimpa saat build dengan --dart-define.
const supabaseUrl =
    String.fromEnvironment('SUPABASE_URL', defaultValue: supabaseUrlValue);
const supabasePublishableKey = String.fromEnvironment(
  'SUPABASE_PUBLISHABLE_KEY',
  defaultValue: supabasePublishableKeyValue,
);

/// Akses singkat ke klien Supabase dari mana saja: `supabase.from(...)`.
SupabaseClient get supabase => Supabase.instance.client;

/// Untuk menampilkan SnackBar dari luar widget (mis. error simpan di store).
final appMessengerKey = GlobalKey<ScaffoldMessengerState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (supabaseUrl.isEmpty ||
      supabaseUrl.contains('YOUR-PROJECT-REF') ||
      supabasePublishableKey.isEmpty) {
    // Tampilkan pesan di layar (bukan layar putih) bila env.dart belum diisi.
    runApp(const _MissingEnvApp());
    return;
  }

  await Supabase.initialize(
    url: supabaseUrl,
    publishableKey: supabasePublishableKey,
  );

  runApp(const TripsyApp());
}

class _MissingEnvApp extends StatelessWidget {
  const _MissingEnvApp();

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: SelectableText(
              'Kredensial Supabase belum diisi.\n\n'
              'Buka lib/config/env.dart lalu isi supabaseUrlValue dan '
              'supabasePublishableKeyValue (minta ke Cesta), kemudian '
              'jalankan ulang flutter run.',
              style: TextStyle(fontSize: 16, height: 1.5),
            ),
          ),
        ),
      ),
    );
  }
}

class TripsyApp extends StatelessWidget {
  const TripsyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Tripsy',
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: appMessengerKey,
      locale: const Locale('id', 'ID'),
      supportedLocales: const [Locale('id', 'ID'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: AppColors.primary)
            .copyWith(primary: AppColors.primary),
        scaffoldBackgroundColor: AppColors.background,
      ),
      initialRoute: '/',
      onGenerateRoute: _onGenerateRoute,
    );
  }
}

Route<dynamic> _onGenerateRoute(RouteSettings settings) {
  final List<String> segments = [
    for (final s
        in Uri.tryParse(settings.name ?? '/')?.pathSegments ?? <String>[])
      if (s.isNotEmpty) s,
  ];

  // Rute itinerary:
  //   /itinerary                      daftar
  //   /itinerary/new                  formulir baru
  //   /itinerary/:id                  detail trip
  //   /itinerary/:id/edit             formulir ubah
  //   /itinerary/:id/day/:dayId       rincian hari
  if (segments.isNotEmpty && segments.first == 'itinerary') {
    // Itinerary bersifat pribadi: wajib login, lalu kembali ke rute ini.
    if (supabase.auth.currentUser == null) {
      return _page(settings, AuthPage(redirectTo: settings.name ?? '/'));
    }
    return _page(settings, _itineraryPage(segments));
  }

  if (segments.isNotEmpty && segments.first == 'explore') {
    if (segments.length == 2) {
      return _page(settings, ExploreDetailPage(slug: segments[1]));
    }
    return _page(settings, const ExplorePage());
  }

  switch (settings.name) {
    case '/profile':
      // Profil milik akun yang sedang login: wajib login dulu.
      if (supabase.auth.currentUser == null) {
        return _page(settings, const AuthPage(redirectTo: '/profile'));
      }
      return _page(settings, const ProfilePage());
    case '/auth':
      final args = settings.arguments;
      final isSignup = args is Map && args['mode'] == 'signup';
      final redirect = args is Map && args['redirect'] is String
          ? args['redirect'] as String
          : '/';
      return _page(
        settings,
        AuthPage(
          initialMode: isSignup ? AuthMode.signUp : AuthMode.signIn,
          redirectTo: redirect,
        ),
      );
    case '/':
    default:
      return _page(settings, const HomePage());
  }
}

MaterialPageRoute<dynamic> _page(RouteSettings settings, Widget child) {
  return MaterialPageRoute<dynamic>(builder: (_) => child, settings: settings);
}

Widget _itineraryPage(List<String> segments) {
  if (segments.length == 1) return const ItineraryListPage();
  if (segments[1] == 'new' && segments.length == 2) {
    return const ItineraryFormPage();
  }
  if (segments[1] == 'ai' && segments.length == 2) {
    return const ItineraryAiPage();
  }
  if (segments.length == 2) {
    return ItineraryDetailPage(itineraryId: segments[1]);
  }
  if (segments.length == 3 && segments[2] == 'edit') {
    return ItineraryFormPage(itineraryId: segments[1]);
  }
  if (segments.length == 4 && segments[2] == 'day') {
    return DayDetailPage(itineraryId: segments[1], dayId: segments[3]);
  }
  return const ItineraryListPage();
}
