import 'package:flutter/material.dart';
import '../widgets/bottom_menu_bar.dart';

/// Halaman sementara untuk rute /explore, /itinerary, dan /auth.
class PlaceholderPage extends StatelessWidget {
  const PlaceholderPage({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
        bottomNavigationBar: BottomMenuBar(
          current: title == 'Jelajahi' ? '/explore' : '/auth'),
      body: Center(child: Text('Halaman $title belum dibuat')),
    );
  }
}
