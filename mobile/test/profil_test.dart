import 'package:covoit_campus/models/profil.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('décode la réponse de /me (membre non conducteur)', () {
    final profil = Profil.fromJson({
      'id_utilisateur': 1,
      'nom': 'TEST',
      'prenom': 'Utilisateur',
      'email_universitaire': 'test@etud.univ-pau.fr',
      'genre': null,
      'photo_url': null,
      'telephone': null,
      'description': null,
      'type_membre': 'étudiant',
      'role_utilisateur': 'membre',
      'universite': {
        'id_universite': 1,
        'nom_univ': "Université de Pau et des Pays de l'Adour",
      },
      'campus': null,
      'voitures': [],
    });

    expect(profil.nomComplet, 'Utilisateur TEST');
    expect(profil.initiales, 'UT');
    expect(profil.etablissement, "Université de Pau et des Pays de l'Adour");
    expect(profil.telephone, isNull);
    expect(profil.estConducteur, isFalse);
  });

  test('décode un conducteur avec campus et voiture', () {
    final profil = Profil.fromJson({
      'id_utilisateur': 2,
      'nom': 'Durand',
      'prenom': 'Léa',
      'email_universitaire': 'lea.durand@etud.univ-pau.fr',
      'type_membre': 'étudiant',
      'universite': {'id_universite': 1, 'nom_univ': 'UPPA'},
      'campus': {'id_campus': 3, 'nom_campus': 'Bayonne'},
      'voitures': [
        {
          'plaque_immatriculation': 'AB-123-CD',
          'marque': 'Renault',
          'modele': 'Clio',
          'annee': 2019,
          'couleur': 'Bleu',
          'nb_places': 4,
          'vignette_critair': 1,
          'photo_url_voiture': null,
        },
      ],
    });

    expect(profil.etablissement, 'UPPA — Bayonne');
    expect(profil.estConducteur, isTrue);
    expect(profil.vehicules.first.nomComplet, 'Renault Clio');
    expect(profil.vehicules.first.vignetteCritair, '1');
  });
}
