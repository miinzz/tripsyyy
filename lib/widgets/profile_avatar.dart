import 'package:flutter/material.dart';

import '../theme.dart';

/// Avatar lingkaran: menampilkan foto profil dari [avatarUrl], atau fallback
/// ke inisial berlatar gradien jika kosong / gagal dimuat.
class ProfileAvatar extends StatefulWidget {
  const ProfileAvatar({
    super.key,
    required this.avatarUrl,
    required this.initials,
    required this.size,
    this.loading = false,
    this.initialsStyle,
  });

  final String avatarUrl;
  final String initials;
  final double size;
  final bool loading;
  final TextStyle? initialsStyle;

  @override
  State<ProfileAvatar> createState() => _ProfileAvatarState();
}

class _ProfileAvatarState extends State<ProfileAvatar> {
  bool _imageFailed = false;

  @override
  void didUpdateWidget(covariant ProfileAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.avatarUrl != widget.avatarUrl) {
      _imageFailed = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final url = widget.avatarUrl.trim();
    final showNetwork = url.isNotEmpty && !_imageFailed;

    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: Stack(
        fit: StackFit.expand,
        children: [
          CircleAvatar(
            radius: widget.size / 2,
            backgroundColor: AppColors.primary,
            backgroundImage: showNetwork ? NetworkImage(url) : null,
            onBackgroundImageError: showNetwork
                ? (_, __) {
                    if (mounted && !_imageFailed) {
                      setState(() => _imageFailed = true);
                    }
                  }
                : null,
            child: showNetwork
                ? null
                : Container(
                    width: widget.size,
                    height: widget.size,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF60A5FA), AppColors.primary],
                      ),
                    ),
                    child: Text(
                      widget.initials,
                      style: widget.initialsStyle ??
                          serif(
                            size: widget.size * 0.36,
                            weight: FontWeight.w700,
                            color: Colors.white,
                          ),
                    ),
                  ),
          ),
          if (widget.loading)
            Container(
              decoration: const BoxDecoration(
                color: AppColors.black50,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: Colors.white,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
