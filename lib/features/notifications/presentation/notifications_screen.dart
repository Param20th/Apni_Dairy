import 'package:apni_dairy/core/localization/localized_text.dart';
import 'package:apni_dairy/core/theme/app_colors.dart';
import 'package:apni_dairy/core/theme/app_tokens.dart';
import 'package:apni_dairy/core/widgets/app_state_views.dart';
import 'package:apni_dairy/core/widgets/responsive_page.dart';
import 'package:apni_dairy/features/notifications/application/notification_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifications = ref.watch(customerNotificationsProvider);
    final unread =
        notifications.valueOrNull?.where((item) => !item.read).toList() ??
        const [];
    return Scaffold(
      appBar: AppBar(
        title: Text(context.copy(hi: 'सूचनाएँ', en: 'Notifications')),
        actions: [
          if (unread.isNotEmpty)
            TextButton(
              onPressed: () async {
                await ref
                    .read(notificationsRepositoryProvider)
                    .markAllRead(unread.map((e) => e.id));
                ref.invalidate(customerNotificationsProvider);
              },
              child: Text(context.copy(hi: 'सब पढ़ा', en: 'Mark all read')),
            ),
        ],
      ),
      body: notifications.when(
        loading: () => LoadingState(
          label: context.copy(
            hi: 'सूचनाएँ लोड हो रही हैं…',
            en: 'Loading notifications…',
          ),
        ),
        error: (_, _) => ErrorState(
          title: context.copy(
            hi: 'सूचनाएँ नहीं खुल सकीं',
            en: 'Notifications could not open',
          ),
          message: context.copy(
            hi: 'इंटरनेट जाँचें और दोबारा कोशिश करें।',
            en: 'Check your connection and try again.',
          ),
          onRetry: () => ref.invalidate(customerNotificationsProvider),
        ),
        data: (items) => ResponsivePage(
          child: items.isEmpty
              ? EmptyState(
                  title: context.copy(
                    hi: 'अभी कोई सूचना नहीं है',
                    en: 'No notifications yet',
                  ),
                  message: context.copy(
                    hi: 'महत्वपूर्ण ऑर्डर अपडेट यहाँ दिखाई देंगे।',
                    en: 'Important order updates will appear here.',
                  ),
                  icon: Icons.notifications_none,
                )
              : ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: items.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppSpacing.xs),
                  itemBuilder: (context, index) {
                    final item = items[index];
                    final hindi = !context.isEnglish;
                    return Card(
                      color: item.read ? null : AppColors.lightGreen,
                      child: ListTile(
                        minTileHeight: 72,
                        leading: Icon(
                          item.relatedOrderId == null
                              ? Icons.campaign_outlined
                              : Icons.local_shipping_outlined,
                          color: AppColors.primaryGreen,
                        ),
                        title: Text(
                          hindi && item.titleHi?.trim().isNotEmpty == true
                              ? item.titleHi!
                              : item.title,
                        ),
                        subtitle: Text(
                          '${hindi && item.bodyHi?.trim().isNotEmpty == true ? item.bodyHi! : item.body}\n${DateFormat('d MMM, h:mm a').format(item.createdAt)}',
                        ),
                        isThreeLine: true,
                        trailing: item.read
                            ? null
                            : const Icon(
                                Icons.circle,
                                size: 10,
                                color: AppColors.primaryGreen,
                              ),
                        onTap: () async {
                          if (!item.read) {
                            await ref
                                .read(notificationsRepositoryProvider)
                                .markRead(item.id);
                            ref.invalidate(customerNotificationsProvider);
                          }
                          if (item.relatedOrderId != null && context.mounted) {
                            context.push('/orders/${item.relatedOrderId}');
                          }
                        },
                      ),
                    );
                  },
                ),
        ),
      ),
    );
  }
}
