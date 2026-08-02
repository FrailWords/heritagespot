import 'package:flutter/material.dart';

import '../mixins/language_change_handler_mixin.dart';
import '../theme/heritage_theme.dart';
import '../widgets/heritage_sites_list_view.dart';

class NearMeTabScreen extends StatefulWidget {
  final ScrollController? scrollController;

  const NearMeTabScreen({super.key, this.scrollController});

  @override
  _NearMeTabScreenState createState() => _NearMeTabScreenState();
}

class _NearMeTabScreenState extends State<NearMeTabScreen>
    with LanguageChangeHandlerMixin {
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    initializeLanguageHandler();
  }

  @override
  void dispose() {
    disposeLanguageHandler();
    super.dispose();
  }

  @override
  void onLanguageChanged(String newLanguageCode) {
    // The HeritageSitesListView will handle its own language changes
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return HeritageSitesListView(
      scrollController: widget.scrollController,
      mode: SiteListMode.nearby,
      heroTagPrefix: 'near_me',
      header: Container(
        color: Colors.white,
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              getLocalizedString('near_me'),
              style: HeritageTheme.headingSmall,
            ),
            const SizedBox(height: 8),
            Text(
              getLocalizedString('showing_nearby_sites'),
              style: HeritageTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
}
