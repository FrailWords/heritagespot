import 'package:flutter/material.dart';

import '../models/temple.dart';
import '../utils/map_launcher.dart';
import '../widgets/cached_image_widget.dart';

import 'dart:ui' show lerpDouble;

class TempleDetailScreen extends StatelessWidget {
  final Temple temple;

  const TempleDetailScreen({Key? key, required this.temple}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          _buildAppBar(context), // Pass context here
          SliverList(
            delegate: SliverChildListDelegate([
              _buildOverviewSection(),
              _buildArchitectureSection(),
              _buildDeitiesSection(),
              _buildRitualsSection(),
              _buildHistorySection(),
              _buildVisitingInfoSection(),
              _buildSpecialFeaturesSection(),
              const SizedBox(height: 32),
            ]),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed:
            () => launchMapsDirection(
              temple.location.latitude,
              temple.location.longitude,
              temple.name,
            ),
        icon: const Icon(Icons.directions),
        label: const Text('Navigate'),
        backgroundColor: Colors.green,
      ),
    );
  }

  Widget _buildAppBar(BuildContext context) {
    final statusBarHeight = MediaQuery.of(context).padding.top;

    return SliverAppBar(
      expandedHeight: 200.0,
      pinned: true,
      floating: false,
      // Add extra height for status bar
      toolbarHeight: kToolbarHeight + statusBarHeight,
      // Ensure minimum height includes status bar
      collapsedHeight: kToolbarHeight + statusBarHeight,
      flexibleSpace: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final settings = context.dependOnInheritedWidgetOfExactType<FlexibleSpaceBarSettings>();
          final double deltaExtent = settings!.maxExtent - settings.minExtent;
          final double t = (1.0 - (settings.currentExtent - settings.minExtent) / deltaExtent).clamp(0.0, 1.0);

          return FlexibleSpaceBar(
            centerTitle: false,
            titlePadding: EdgeInsets.only(
              left: 72.0,  // Account for back button width (48) + padding
              right: 16.0,
              bottom: 16.0,
              // Ensure title stays below status bar
              top: statusBarHeight + 8,
            ),
            title: Text(
              temple.name,
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: lerpDouble(20, 16, t),
                shadows: const [
                  Shadow(
                    offset: Offset(0, 1),
                    blurRadius: 3.0,
                    color: Color.fromARGB(255, 0, 0, 0),
                  ),
                ],
              ),
              maxLines: 2,  // Allow two lines for longer temple names
            ),
            background: Stack(
              fit: StackFit.expand,
              children: [
                CachedImageWidget(
                  templeId: temple.id,
                  imageName: 'main.jpg',
                  fit: BoxFit.cover,
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withOpacity(0.7),
                        Colors.transparent,
                        Colors.transparent,
                        Colors.black.withOpacity(0.7),
                      ],
                      stops: const [0.0, 0.2, 0.7, 1.0],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
      backgroundColor: Theme.of(context).primaryColor,
      leading: Container(
        margin: EdgeInsets.only(
          left: 8,
          top: statusBarHeight + 8,  // Position back button below status bar
          right: 8,
          bottom: 8,
        ),
        decoration: BoxDecoration(
          color: Colors.black26,
          borderRadius: BorderRadius.circular(20),
        ),
        child: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
    );
  }

  Widget _buildOverviewSection() {
    return TempleSection(
      title: 'Overview',
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CachedImageWidget(
            templeId: temple.id,
            imageName: 'aerial.jpg',
            height: 200,
            width: double.infinity,
            fit: BoxFit.cover,
          ),
          const SizedBox(height: 16),
          Text(temple.significance.religious),
          const SizedBox(height: 16),
          _buildLocationInfo(),
          const SizedBox(height: 16),
          _buildNearbyLandmarks(),
          const SizedBox(height: 16),
          CachedImageWidget(
            templeId: temple.id,
            imageName: 'complex.jpg',
            height: 200,
            width: double.infinity,
            fit: BoxFit.cover,
          ),
        ],
      ),
    );
  }

  Widget _buildLocationInfo() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Location Details',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.location_on, size: 16),
                const SizedBox(width: 8),
                Expanded(child: Text(temple.location.address)),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.height, size: 16),
                const SizedBox(width: 8),
                Text('Elevation: ${temple.location.elevation}m'),
              ],
            ),
            if (temple.location.directionalSignificance.isNotEmpty) ...[
              const SizedBox(height: 16),
              const Text(
                'Directional Significance',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              ...temple.location.directionalSignificance.entries.map(
                (e) => Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${e.key}: ',
                        style: const TextStyle(fontWeight: FontWeight.w500),
                      ),
                      Expanded(child: Text(e.value)),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildNearbyLandmarks() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Nearby Landmarks',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children:
              temple.location.nearbyLandmarks
                  .map(
                    (landmark) => Chip(
                      label: Text(landmark),
                      backgroundColor: Colors.orange[50],
                      labelStyle: TextStyle(color: Colors.orange[800]),
                    ),
                  )
                  .toList(),
        ),
      ],
    );
  }

  Widget _buildArchitectureSection() {
    return TempleSection(
      title: 'Architecture',
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            temple.architecture.style,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 16),
          ...temple.architecture.mainStructures.map(
            (structure) => _buildStructureCard(structure),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.green[50],
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Icon(Icons.architecture, color: Colors.green[700]),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    temple.architecture.conservationStatus,
                    style: TextStyle(color: Colors.green[700]),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStructureCard(Structure structure) {
    final imageName =
        structure.name.toLowerCase().replaceAll(' ', '_') + '.jpg';
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              structure.name,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            CachedImageWidget(
              templeId: temple.id,
              imageName: imageName,
              height: 200,
              width: double.infinity,
              fit: BoxFit.cover,
            ),
            const SizedBox(height: 8),
            Text(structure.description),
            const SizedBox(height: 8),
            Text(
              'Significance: ${structure.significance}',
              style: const TextStyle(fontStyle: FontStyle.italic),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children:
                  structure.features
                      .map(
                        (feature) => Chip(
                          label: Text(feature),
                          backgroundColor: Colors.blue[50],
                          labelStyle: TextStyle(color: Colors.blue[800]),
                        ),
                      )
                      .toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDeitiesSection() {
    return TempleSection(
      title: 'Deities',
      content: Column(
        children:
            temple.deities
                .map(
                  (deity) => Card(
                    margin: const EdgeInsets.only(bottom: 16),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            deity.name,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          CachedImageWidget(
                            templeId: temple.id,
                            imageName:
                                'deity_${deity.name.toLowerCase().replaceAll(' ', '_')}.jpg',
                            height: 200,
                            width: double.infinity,
                            fit: BoxFit.cover,
                          ),
                          const SizedBox(height: 8),
                          Text(deity.description),
                          const SizedBox(height: 8),
                          Text(
                            'Significance: ${deity.significance}',
                            style: const TextStyle(fontStyle: FontStyle.italic),
                          ),
                          const SizedBox(height: 16),
                          _buildDeityForms(deity),
                          const SizedBox(height: 16),
                          _buildSpecialDays(deity),
                        ],
                      ),
                    ),
                  ),
                )
                .toList(),
      ),
    );
  }

  Widget _buildDeityForms(Deity deity) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Forms:', style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children:
              deity.forms
                  .map(
                    (form) => Chip(
                      label: Text(form),
                      backgroundColor: Colors.purple[50],
                      labelStyle: TextStyle(color: Colors.purple[800]),
                    ),
                  )
                  .toList(),
        ),
      ],
    );
  }

  Widget _buildSpecialDays(Deity deity) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Special Days:',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        ...deity.specialDays.entries.map(
          (entry) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${entry.key}: ',
                  style: const TextStyle(fontWeight: FontWeight.w500),
                ),
                Expanded(child: Text(entry.value)),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRitualsSection() {
    return TempleSection(
      title: 'Rituals & Practices',
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CachedImageWidget(
            templeId: temple.id,
            imageName: 'rituals.jpg',
            height: 200,
            width: double.infinity,
            fit: BoxFit.cover,
          ),
          const SizedBox(height: 16),
          for (var timing in temple.visitingInfo.timings.entries) ...[
            Text(
              '${timing.key.toUpperCase()}:',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            Text('${timing.value.open} - ${timing.value.close}'),
            if (timing.value.specialRituals.isNotEmpty) ...[
              const Text('Special Rituals:'),
              ...timing.value.specialRituals.map(
                (ritual) => Padding(
                  padding: const EdgeInsets.only(left: 16),
                  child: Row(
                    children: [
                      const Icon(Icons.circle, size: 8),
                      const SizedBox(width: 8),
                      Expanded(child: Text(ritual)),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),
          ],
        ],
      ),
    );
  }

  Widget _buildHistorySection() {
    return TempleSection(
      title: 'History',
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CachedImageWidget(
            templeId: temple.id,
            imageName: 'historical.jpg',
            height: 200,
            width: double.infinity,
            fit: BoxFit.cover,
          ),
          const SizedBox(height: 16),
          Text(temple.history.origin),
          const SizedBox(height: 24),
          const Text(
            'Key Events',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          ...temple.history.keyEvents.map(
            (event) => Card(
              margin: const EdgeInsets.only(bottom: 16),
              child: ListTile(
                title: Text(event.event),
                subtitle: Text('${event.date} - ${event.significance}'),
                leading: const Icon(Icons.history),
              ),
            ),
          ),
          const SizedBox(height: 24),
          _buildMythology(),
        ],
      ),
    );
  }

  Widget _buildMythology() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Mythology',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        ...temple.history.mythology.map(
          (myth) => Padding(
            padding: const EdgeInsets.only(left: 8, bottom: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.auto_stories, size: 20),
                const SizedBox(width: 8),
                Expanded(child: Text(myth)),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildVisitingInfoSection() {
    return TempleSection(
      title: 'Visiting Information',
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CachedImageWidget(
            templeId: temple.id,
            imageName: 'entrance.jpg',
            height: 200,
            width: double.infinity,
            fit: BoxFit.cover,
          ),
          const SizedBox(height: 16),
          _buildDressCode(),
          const SizedBox(height: 16),
          _buildGuidelines(),
          const SizedBox(height: 16),
          _buildAccessibility(),
        ],
      ),
    );
  }

  Widget _buildDressCode() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Dress Code',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            ...temple.visitingInfo.dressCode.entries.map(
              (entry) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.key.toUpperCase(),
                    style: const TextStyle(
                      fontWeight: FontWeight.w500,
                      color: Colors.grey,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...entry.value.map(
                    (rule) => Padding(
                      padding: const EdgeInsets.only(left: 8, bottom: 4),
                      child: Row(
                        children: [
                          const Icon(Icons.circle, size: 8),
                          const SizedBox(width: 8),
                          Expanded(child: Text(rule)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGuidelines() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Guidelines',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            ...temple.visitingInfo.guidelines.map(
              (guideline) => Padding(
                padding: const EdgeInsets.only(left: 8, bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.circle, size: 8),
                    const SizedBox(width: 8),
                    Expanded(child: Text(guideline)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAccessibility() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Accessibility',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            ...temple.visitingInfo.accessibility.entries.map(
              (entry) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _formatAccessibilityTitle(entry.key),
                    style: const TextStyle(
                      fontWeight: FontWeight.w500,
                      color: Colors.grey,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...entry.value.map(
                    (info) => Padding(
                      padding: const EdgeInsets.only(left: 8, bottom: 4),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.circle, size: 8),
                          const SizedBox(width: 8),
                          Expanded(child: Text(info)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSpecialFeaturesSection() {
    return TempleSection(
      title: 'Special Features',
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ...temple.significance.specialFeatures.map(
            (feature) => Card(
              margin: const EdgeInsets.only(bottom: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CachedImageWidget(
                    templeId: temple.id,
                    imageName:
                        'feature_${feature.toLowerCase().replaceAll(' ', '_')}.jpg',
                    height: 200,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      feature,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCommonQueriesSection() {
    return TempleSection(
      title: 'Common Queries',
      content: Column(
        children:
            temple.commonQueries
                .map(
                  (query) => Card(
                    margin: const EdgeInsets.only(bottom: 16),
                    child: ExpansionTile(
                      title: Text(
                        query.question,
                        style: const TextStyle(fontWeight: FontWeight.w500),
                      ),
                      subtitle: Text(
                        'Category: ${query.category}',
                        style: const TextStyle(fontSize: 12),
                      ),
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: Text(query.answer),
                        ),
                      ],
                    ),
                  ),
                )
                .toList(),
      ),
    );
  }

  String _formatAccessibilityTitle(String key) {
    return key
        .split('_')
        .map((word) => word[0].toUpperCase() + word.substring(1))
        .join(' ');
  }
}

class TempleSection extends StatelessWidget {
  final String title;
  final Widget content;

  const TempleSection({Key? key, required this.title, required this.content})
    : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          content,
          const SizedBox(height: 24),
          const Divider(),
        ],
      ),
    );
  }
}
