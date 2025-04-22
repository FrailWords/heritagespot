import 'dart:io';

import 'package:flutter/material.dart';

import '../services/cached_image_manager.dart';
import '../services/supabase_service.dart';
import '../theme/heritage_theme.dart';

class CachedImageWidget extends StatefulWidget {
  final String siteId;
  final String imageName;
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
  final _supabaseService = SupabaseService();
  String? _imagePath;
  bool _isLoading = true;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    _loadImage();
  }

  @override
  void didUpdateWidget(CachedImageWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.siteId != widget.siteId ||
        oldWidget.imageName != widget.imageName) {
      _loadImage();
    }
  }

  Future<void> _loadImage() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _hasError = false;
      _imagePath = null;
    });

    try {
      final path = await _imageManager.getImagePath(
        widget.siteId,
        widget.imageName,
      );

      if (path != null) {
        if (mounted) {
          setState(() {
            _imagePath = path;
            _isLoading = false;
          });
        }
        return;
      }

      // If not in cache, try to use placeholder
      final placeholder = await _imageManager.getPlaceholderPath();

      if (mounted) {
        setState(() {
          _imagePath = placeholder;
          _isLoading = false;
          _hasError = placeholder == null;
        });
      }
    } catch (e) {
      print('Error loading image: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
          _hasError = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return _buildLoadingWidget();
    }

    if (_hasError || _imagePath == null) {
      return _buildErrorWidget();
    }

    final imageWidget = Image.file(
      File(_imagePath!),
      width: widget.width,
      height: widget.height,
      fit: widget.fit,
      errorBuilder: (context, error, stackTrace) {
        print('Error rendering image: $error');
        return _buildErrorWidget();
      },
    );

    if (widget.borderRadius != null) {
      return ClipRRect(borderRadius: widget.borderRadius!, child: imageWidget);
    }

    return imageWidget;
  }

  Widget _buildLoadingWidget() {
    return Container(
      width: widget.width,
      height: widget.height,
      decoration: BoxDecoration(
        color: HeritageTheme.divider,
        borderRadius: widget.borderRadius,
      ),
      child: const Center(
        child: CircularProgressIndicator(color: HeritageTheme.primary),
      ),
    );
  }

  Widget _buildErrorWidget() {
    return Container(
      width: widget.width,
      height: widget.height,
      decoration: BoxDecoration(
        color: HeritageTheme.divider,
        borderRadius: widget.borderRadius,
      ),
      child: Center(
        child: Icon(
          Icons.image_not_supported,
          color: HeritageTheme.textLight,
          size: 24,
        ),
      ),
    );
  }
}
