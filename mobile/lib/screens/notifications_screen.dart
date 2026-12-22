import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/notification_membre.dart';
import '../theme/app_colors.dart';
import '../theme/app_messages.dart';
import '../view_models/notifications_view_model.dart';

/// Écran Notifications (TS40), ouvert par la cloche de l'accueil.
///
/// Liste les notifications du membre, la plus récente d'abord. Celles qui
/// n'étaient pas encore lues sont en gras avec une pastille verte.
class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key, this.maintenant});

  /// Heure de référence pour « il y a 5 min » (tests).
  final DateTime Function()? maintenant;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<NotificationsViewModel>();
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        centerTitle: false,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Notifications',
              style: textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              'Vos alertes et rappels',
              style: textTheme.bodySmall?.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
      body: switch (vm.etat) {
        NotificationsEtat.chargement => const Center(
          child: CircularProgressIndicator(
            semanticsLabel: 'Chargement de vos notifications',
          ),
        ),
        NotificationsEtat.erreur => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ErrorMessage(vm.messageErreur ?? 'Une erreur est survenue.'),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: vm.charger,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Réessayer'),
                ),
              ],
            ),
          ),
        ),
        NotificationsEtat.succes when vm.notifications.isEmpty =>
          const _AucuneNotification(),
        NotificationsEtat.succes => RefreshIndicator(
          onRefresh: vm.charger,
          child: NotificationListener<ScrollNotification>(
            onNotification: (notification) {
              if (notification.metrics.extentAfter < 300) vm.chargerSuite();
              return false;
            },
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: vm.notifications.length + (vm.aUneSuite ? 1 : 0),
              separatorBuilder: (context, index) =>
                  const Divider(height: 1, indent: 16, endIndent: 16),
              itemBuilder: (context, index) {
                if (index == vm.notifications.length) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(8),
                      child: CircularProgressIndicator(),
                    ),
                  );
                }
                return LigneNotification(
                  notification: vm.notifications[index],
                  maintenant: (maintenant ?? DateTime.now)(),
                );
              },
            ),
          ),
        ),
      },
    );
  }
}

/// Aucune notification reçue.
class _AucuneNotification extends StatelessWidget {
  const _AucuneNotification();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.notifications_none,
              size: 56,
              color: AppColors.primary,
            ),
            const SizedBox(height: 16),
            Text(
              "Vous n'avez aucune notification.",
              textAlign: TextAlign.center,
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Les demandes de réservation, confirmations et rappels de '
              'trajet arriveront ici.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

/// Une notification : titre, texte et date. En gras si elle était non lue.
class LigneNotification extends StatelessWidget {
  const LigneNotification({
    super.key,
    required this.notification,
    required this.maintenant,
  });

  final NotificationMembre notification;
  final DateTime maintenant;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final nonLue = !notification.estLue;

    return Semantics(
      container: true,
      label: nonLue ? 'Nouvelle notification' : null,
      child: Container(
        color: nonLue ? AppColors.primaryLight : null,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const CircleAvatar(
              radius: 18,
              backgroundColor: AppColors.background,
              child: Icon(
                Icons.notifications_outlined,
                size: 20,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    notification.titre,
                    style: textTheme.bodyLarge?.copyWith(
                      fontWeight: nonLue ? FontWeight.bold : FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    notification.contenu,
                    style: textTheme.bodyMedium?.copyWith(
                      fontWeight: nonLue ? FontWeight.w600 : FontWeight.normal,
                      color: nonLue
                          ? AppColors.textPrimary
                          : AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    quand(notification.dateEnvoi, maintenant),
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            if (nonLue)
              const Padding(
                padding: EdgeInsets.only(left: 8, top: 6),
                child: CircleAvatar(
                  radius: 4,
                  backgroundColor: AppColors.primary,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// « À l'instant », « Il y a 5 min », « Il y a 3 h », « Hier » ou « 18/12 ».
String quand(DateTime date, DateTime maintenant) {
  final ecart = maintenant.difference(date);
  if (ecart.inMinutes < 1) return "À l'instant";
  if (ecart.inHours < 1) return 'Il y a ${ecart.inMinutes} min';
  final jour = DateTime(date.year, date.month, date.day);
  final aujourdhui = DateTime(
    maintenant.year,
    maintenant.month,
    maintenant.day,
  );
  final jours = aujourdhui.difference(jour).inDays;
  if (jours == 0) return 'Il y a ${ecart.inHours} h';
  if (jours == 1) return 'Hier';
  String deux(int n) => n.toString().padLeft(2, '0');
  return '${deux(date.day)}/${deux(date.month)}';
}
