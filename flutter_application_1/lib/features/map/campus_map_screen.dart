import 'package:flutter/material.dart';

import '../shared/feature_empty_state.dart';

class CampusMapScreen extends StatelessWidget {
  const CampusMapScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const FeatureEmptyState(
      icon: Icons.map_outlined,
      title: 'Kampüs Haritası',
      message: 'Yerleşke ve hizmet noktaları için harita altyapısı sonraki adımda eklenecek.',
    );
  }
}
