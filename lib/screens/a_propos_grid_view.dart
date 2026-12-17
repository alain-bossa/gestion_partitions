// ignore: deprecated_member_use
import 'package:flutter/material.dart';

enum HelpTopic {
  scores,
  setlists,
  collections,
  backupSync,
}

class AProposGridView extends StatelessWidget {
  const AProposGridView({
    super.key,
    this.onSelectHelp,
    this.onSelectAbout,
    this.appVersion = '1.0.0',
  });

  final ValueChanged<HelpTopic>? onSelectHelp;
  final VoidCallback? onSelectAbout;
  final String appVersion;

  @override
  Widget build(BuildContext context) {
    final items = <_HelpGridItem>[
      _HelpGridItem(
        title: 'Aide sur les partitions',
        subtitle:
        'Import, lecture sans veille, pages, annotations, audio et métronome',
        icon: Icons.music_note_rounded,
        onTap: () => _handleHelp(context, HelpTopic.scores),
      ),
      _HelpGridItem(
        title: 'Aide sur les listes',
        subtitle:
        'Créer, ordonner, enchaîner et exporter vos listes avec leurs partitions',
        icon: Icons.queue_music_rounded,
        onTap: () => _handleHelp(context, HelpTopic.setlists),
      ),
      _HelpGridItem(
        title: 'Aide sur les collections',
        subtitle: 'Structurer, filtrer et retrouver votre répertoire par thème',
        icon: Icons.collections_bookmark_rounded,
        onTap: () => _handleHelp(context, HelpTopic.collections),
      ),
      _HelpGridItem(
        title: 'Sauvegarde et échange',
        subtitle:
        'Sauvegarde complète, fusion sans effacer, doublons et transfert ZIP',
        icon: Icons.settings_backup_restore_rounded,
        onTap: () => _handleHelp(context, HelpTopic.backupSync),
      ),
      _HelpGridItem(
        title: 'À propos',
        subtitle: 'Présentation de Gestion Partitions, version et outils',
        icon: Icons.info_outline_rounded,
        onTap: () => _handleAbout(context),
      ),
    ];

    final width = MediaQuery.sizeOf(context).width;
    final crossAxisCount = width >= 720 ? 2 : 1;

    return GridView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: items.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: width >= 720 ? 2.5 : 3.0,
      ),
      itemBuilder: (context, index) {
        return _HelpTileCard(item: items[index]);
      },
    );
  }

  void _handleHelp(BuildContext context, HelpTopic topic) {
    if (onSelectHelp != null) {
      onSelectHelp!(topic);
      return;
    }

    final guide = switch (topic) {
      HelpTopic.scores => _buildScoresHelp(),
      HelpTopic.setlists => _buildSetlistsHelp(),
      HelpTopic.collections => _buildCollectionsHelp(),
      HelpTopic.backupSync => _buildBackupSyncHelp(),
    };

    _showGuideSheet(context, guide: guide);
  }

  void _handleAbout(BuildContext context) {
    if (onSelectAbout != null) {
      onSelectAbout!();
      return;
    }

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) {
        final theme = Theme.of(context);
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.65,
          minChildSize: 0.4,
          maxChildSize: 0.9,
          builder: (context, scrollController) {
            return ListView(
              controller: scrollController,
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
              children: [
                Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        Icons.library_music_rounded,
                        color: theme.colorScheme.onPrimaryContainer,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Gestion Partitions',
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            'Version $appVersion  ©AC 2026',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Text(
                  '\nGestion Partitions est un outil dédié aux musiciens pour '
                      'centraliser, annoter, répéter et jouer leurs morceaux à '
                      'partir de partitions PDF, images ou grilles ChordPro.'
                      '\n==> Conception et mise au point : Alain Cressot'
                      '\n==> Codage et expertise : Gemini pour la majeure partie et Claude pour le reste.',
                ),
                const SizedBox(height: 20),
                Text(
                  'Fonctionnalités clés',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                const _BulletLine(
                  'Lecture souple et continue : page unique, double page, demi-page ou défilement continu, avec maintien de l’écran actif sur tablette et Web.',
                ),
                const _BulletLine(
                  'Travail musical : annotations manuscrites, tampons, métronome, transposition ChordPro et boucle audio A-B.',
                ),
                const _BulletLine(
                  'Organisation et échange : réorganisation et rognage non destructifs des pages, listes exportables avec leurs partitions, collections, fusion de sauvegardes ZIP avec gestion des doublons et restauration complète.',
                ),
                const SizedBox(height: 20),
                OutlinedButton.icon(
                  onPressed: () {
                    Navigator.of(context).pop();
                    showLicensePage(
                      context: context,
                      applicationName: 'Gestion Partitions',
                      applicationVersion: appVersion,
                    );
                  },
                  icon: const Icon(Icons.article_outlined),
                  label: const Text('Voir les licences open source'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  _HelpGuideData _buildScoresHelp() {
    return const _HelpGuideData(
      title: 'Aide sur les partitions',
      intro:
      'Gérez vos partitions (PDF, images ou ChordPro) et profitez des '
          'outils de lecture et de répétition directement dans le lecteur.',
      sections: [
        _HelpSection(
          heading: '1. Ajouter et modifier une partition',
          points: [
            'Importez vos fichiers depuis votre appareil ou créez une entrée avec titre, compositeur/artiste, tonalité, mesure, BPM, genre ou mots-clés.',
            'Modifiez à tout moment les métadonnées, la note ou les signets d’une partition sans altérer le fichier d’origine.',
            'Exportez individuellement une partition avec ses notes et métadonnées dans une archive ZIP.',
          ],
        ),
        _HelpSection(
          heading: '2. Modes de lecture, pages et maintien d’écran',
          points: [
            'Basculez entre page simple, double page côte à côte, demi-tour de page ou défilement vertical continu selon votre écran.',
            'L’écran reste actif pendant la lecture sur tablette (Android et Web) afin d’éviter la mise en veille au bout de 30 secondes.',
            'Réordonnez, dupliquez ou masquez certaines pages et rognez les marges blanches de manière non destructive.',
            'Tournez les pages au toucher, au clavier ou avec une pédale Bluetooth / USB compatible.',
          ],
        ),
        _HelpSection(
          heading: '3. Annotations, audio et répétition',
          points: [
            'Annotez vos grilles et partitions avec le stylo, le surligneur, les formes, les notes texte et les tampons musicaux.',
            'Utilisez le métronome intégré (tap tempo, clic, modes visuels) et le lecteur audio avec boucle A-B et réglage de vitesse.',
            'Sur les grilles ChordPro, transposez les accords en temps réel par demi-tons.',
          ],
        ),
      ],
    );
  }

  _HelpGuideData _buildSetlistsHelp() {
    return const _HelpGuideData(
      title: 'Aide sur les listes',
      intro:
      'Les listes (ou setlists) permettent de préparer l’ordre exact des '
          'morceaux pour un concert, une répétition, un bœuf ou un cours.',
      sections: [
        _HelpSection(
          heading: '1. Créer et alimenter une liste',
          points: [
            'Créez une nouvelle liste nommée selon l’événement ou la session de travail, puis ajoutez-y les partitions souhaitées.',
            'Un même morceau peut figurer dans plusieurs listes sans être dupliqué dans votre bibliothèque.',
          ],
        ),
        _HelpSection(
          heading: '2. Ordonner et enchaîner en jeu',
          points: [
            'Réorganisez l’ordre des morceaux selon le déroulé prévu de votre set.',
            'Passez d’une partition à la suivante directement depuis le lecteur afin de garder les mains libres ou d’enchaîner sans perte de temps.',
          ],
        ),
        _HelpSection(
          heading: '3. Exporter et partager entre tablettes',
          points: [
            'Utilisez le bouton d’export sur une liste pour générer une archive ZIP contenant la liste ainsi que toutes les partitions qui en font partie (fichiers, métadonnées, signets et annotations).',
            'Transférez le fichier ZIP vers une autre tablette et importez-le via l’option de fusion sans effacer la bibliothèque existante.',
          ],
        ),
      ],
    );
  }

  _HelpGuideData _buildCollectionsHelp() {
    return const _HelpGuideData(
      title: 'Aide sur les collections',
      intro:
      'Les collections aident à classer durablement votre répertoire '
          'selon des critères thématiques, stylistiques ou pédagogiques.',
      sections: [
        _HelpSection(
          heading: '1. Organiser votre répertoire',
          points: [
            'Regroupez vos partitions par style (blues, rock, chanson, classique), recueil, niveau ou projet musical.',
            'Associez des mots-clés et des métadonnées cohérentes pour retrouver un morceau en quelques secondes.',
          ],
        ),
        _HelpSection(
          heading: '2. Filtrer et explorer',
          points: [
            'Combinez collections, filtres et recherche pour isoler rapidement les morceaux à travailler.',
            'Gardez une distinction claire entre collections (classement thématique de fond) et listes (programme ordonné d’une séance).',
          ],
        ),
        _HelpSection(
          heading: '3. Évolution de la bibliothèque',
          points: [
            'Mettez à jour la collection d’une partition lorsque votre répertoire s’enrichit ou que vous changez de projet.',
          ],
        ),
      ],
    );
  }

  _HelpGuideData _buildBackupSyncHelp() {
    return const _HelpGuideData(
      title: 'Sauvegarde, fusion et échange',
      intro:
      'Protégez votre bibliothèque, ajoutez le contenu d’une sauvegarde '
          'sans perdre vos partitions actuelles et échangez vos listes entre tablettes.',
      sections: [
        _HelpSection(
          heading: '1. Sauvegarder et restaurer',
          points: [
            'Sauvegarder tout génère une archive ZIP complète contenant vos partitions, métadonnées, annotations, signets et listes.',
            'Restaurer tout remplace la bibliothèque actuelle par le contenu de l’archive ZIP sélectionnée.',
          ],
        ),
        _HelpSection(
          heading: '2. Fusionner sans effacer et gérer les doublons',
          points: [
            'L’option de fusion charge les partitions et listes d’une sauvegarde ZIP en conservant votre bibliothèque actuelle.',
            'Choisissez d’ignorer les doublons (pour garder vos versions locales) ou de remplacer les doublons (pour mettre à jour les partitions correspondantes).',
          ],
        ),
        _HelpSection(
          heading: '3. Échanger une liste entre tablettes',
          points: [
            'Exportez une liste depuis l’écran des listes pour regrouper la liste et toutes ses partitions associées dans un seul ZIP.',
            'Sur la seconde tablette, chargez ce ZIP via la fusion pour intégrer la liste et ses morceaux sans écraser le reste du répertoire.',
          ],
        ),
      ],
    );
  }

  void _showGuideSheet(
      BuildContext context, {
        required _HelpGuideData guide,
      }) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) {
        final theme = Theme.of(context);
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.72,
          minChildSize: 0.45,
          maxChildSize: 0.92,
          builder: (context, scrollController) {
            return ListView(
              controller: scrollController,
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
              children: [
                Text(
                  guide.title,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  guide.intro,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 18),
                for (final section in guide.sections) ...[
                  Text(
                    section.heading,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  for (final point in section.points) _BulletLine(point),
                  const SizedBox(height: 14),
                ],
              ],
            );
          },
        );
      },
    );
  }
}

class _HelpGuideData {
  const _HelpGuideData({
    required this.title,
    required this.intro,
    required this.sections,
  });

  final String title;
  final String intro;
  final List<_HelpSection> sections;
}

class _HelpSection {
  const _HelpSection({
    required this.heading,
    required this.points,
  });

  final String heading;
  final List<String> points;
}

class _BulletLine extends StatelessWidget {
  const _BulletLine(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 6, right: 10),
            child: Icon(Icons.circle, size: 6),
          ),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}

class _HelpGridItem {
  const _HelpGridItem({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;
}

class _HelpTileCard extends StatelessWidget {
  const _HelpTileCard({required this.item});

  final _HelpGridItem item;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      clipBehavior: Clip.antiAlias,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      child: InkWell(
        onTap: item.onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  item.icon,
                  color: colorScheme.onPrimaryContainer,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      item.subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.chevron_right_rounded,
                color: colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}