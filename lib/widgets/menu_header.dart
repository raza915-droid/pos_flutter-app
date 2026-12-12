import 'package:flutter/material.dart';
import 'package:pos_flutter_app/models/menu_section.dart';

class MenuHeader extends StatelessWidget {
  final MenuSection section;

  const MenuHeader({
    super.key,
    required this.section,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      // 1. DECREASED PADDING: reduced vertical from 20 to 10
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            section.color.withValues(alpha: 0.18),
            section.color.withValues(alpha: 0.08),
            Colors.white,
          ],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(18),
        ),
        boxShadow: [
          BoxShadow(
            color: section.color.withValues(alpha: 0.08),
            blurRadius: 18,
            offset: const Offset(0, 10),
          ),
        ],
        border: Border(
          left: BorderSide(color: section.color, width: 5),
        ),
      ),
      child: Row(
        children: [
          Container(
            // 2. SMALLER ICON CONTAINER: reduced from 52x52 to 36x36
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: section.color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10), // adjusted radius to match
            ),
            child: Icon(
              section.icon,
              color: section.color,
              // 3. SMALLER ICON: reduced from 28 to 20
              size: 20,
            ),
          ),
          const SizedBox(width: 12), // 4. REDUCED SPACING: from 16 to 12
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  section.title,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    // 5. SMALLER TITLE: reduced from 24 to 18
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: section.color,
                  ),
                ),
                Text(
                  'Manage ${section.title.toLowerCase()} with a clearer workflow',
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    // 6. SMALLER SUBTITLE: reduced from 13 to 11
                    fontSize: 11,
                    color: Color(0xff526071),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            // 7. SMALLER BADGE PADDING: reduced from 10x6 to 8x4
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.75),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              'Active',
              style: TextStyle(
                color: section.color,
                fontWeight: FontWeight.w700,
                // 8. SMALLER BADGE TEXT: explicit size 11
                fontSize: 11,
              ),
            ),
          ),
        ],
      ),
    );
  }
}