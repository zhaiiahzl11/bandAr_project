import 'package:flutter/material.dart';

import 'browse_studios_view.dart';

/// Musician landing screen. Browse Studios is the home experience.
class MusicianHomeView extends StatelessWidget {
  const MusicianHomeView({super.key});

  @override
  Widget build(BuildContext context) {
    return const BrowseStudiosView(isHome: true);
  }
}
