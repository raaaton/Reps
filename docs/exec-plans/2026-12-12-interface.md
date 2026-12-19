# Reps — refonte de l’interface

## Objectif

Réduire le temps passé à chercher une commande, noter une série et comparer
les résultats. Conserver les quatre onglets, les données locales et les règles
de progression, de charge, de repos et de confidentialité.

## Contexte et décisions

Base étudiée — 1.5.16 (138). Today et la préparation placent chacun leur
action après le détail du programme. En séance, deux sections repliées
séparent les séries enregistrées de la dernière performance. Le formulaire
relit aussi cette performance. Pour les répétitions, Start Set verrouille
la variante et fournit le début attendu par le dépôt. La durée de ces séries
n’est pas enregistrée. Évaluer ce geste séparément des maintiens chronométrés.

## Étapes

1. Today, préparation et reprise. Rendre l’action principale accessible
   indépendamment de la longueur du programme. Garder les réglages de charge,
   l’échauffement et les skills accessibles avant le départ.
2. En séance, rapprocher la référence, la saisie et la correction. Tester
   l’enchaînement avec le repos, le dernier effort et la série chronométrée.
3. History et Progress. Faciliter le passage d’un résultat à ses détails,
   préserver les corrections, les graphiques et le verrouillage du coffre.
4. Settings et éditeurs. Vérifier les chemins vers le programme, le catalogue,
   les variantes et le matériel. Harmoniser les actions et les états vides.

## Vérification

Pour chaque livraison native, vérifier le format Swift, les tests du domaine,
xtool dev build, les identifiants et les capacités avant livraison. Contrôler
sur iPhone les grandes tailles de texte, VoiceOver, les apparences, la reprise
et les exercices répétés. Attendre le retour appareil avant le jalon suivant.

## Avancement

- [x] Examiner les sources des quatre onglets et le cycle de saisie.
- [x] Confronter la proposition à la saisie de référence et au parcours réel.
- [x] Implémenter le jalon natif validé.
- [ ] Vérifier le rendu et les interactions sur iPhone.
- [x] Essai local sur PC, données fictives, limité au premier exercice.
  Comparaison série par série et validation directe des répétitions à évaluer.
  Parcours Chromium testé avec correction, pause, reprise et RIR. Le prototype
  ne modifie ni le stockage ni la machine à états de Reps.

## Jalon demandé après les captures

Livrer ensemble la grille de saisie par série, la hiérarchie des quatre
onglets et des éditeurs et le correctif des vendredis. Aucun classement.
Conserver les départs chronométrés et le RIR. Dater le planning en SQLite,
le transporter en JSON et tester la migration. Avant la première date connue,
estimer le début de chaque jour actif par sa première séance attestée.

## Choix validés et vérifications

Today, Program, Progress avec History et Settings. Le départ direct conserve
les étapes programmées. Préparation facultative avec choix automatique,
une ou deux séries d’échauffement. Le résumé hebdomadaire et la régularité
ouvrent Progress. L’exercice actif est suivi des autres exercices résumés.
La coche vérifie l’exercice, le numéro, la variante, la chronologie et la
charge dans la transaction de sauvegarde. Aucun début fictif pour les reps.

SQLite 26 conserve les changements locaux par jour, lundi au bit faible.
Au passage depuis 25, la première séance terminée du même identifiant et du
même jour de semaine sert de borne historique. Impossible de retrouver
exactement les anciennes interruptions. JSON 15 conserve ces dates.

Swift format strict, xtool dev build, 498 XCTest dont un ignoré faute de
copie personnelle explicite, 10 Swift Testing et 13 tests de métadonnées
sans échec. Contrôler sur iPhone la reprise, les deux variantes d’un même
exercice, le clavier, la coche, la correction pendant le repos, le chrono,
les rappels, le calendrier des vendredis et les très grands caractères.

Release unsigned contrôlée, app et widget 1.5.17 (139). Copie USB relue
et comparée octet par octet dans Firefox → Downloads. L’iPhone utilise
la build 138 avec suffixe d’équipe. Aucune signature, installation ou
modification du profil. La mise à jour et la validation physique restent
à faire avec l’identité existante.

## Correctif 1.5.18 (140)

La séance pilote la feuille du sélecteur de lest de la série active. Choisir
une charge, annuler ou balayer la feuille doit laisser la séance ouverte.
Pendant le repos, le contenu est assombri et bloqué, et le bandeau garde les
commandes de pause, reprise et Skip. L’icône photo est noire sur les cases
du calendrier qui correspondent à une séance terminée.

Lint Swift, 507 tests hôte réussis et un ignoré, 13 tests de métadonnées,
compilation iOS et inspection Release réussis. L’IPA unsigned a été copiée
et relue par USB dans Firefox → Downloads. La build installée reste 139.

## Correctif du 19 décembre — Start Again

Après un recul de l’heure de l’iPhone, le dépôt acceptait un redémarrage
antérieur à la fin de la séance terminée. L’autorisation était un booléen
sans lien avec cette séance. L’entrée annulée retrouvée sur l’iPhone avait
zéro série de travail. La disparition de l’ancienne entrée n’a pas été
reproduite par le chemin d’annulation.

Le dépôt vérifie l’identifiant, le planning, le jour et l’heure de fin
de la séance choisie. Le test échoue avant le correctif et passe après.
Il couvre un recul dans la même journée, un retour à la semaine précédente
et l’annulation d’une deuxième tentative valide avec la première intacte.
