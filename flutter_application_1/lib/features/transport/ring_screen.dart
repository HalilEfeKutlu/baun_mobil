import 'package:flutter/material.dart';

import '../shared/feature_empty_state.dart';

class RingScreen extends StatelessWidget {
  const RingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const FeatureEmptyState(
      icon: Icons.directions_bus_outlined,
      title: 'Kampüs İçi Ring',
      message: 'Ekip tarafından eklenen sefer saatleri ve duraklar burada listelenecek.',
    );
  }
}
