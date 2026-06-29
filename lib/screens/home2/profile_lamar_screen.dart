import 'package:flutter/material.dart';

import '../home/profile_screen.dart';

class ProfileLamarScreen extends StatelessWidget {
  final Map<String, dynamic> pelamar;

  const ProfileLamarScreen({super.key, required this.pelamar});

  @override
  Widget build(BuildContext context) {
    final userId = pelamar['user_id']?.toString();
    if (userId == null || userId.isEmpty) {
      return const Scaffold(
        body: Center(child: Text('Profil pelamar tidak ditemukan')),
      );
    }

    return ProfileScreen(
      userId: userId,
      readOnly: true,
      appBarTitle: 'Profil Pelamar',
    );
  }
}
