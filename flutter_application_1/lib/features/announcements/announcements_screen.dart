import 'package:flutter/material.dart';

import '../shared/feature_empty_state.dart';

class AnnouncementsScreen extends StatelessWidget {
  const AnnouncementsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const FeatureEmptyState(
      icon: Icons.campaign_outlined,
      title: 'Duyurular',
      message: 'Üniversite ve fakülte duyuruları resmî kaynaklara bağlandığında burada görünecek.',
    );
  }
}
