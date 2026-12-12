import 'package:flutter/material.dart';
import 'package:pos_flutter_app/models/user.dart';

class UserProfileAvatar extends StatelessWidget {
  final double radius;

  const UserProfileAvatar({super.key, this.radius = 24});

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: radius,
      backgroundColor: const Color(0xffe8effa),
      child: Icon(
        Icons.person,
        size: radius * 1.3,
        color: const Color(0xff123b73),
        semanticLabel: 'Default profile picture',
      ),
    );
  }
}

enum _ProfileAction { viewProfile, logoff }

class UserProfileMenu extends StatelessWidget {
  final User? user;
  final VoidCallback onViewProfile;
  final VoidCallback onLogoff;
  final bool loggingOff;

  const UserProfileMenu({
    super.key,
    required this.user,
    required this.onViewProfile,
    required this.onLogoff,
    this.loggingOff = false,
  });

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<_ProfileAction>(
      tooltip: 'User menu',
      enabled: !loggingOff,
      position: PopupMenuPosition.under,
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      constraints: const BoxConstraints(minWidth: 280, maxWidth: 300),
      onSelected: (action) {
        switch (action) {
          case _ProfileAction.viewProfile:
            onViewProfile();
            break;
          case _ProfileAction.logoff:
            onLogoff();
            break;
        }
      },
      itemBuilder: (context) => [
        PopupMenuItem<_ProfileAction>(
          enabled: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: [
                const UserProfileAvatar(),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user?.username ?? 'Guest',
                        style: const TextStyle(
                          color: Color(0xff26334d),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        user?.email ?? 'Not logged in',
                        style: const TextStyle(color: Colors.grey),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const PopupMenuDivider(),
        if (user != null)
          const PopupMenuItem(
            value: _ProfileAction.viewProfile,
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.account_circle_outlined),
              title: Text('View Profile'),
            ),
          ),
        const PopupMenuDivider(),
        const PopupMenuItem(
          value: _ProfileAction.logoff,
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.power_settings_new),
            title: Text('Logoff'),
          ),
        ),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (MediaQuery.of(context).size.width >= 600) ...[
              SizedBox(
                width: 140,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      user?.username ?? 'Guest',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white),
                    ),
                    Text(
                      loggingOff
                          ? 'Logging off...'
                          : user == null
                              ? 'Not logged in'
                              : 'Logged in',
                      style: const TextStyle(
                        color: Color(0xffdbeafe),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
            ],
            const UserProfileAvatar(radius: 20),
            const Icon(Icons.expand_more, color: Colors.white),
          ],
        ),
      ),
    );
  }
}
