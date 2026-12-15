import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  static const background = Color(0xFFFFFFFF);
  static const foreground = Color(0xFF0F172A);
  static const primary = Color(0xFF005A9C);
  static const muted = Color(0xFFF1F5F9);
  static const mutedForeground = Color(0xFF64748B);
  static const card = Color(0xFFFFFFFF);
  static const border = Color(0xFFE2E8F0);

  static const mutedHalf30 = Color(0x4DF1F5F9);
  static const white70 = Color(0xB3FFFFFF);
  static const white80 = Color(0xCCFFFFFF);
  static const white60 = Color(0x99FFFFFF);
  static const white40 = Color(0x66FFFFFF);
  static const white10 = Color(0x1AFFFFFF);
  static const black30 = Color(0x4D000000);
  static const black50 = Color(0x80000000);
  static const black60 = Color(0x99000000);
  static const black70 = Color(0xB3000000);
  static const transparentBlack = Color(0x00000000);

  static const destructive = Color(0xFFDC2626);
  static const primarySoft = Color(0x1A005A9C);

  // Palet biru Tripsy: navy -> primary -> sky -> sky light.
  static const navy = Color(0xFF1B365D);
  static const sky = Color(0xFF60C1E5);
  static const skyLight = Color(0xFFA0E0EF);

  // Bintang rating.
  static const star = Color(0xFFFBBF24);

  // Kuning lebih tua untuk teks di atas putih (kuning bintang terlalu pucat).
  static const priceYellow = Color(0xFFCA8A04);
}

class Responsive {
  static double width(BuildContext c) => MediaQuery.of(c).size.width;
  static bool isSm(BuildContext c) => width(c) >= 640;
  static bool isMd(BuildContext c) => width(c) >= 768;
  static bool isLg(BuildContext c) => width(c) >= 1024;

  static double containerMaxWidth(double w) {
    if (w >= 1536) return 1536;
    if (w >= 1280) return 1280;
    if (w >= 1024) return 1024;
    if (w >= 768) return 768;
    if (w >= 640) return 640;
    return w;
  }
}

ThemeData buildAppTheme() {
  return ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(seedColor: AppColors.primary)
        .copyWith(
      primary: AppColors.primary,
      // Aksen lembut sky light untuk komponen Material lain.
      secondaryContainer: AppColors.skyLight,
      onSecondaryContainer: AppColors.navy,
    ),
    scaffoldBackgroundColor: AppColors.background,
    textTheme: GoogleFonts.poppinsTextTheme(),
    // Menu titik tiga: kartu putih membulat dengan bayangan lembut.
    popupMenuTheme: PopupMenuThemeData(
      color: AppColors.background,
      surfaceTintColor: Colors.transparent,
      elevation: 10,
      shadowColor: const Color(0x330F172A),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border),
      ),
      menuPadding: const EdgeInsets.symmetric(vertical: 6),
    ),
    // Kalender pop-up: latar putih bersih, tanggal terpilih biru,
    // tombol "OKE" berupa tombol biru penuh dan "Batal" abu.
    datePickerTheme: DatePickerThemeData(
      backgroundColor: AppColors.background,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      headerForegroundColor: AppColors.navy,
      dividerColor: AppColors.border,
      todayBorder: const BorderSide(color: AppColors.primary),
      dayShape: WidgetStatePropertyAll(
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      cancelButtonStyle: TextButton.styleFrom(
        foregroundColor: AppColors.mutedForeground,
        minimumSize: const Size(88, 44),
        padding: const EdgeInsets.symmetric(horizontal: 18),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
      confirmButtonStyle: TextButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        minimumSize: const Size(96, 44),
        padding: const EdgeInsets.symmetric(horizontal: 22),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    // Tombol outline: garis tepi biru senada dengan teksnya.
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: ButtonStyle(
        foregroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.disabled)
              ? AppColors.mutedForeground
              : AppColors.primary,
        ),
        side: WidgetStateProperty.resolveWith(
          (states) => BorderSide(
            color: states.contains(WidgetState.disabled)
                ? AppColors.border
                : AppColors.primary,
          ),
        ),
      ),
    ),
    // Chip berbentuk pil; yang terpilih memakai warna tombol utama.
    chipTheme: ChipThemeData(
      shape: const StadiumBorder(),
      side: WidgetStateBorderSide.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? const BorderSide(color: AppColors.primary)
            : const BorderSide(color: AppColors.border),
      ),
      color: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? AppColors.primary
            : AppColors.background,
      ),
      labelStyle: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        color: WidgetStateColor.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? Colors.white
              : AppColors.foreground,
        ),
      ),
      checkmarkColor: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
    ),
  );
}

TextStyle serif({
  required double size,
  required FontWeight weight,
  // Semua headline memakai navy.
  Color color = AppColors.navy,
  double? height,
}) {
  return GoogleFonts.poppins(
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: height,
  );
}
