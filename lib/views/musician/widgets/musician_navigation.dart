import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../musician_edit_profile_view.dart';
import '../musician_settings_view.dart';

/// Opens musician account pages on the root navigator so they are not lost
/// inside the profile shell branch.
Future<void> openMusicianEditProfile(BuildContext context) {
  return Navigator.of(context, rootNavigator: true).push<void>(
    MaterialPageRoute<void>(
      builder: (BuildContext context) => const MusicianEditProfileView(),
    ),
  );
}

Future<void> openMusicianSettings(BuildContext context) {
  return Navigator.of(context, rootNavigator: true).push<void>(
    MaterialPageRoute<void>(
      builder: (BuildContext context) => const MusicianSettingsView(),
    ),
  );
}

void closeMusicianPage(BuildContext context) {
  final NavigatorState navigator = Navigator.of(context);
  if (navigator.canPop()) {
    navigator.pop();
    return;
  }
  if (context.canPop()) {
    context.pop();
  }
}
