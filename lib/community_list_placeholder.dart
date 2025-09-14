import 'package:flutter/material.dart';

class CommunityListPlaceholder extends StatelessWidget {
  const CommunityListPlaceholder({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: Text('Logged in! Community list will come next')),
    );
  }
}
