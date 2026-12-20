import 'package:flutter/material.dart';

import '../musician/widgets/musician_navigation.dart';
import '../settings/account_settings_view.dart';

class MusicianSettingsView extends StatelessWidget {
  const MusicianSettingsView({super.key});

  @override
  Widget build(BuildContext context) {
    return AccountSettingsView(
      showEditProfile: true,
      onBack: () => closeMusicianPage(context),
    );
  }
}
