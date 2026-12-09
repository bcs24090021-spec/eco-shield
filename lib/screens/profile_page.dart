import 'package:flutter/material.dart';
import '../theme.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key, required this.signedIn, required this.onSignIn, required this.onSignOut, this.name = '', this.email = ''});
  final bool signedIn;
  final VoidCallback onSignIn;
  final VoidCallback onSignOut;
  final String name;
  final String email;
  @override Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(20), children: [const SizedBox(height: 16), CircleAvatar(radius: 38, backgroundColor: ink, child: Icon(signedIn ? Icons.person : Icons.person_outline, size: 38, color: lime)), const SizedBox(height: 14), Center(child: Text(signedIn ? name : 'Browsing as guest', style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800, color: ink))), Center(child: Text(signedIn ? email : 'Sign in to track submissions')), if (signedIn) const Padding(padding: EdgeInsets.only(top: 8), child: Center(child: Text('EcoShield member', style: TextStyle(color: muted)))), const SizedBox(height: 30), const ListTile(leading: Icon(Icons.download_done_outlined), title: Text('Offline data'), subtitle: Text('Guide and locations saved')), const ListTile(leading: Icon(Icons.info_outline), title: Text('About EcoShield Sibu')), const ListTile(leading: Icon(Icons.privacy_tip_outlined), title: Text('Privacy')), const SizedBox(height: 20), signedIn ? OutlinedButton(onPressed: onSignOut, child: const Text('Sign out')) : FilledButton(onPressed: onSignIn, child: const Text('Sign in or create account'))]);
}
