import 'dart:async';

import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_theme.dart';

/// Message d'erreur affiché dans un écran (formulaire, chargement raté...).
class ErrorMessage extends StatelessWidget {
  const ErrorMessage(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: AppColors.error, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              // Texte foncé : le rouge sur ce fond rose n'atteint pas 4,5:1.
              style: const TextStyle(color: AppColors.textPrimary),
            ),
          ),
        ],
      ),
    );
  }
}

/// Message de réussite affiché dans un écran. Lu à voix haute par TalkBack.
class SuccessMessage extends StatelessWidget {
  const SuccessMessage(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(AppTheme.radius),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.check_circle_outline,
              color: AppColors.white,
              size: 20,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(color: AppColors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Message qui disparait tout seul au bout de [duree] (bandeau de
/// déconnexion, confirmation...). [onFin] est appelé une fois caché.
class MessageTemporaire extends StatefulWidget {
  const MessageTemporaire({
    super.key,
    required this.child,
    this.duree = dureeParDefaut,
    this.onFin,
  });

  static const dureeParDefaut = Duration(seconds: 4);

  final Widget child;
  final Duration duree;
  final VoidCallback? onFin;

  @override
  State<MessageTemporaire> createState() => _MessageTemporaireState();
}

class _MessageTemporaireState extends State<MessageTemporaire> {
  static const _fondu = Duration(milliseconds: 300);

  Timer? _timer;
  bool _visible = true;
  bool _cache = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(widget.duree, () {
      if (mounted) setState(() => _visible = false);
    });
  }

  @override
  void dispose() {
    // sinon le timer tourne encore apres la fermeture de l'ecran
    _timer?.cancel();
    super.dispose();
  }

  void _finFondu() {
    if (_visible || _cache) return;
    setState(() => _cache = true);
    widget.onFin?.call();
  }

  @override
  Widget build(BuildContext context) {
    if (_cache) return const SizedBox.shrink();
    return AnimatedOpacity(
      opacity: _visible ? 1 : 0,
      duration: _fondu,
      onEnd: _finFondu,
      child: widget.child,
    );
  }
}

/// Messages temporaires affichés en bas de l'écran.
abstract final class AppSnackBar {
  /// Durée d'affichage : un message court se lit en 3 secondes.
  static const duree = Duration(seconds: 3);

  /// Message neutre (fonction pas encore disponible...).
  static void info(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(duration: duree, content: Text(message)));
  }

  static void erreur(BuildContext context, String message) =>
      _afficher(context, message, AppColors.error, Icons.error_outline);

  static void succes(BuildContext context, String message) => _afficher(
    context,
    message,
    AppColors.primary,
    Icons.check_circle_outline,
  );

  static void _afficher(
    BuildContext context,
    String message,
    Color couleur,
    IconData icone,
  ) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: duree,
          backgroundColor: couleur,
          content: Row(
            children: [
              Icon(icone, color: AppColors.white),
              const SizedBox(width: 8),
              Expanded(child: Text(message)),
            ],
          ),
        ),
      );
  }
}
