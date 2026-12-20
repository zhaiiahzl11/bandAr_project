import 'package:flutter/material.dart';

/// Kept so hot reload can update an already running session.
class AdminHomeModuleView extends StatelessWidget {
  const AdminHomeModuleView({
    super.key,
    required this.location,
    required this.child,
  });

  final String location;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return child;
  }
}
