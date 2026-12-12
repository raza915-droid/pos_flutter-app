import 'package:flutter/material.dart';
import 'package:pos_flutter_app/pages/business_management_page.dart';
import 'package:pos_flutter_app/utils/responsive.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  bool _notificationsEnabled = true;
  bool _darkModeEnabled = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: ListView(
            padding: Responsive.pagePadding(context),
            children: [
              ListTile(
                title: const Text('Settings'),
                subtitle: const Text('Configure your POS application'),
              ),
              const Divider(),
              ListTile(
                title: const Text('Enable Notifications'),
                trailing: Switch(
                  value: _notificationsEnabled,
                  onChanged: (value) {
                    setState(() {
                      _notificationsEnabled = value;
                    });
                  },
                ),
              ),
              ListTile(
                title: const Text('Dark Mode'),
                trailing: Switch(
                  value: _darkModeEnabled,
                  onChanged: (value) {
                    setState(() {
                      _darkModeEnabled = value;
                    });
                  },
                ),
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.business),
                title: const Text('Business'),
                subtitle:
                    const Text('Manage businesses and active business context'),
                trailing: const Icon(Icons.arrow_forward),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const BusinessManagementPage(),
                    ),
                  );
                },
              ),
              const Divider(),
              ListTile(
                title: const Text('About'),
                subtitle: const Text('POS Application v1.0.0'),
                onTap: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('POS Application v1.0.0')),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
