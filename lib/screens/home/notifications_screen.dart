import 'package:material_ui/material_ui.dart';
import '../../models/social.dart';
import '../../services/formatters.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../activity/activity_detail_screen.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = VoltRunScope.of(context);
    final p = VoltPalette.of(context);
    final items = state.notifications;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          if (state.unreadNotificationsCount > 0)
            TextButton(
              onPressed: state.markAllNotificationsRead,
              child: Text(
                'Mark All Read',
                style: TextStyle(color: p.accent, fontWeight: FontWeight.w700),
              ),
            ),
        ],
      ),
      body: ListView.separated(
        itemCount: items.length,
        separatorBuilder: (_, _) => Divider(height: 1, color: p.border),
        itemBuilder: (context, i) {
          final n = items[i];
          final (icon, color) = switch (n.type) {
            NotificationType.kudos => (Icons.thumb_up_rounded, AppColors.volt),
            NotificationType.comment => (Icons.chat_bubble_rounded, AppColors.cyan),
            NotificationType.kom => (Icons.workspace_premium_rounded, AppColors.gold),
            NotificationType.pr => (Icons.military_tech_rounded, AppColors.volt),
            NotificationType.challenge => (Icons.emoji_events_rounded, AppColors.emerald),
            NotificationType.club => (Icons.groups_rounded, AppColors.coral),
          };
          return ListTile(
            tileColor: n.isRead ? p.card : p.accent.withValues(alpha: 0.06),
            leading: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.16),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            title: Text(
              n.title,
              style: TextStyle(
                fontWeight: n.isRead ? FontWeight.w600 : FontWeight.w800,
                fontSize: 14,
              ),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 2),
                Text(n.body, style: TextStyle(color: p.textSecondary, fontSize: 12.5)),
                const SizedBox(height: 4),
                Text(
                  Formatters.shortTimeAgo(n.createdAt),
                  style: TextStyle(color: p.textTertiary, fontSize: 11),
                ),
              ],
            ),
            onTap: n.relatedActivityId != null
                ? () => Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            ActivityDetailScreen(activityId: n.relatedActivityId!),
                      ),
                    )
                : null,
          );
        },
      ),
    );
  }
}
