import 'package:flutter/material.dart';
import '../models/temple.dart';

class TempleDetailScreen extends StatelessWidget {
  final Temple temple;

  const TempleDetailScreen({Key? key, required this.temple}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          _buildAppBar(),
          SliverList(
            delegate: SliverChildListDelegate([
              _buildOverviewSection(),
              _buildArchitectureSection(),
              _buildDeitiesSection(),
              _buildRitualsSection(),
              _buildHistorySection(),
              _buildVisitingInfoSection(),
              _buildSpecialFeaturesSection(),
            ]),
          ),
        ],
      ),
    );
  }

  Widget _buildAppBar() {
    return SliverAppBar(
      expandedHeight: 200.0,
      pinned: true,
      flexibleSpace: FlexibleSpaceBar(
        title: Text(temple.name),
        background: Image.asset(
          'assets/images/${temple.id}/main.jpg',
          fit: BoxFit.cover,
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
          Image.asset('assets/images/${temple.id}/aerial.jpg'),
          const SizedBox(height: 16),
          Text(temple.fullData!['significance']['religious']),
          const SizedBox(height: 16),
          Image.asset('assets/images/${temple.id}/complex.jpg'),
          const SizedBox(height: 16),
          Text(temple.location.address),
        ],
      ),
    );
  }

  Widget _buildArchitectureSection() {
    final architecture = temple.fullData!['architecture'];
    return TempleSection(
      title: 'Architecture',
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(architecture['style']),
          const SizedBox(height: 16),
          for (var structure in architecture['main_structures']) ...[
            Text(structure['name'], style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Image.asset('assets/images/${temple.id}/${_getStructureImageName(structure['name'])}.jpg'),
            const SizedBox(height: 8),
            Text(structure['description']),
            const SizedBox(height: 16),
          ],
        ],
      ),
    );
  }

  Widget _buildDeitiesSection() {
    final deities = temple.fullData!['deities'];
    return TempleSection(
      title: 'Deities',
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var deity in deities) ...[
            Text(deity['name'], style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Image.asset('assets/images/${temple.id}/${_getDeityImageName(deity['name'])}.jpg'),
            const SizedBox(height: 8),
            Text(deity['description']),
            Text('Significance: ${deity['significance']}'),
            const SizedBox(height: 16),
          ],
        ],
      ),
    );
  }

  Widget _buildRitualsSection() {
    return TempleSection(
      title: 'Rituals & Practices',
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Image.asset('assets/images/${temple.id}/rituals.jpg'),
          const SizedBox(height: 16),
          for (var timing in temple.fullData!['visiting_info']['timings'].entries) ...[
            Text('${timing.key.toUpperCase()}:',
                style: const TextStyle(fontWeight: FontWeight.bold)),
            Text('${timing.value['open']} - ${timing.value['close']}'),
            Text('Special Rituals:'),
            ...timing.value['special_rituals'].map((ritual) => Text('• $ritual')),
            const SizedBox(height: 16),
          ],
        ],
      ),
    );
  }

  Widget _buildHistorySection() {
    final history = temple.fullData!['history'];
    return TempleSection(
      title: 'History',
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Image.asset('assets/images/${temple.id}/historical.jpg'),
          const SizedBox(height: 16),
          Text(history['origin']),
          const SizedBox(height: 16),
          Text('Key Events:', style: const TextStyle(fontWeight: FontWeight.bold)),
          for (var event in history['key_events']) ...[
            ListTile(
              title: Text(event['event']),
              subtitle: Text('${event['date']} - ${event['significance']}'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildVisitingInfoSection() {
    final visitingInfo = temple.fullData!['visiting_info'];
    return TempleSection(
      title: 'Visiting Information',
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Image.asset('assets/images/${temple.id}/entrance.jpg'),
          const SizedBox(height: 16),
          Text('Dress Code:', style: const TextStyle(fontWeight: FontWeight.bold)),
          _buildDressCodeSection(visitingInfo['dress_code']),
          const SizedBox(height: 16),
          Text('Guidelines:', style: const TextStyle(fontWeight: FontWeight.bold)),
          ...visitingInfo['guidelines'].map((guideline) => Text('• $guideline')),
        ],
      ),
    );
  }

  Widget _buildSpecialFeaturesSection() {
    final features = temple.fullData!['significance']['special_features'];
    return TempleSection(
      title: 'Special Features',
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var feature in features) ...[
            Text(feature, style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Image.asset('assets/images/${temple.id}/${_getFeatureImageName(feature)}.jpg'),
            const SizedBox(height: 16),
          ],
        ],
      ),
    );
  }

  Widget _buildDressCodeSection(Map<String, dynamic> dressCode) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Image.asset('assets/images/${temple.id}/dress_code.jpg'),
        const SizedBox(height: 16),
        for (var category in dressCode.entries) ...[
          Text('${category.key}:', style: const TextStyle(fontWeight: FontWeight.bold)),
          ...category.value.map((rule) => Text('• $rule')),
          const SizedBox(height: 8),
        ],
      ],
    );
  }

  String _getStructureImageName(String structureName) {
    return structureName.toLowerCase().replaceAll(' ', '_');
  }

  String _getDeityImageName(String deityName) {
    return 'deity_${deityName.toLowerCase().replaceAll(' ', '_')}';
  }

  String _getFeatureImageName(String feature) {
    return 'feature_${feature.toLowerCase().replaceAll(' ', '_')}';
  }
}

class TempleSection extends StatelessWidget {
  final String title;
  final Widget content;

  const TempleSection({
    Key? key,
    required this.title,
    required this.content,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.titleLarge,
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