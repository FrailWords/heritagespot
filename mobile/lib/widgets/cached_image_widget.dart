import 'package:flutter/material.dart';

import '../services/cached_image_manager.dart';
import '../theme/heritage_theme.dart';

class CachedImageWidget extends StatefulWidget {
  final String siteId;
  final String imageName; // kept for API compatibility, not used (always main.jpg)
  final double? width;
  final double? height;
  final BoxFit fit;
  final BorderRadius? borderRadius;

  const CachedImageWidget({
    Key? key,
    required this.siteId,
    required this.imageName,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.borderRadius,
  }) : super(key: key);

  @override
  State<CachedImageWidget> createState() => _CachedImageWidgetState();
}

class _CachedImageWidgetState extends State<CachedImageWidget> {
  final _imageManager = CachedImageManager();
  ImageProvider? _provider;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadImage();
  }

  @override
  void didUpdateWidget(CachedImageWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.siteId != widget.siteId) _loadImage();
  }

  Future<void> _loadImage() async {
    if (!mounted) return;
    setState(() { _isLoading = true; _provider = null; });

    final provider = await _imageManager.getImage(widget.siteId);

    if (mounted) setState(() { _provider = provider; _isLoading = false; });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return _placeholder(showSpinner: true);
    if (_provider == null) return _placeholder(showSpinner: false);

    final img = Image(
      image: _provider!,
      width: widget.width,
      height: widget.height,
      fit: widget.fit,
      errorBuilder: (_, __, ___) => _placeholder(showSpinner: false),
    );

    return widget.borderRadius != null
        ? ClipRRect(borderRadius: widget.borderRadius!, child: img)
        : img;
  }

  Widget _placeholder({required bool showSpinner}) {
    return Container(
      width: widget.width,
      height: widget.height,
      decoration: BoxDecoration(
        color: HeritageTheme.tertiaryLight,
        borderRadius: widget.borderRadius,
      ),
      child: Center(
        child: showSpinner
            ? const CircularProgressIndicator(
                color: HeritageTheme.secondary, strokeWidth: 2)
            : Icon(Icons.image_not_supported,
                color: HeritageTheme.primaryLight, size: 24),
      ),
    );
  }
}
