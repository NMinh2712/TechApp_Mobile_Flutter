import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:project_prm/models/models.dart';
import 'package:project_prm/providers/app_providers.dart';
import 'package:project_prm/screens/chat_detail_screen.dart';

class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key});

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadNotifications());
    _refreshTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      _loadNotifications();
    });
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadNotifications() async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final notifProvider = Provider.of<NotificationProvider>(
      context,
      listen: false,
    );
    if (auth.user == null) return;
    await notifProvider.load(auth.user!.id!);
  }

  void _onNotificationTap(AppNotification notif) async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final notifProvider = Provider.of<NotificationProvider>(
      context,
      listen: false,
    );
    if (auth.user == null) return;

    // Mark as read
    if (notif.id != null) {
      await notifProvider.markAsRead(notif.id!, auth.user!.id!);
    }

    // Navigate based on type
    if (notif.type == 'chat' && notif.relatedId != null) {
      final chatProvider = Provider.of<ChatProvider>(context, listen: false);
      final users = await chatProvider.getAvailableChatUsers(
        auth.user!.id!,
        auth.user!.role,
      );
      final otherUser = users.where((u) => u.id == notif.relatedId).toList();
      if (otherUser.isNotEmpty && mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ChatDetailScreen(otherUser: otherUser.first),
          ),
        );
      }
    }
  }

  IconData _notifIcon(String type) {
    switch (type) {
      case 'chat':
        return Icons.chat_bubble;
      case 'order':
        return Icons.receipt_long;
      case 'system':
        return Icons.info;
      default:
        return Icons.notifications;
    }
  }

  Color _notifColor(String type) {
    switch (type) {
      case 'chat':
        return const Color(0xFF1565C0);
      case 'order':
        return const Color(0xFFE65100);
      case 'system':
        return const Color(0xFF43A047);
      default:
        return Colors.grey;
    }
  }

  String _formatTime(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inHours < 1) return '${diff.inMinutes}m ago';
    if (diff.inDays < 1) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return '${dt.day}/${dt.month}/${dt.year}';
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context, listen: false);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          Consumer<NotificationProvider>(
            builder: (_, provider, __) {
              if (provider.unreadCount == 0) return const SizedBox.shrink();
              return TextButton.icon(
                onPressed: () async {
                  if (auth.user != null) {
                    await provider.markAllAsRead(auth.user!.id!);
                  }
                },
                icon: const Icon(Icons.done_all, size: 18),
                label: const Text('Read all'),
              );
            },
          ),
        ],
      ),
      body: Consumer<NotificationProvider>(
        builder: (_, provider, __) {
          final notifications = provider.notifications;
          if (notifications.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.notifications_none, size: 64, color: Colors.grey),
                  SizedBox(height: 16),
                  Text(
                    'No notifications',
                    style: TextStyle(fontSize: 16, color: Colors.grey),
                  ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: _loadNotifications,
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
              itemCount: notifications.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, i) {
                final notif = notifications[i];
                final isUnread = notif.isRead == 0;

                return Dismissible(
                  key: Key('notif_${notif.id}'),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 16),
                    color: Colors.red,
                    child: const Icon(Icons.delete, color: Colors.white),
                  ),
                  onDismissed: (_) {
                    if (notif.id != null && auth.user != null) {
                      provider.delete(notif.id!, auth.user!.id!);
                    }
                  },
                  child: Material(
                    color: isUnread
                        ? _notifColor(notif.type).withValues(alpha: 0.06)
                        : Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                      leading: CircleAvatar(
                        radius: 24,
                        backgroundColor: _notifColor(
                          notif.type,
                        ).withValues(alpha: 0.15),
                        child: Icon(
                          _notifIcon(notif.type),
                          color: _notifColor(notif.type),
                          size: 20,
                        ),
                      ),
                      title: Text(
                        notif.title,
                        style: TextStyle(
                          fontWeight: isUnread
                              ? FontWeight.w700
                              : FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 4),
                          Text(
                            notif.body,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.grey.shade700,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _formatTime(notif.createdAt),
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey.shade500,
                            ),
                          ),
                        ],
                      ),
                      trailing: isUnread
                          ? Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(
                                color: _notifColor(notif.type),
                                shape: BoxShape.circle,
                              ),
                            )
                          : null,
                      onTap: () => _onNotificationTap(notif),
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
