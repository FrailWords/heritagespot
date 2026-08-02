import 'package:flutter/material.dart';

import '../mixins/language_change_handler_mixin.dart';
import '../widgets/heritage_sites_list_view.dart';

class HomeTabScreen extends StatefulWidget {
  final ScrollController? scrollController;

  const HomeTabScreen({super.key, this.scrollController});

  @override
  _HomeTabScreenState createState() => _HomeTabScreenState();
}

class _HomeTabScreenState extends State<HomeTabScreen>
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
      mode: SiteListMode.all,
      heroTagPrefix: 'home_tab',
    );
  }
}
