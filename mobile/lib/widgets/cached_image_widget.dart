import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../services/cache_manager.dart';

class CachedImageWidget extends StatelessWidget {
  final String imageName;  // Changed from imageUrl to imageName
  final String templeId;   // Now required
  final double? width;
  final double? height;
  final BoxFit? fit;

  const CachedImageWidget({
    Key? key,
    required this.imageName,
    required this.templeId,  // Made required
    this.width,
    this.height,
    this.fit,
  }) : super(key: key);

  String get _cacheKey => '$templeId:$imageName';

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String?>(
      future: CacheManager().getCachedImagePath(_cacheKey),
      builder: (context, snapshot) {
        if (snapshot.hasData && snapshot.data != null) {
          return Image.file(
            File(snapshot.data!),
            width: width,
            height: height,
            fit: fit ?? BoxFit.cover,
            errorBuilder: (context, error, stackTrace) => _buildPlaceholder(),
          );
        }

        return FutureBuilder<String>(
          future: CacheManager().cacheImage(_cacheKey, imageName, templeId: templeId),
          builder: (context, snapshot) {
            if (snapshot.hasData) {
              return Image.file(
                File(snapshot.data!),
                width: width,
                height: height,
                fit: fit ?? BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => _buildPlaceholder(),
              );
            }
            return _buildPlaceholder();
          },
        );
      },
    );
  }

  Widget _buildPlaceholder() {
    return Container(
      width: width,
      height: height,
      color: Colors.grey[300],
      child: const Icon(
        Icons.image,
        color: Colors.white,
      ),
    );
  }
}