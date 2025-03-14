import 'package:flutter/material.dart';

/// A scroll view that supports pinch-to-zoom functionality for its content.
class ZoomableScrollView extends StatefulWidget {
  /// The content to be displayed in the scroll view
  final Widget Function(ScrollController scrollController) childBuilder;

  /// Optional external scroll controller
  final ScrollController? scrollController;

  /// Widget to display as a fixed header (not affected by zoom)
  final Widget? fixedHeader;

  /// Height of the fixed header
  final double fixedHeaderHeight;

  const ZoomableScrollView({
    Key? key,
    required this.childBuilder,
    this.scrollController,
    this.fixedHeader,
    this.fixedHeaderHeight = 0,
  }) : super(key: key);

  @override
  State<ZoomableScrollView> createState() => _ZoomableScrollViewState();
}

class _ZoomableScrollViewState extends State<ZoomableScrollView> {
  // Scale properties
  double _scale = 1.0;
  final double _minScale = 0.8;
  final double _maxScale = 2.5;

  // Scroll controller handling
  late final ScrollController _effectiveScrollController;
  bool _ownsScrollController = false;

  // For transformations
  final TransformationController _transformationController =
      TransformationController();

  @override
  void initState() {
    super.initState();

    // Use provided scroll controller or create our own
    if (widget.scrollController != null) {
      _effectiveScrollController = widget.scrollController!;
    } else {
      _effectiveScrollController = ScrollController();
      _ownsScrollController = true;
    }
  }

  @override
  void dispose() {
    _transformationController.dispose();
    if (_ownsScrollController) {
      _effectiveScrollController.dispose();
    }
    super.dispose();
  }

  void _resetZoom() {
    setState(() {
      _scale = 1.0;
      _updateTransformationController();
    });
  }

  void _updateTransformationController() {
    _transformationController.value = Matrix4.identity()..scale(_scale, _scale);
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Main zoomable content
        InteractiveViewer(
          transformationController: _transformationController,
          minScale: _minScale,
          maxScale: _maxScale,
          panEnabled: _scale > 1.0,
          // Only enable panning when zoomed in
          scaleEnabled: true,
          onInteractionUpdate: (ScaleUpdateDetails details) {
            // Update scale on pinch
            setState(() {
              _scale = _transformationController.value.getMaxScaleOnAxis();
            });
          },
          child: widget.childBuilder(_effectiveScrollController),
        ),

        // Fixed header that should not be affected by zooming
        if (widget.fixedHeader != null)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: widget.fixedHeaderHeight,
            child: widget.fixedHeader!,
          ),

        // Reset zoom button
        if (_scale > 1.01) // Only show when sufficiently zoomed in
          Positioned(
            bottom: 120, // Above the FAB
            right: 16,
            child: FloatingActionButton.small(
              onPressed: _resetZoom,
              backgroundColor: Colors.white.withOpacity(0.8),
              child: const Icon(Icons.zoom_out_map, color: Colors.black87),
              tooltip: 'Reset zoom',
            ),
          ),
      ],
    );
  }
}
