import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'pages/day_detail_page.dart';
import 'pages/explore_page.dart';
import 'pages/home_page.dart';
import 'pages/itinerary_detail_page.dart';
import 'pages/itinerary_form_page.dart';
import 'pages/itinerary_list_page.dart';
import 'pages/placeholder_page.dart';
import 'pages/profile_page.dart';
import 'theme.dart';

// Diisi dari env.json lewat: flutter run --dart-define-from-file=env.json
const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const supabasePublishableKey =
    String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');

/// Akses singkat ke klien Supabase dari mana saja: `supabase.from(...)`.
SupabaseClient get supabase => Supabase.instance.client;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (supabaseUrl.isEmpty || supabasePublishableKey.isEmpty) {
    throw StateError(
      'SUPABASE_URL / SUPABASE_PUBLISHABLE_KEY kosong. '
      'Jalankan: flutter run --dart-define-from-file=env.json',
    );
  }

  await Supabase.initialize(
    url: supabaseUrl,
    publishableKey: supabasePublishableKey,
  );

  runApp(const TripsyApp());
}

class TripsyApp extends StatelessWidget {
  const TripsyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Tripsy',
      debugShowCheckedModeBanner: false,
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
    for (final s in Uri.tryParse(settings.name ?? '/')?.pathSegments ?? <String>[])
      if (s.isNotEmpty) s,
  ];

  // Rute itinerary:
  //   /itinerary                      daftar
  //   /itinerary/new                  formulir baru
  //   /itinerary/:id                  detail trip
  //   /itinerary/:id/edit             formulir ubah
  //   /itinerary/:id/day/:dayId       rincian hari
  if (segments.isNotEmpty && segments.first == 'itinerary') {
    return _page(settings, _itineraryPage(segments));
  }

  switch (settings.name) {
    case '/explore':
      return _page(settings, const ExplorePage());
    case '/profile':
      return _page(settings, const ProfilePage());

      return _page(settings, const PlaceholderPage(title: 'Explore'));
    case '/itinerary':
      return _page(settings, const PlaceholderPage(title: 'Itinerary'));

    case '/auth':
      final args = settings.arguments;
      final isSignup = args is Map && args['mode'] == 'signup';
      return _page(
        settings,
        PlaceholderPage(title: isSignup ? 'Daftar' : 'Masuk'),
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