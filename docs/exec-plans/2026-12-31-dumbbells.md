# Reps 1.5.29 — Haltères réglables

## Objectif
Choisir le matériel par exercice. Gérer les livres et les disques séparément.
Calculer toutes les charges de deux haltères ou d’un seul avec des extrémités de même masse.

## Décisions
Afficher la masse par haltère et comparer la masse totale dans la progression commune.
Le poids à vide est configurable. La limite de disques par extrémité est facultative.
Les anciens articles restent utilisables dans le sac et peuvent être classés comme disques.

## Étapes et vérification
1. Ajouter le calcul et les tests de répartition.
2. Migrer SQLite, les sauvegardes et les instantanés de séances.
3. Intégrer le matériel aux réglages, au choix de charge et à la progression.
4. Exécuter lint, tests Swift et xtool. Valider le parcours sur iPhone.

## Avancement
Implémenté dans Reps 1.5.29 (151) avec SQLite 30, JSON 19 et CSV 7.
Les charges sont comparées en grammes. Si le nouveau matériel ne peut pas
reproduire une charge à l’identique, la proposition prend la charge disponible
la plus proche en dessous, ou le minimum si aucune charge inférieure n’existe.

Le plafond de 10 Mo a aussi été retiré pour l’import et l’export CSV et JSON.
Les tests couvrent les fichiers de plus de 10 Mo et la récupération après
restauration. Lint strict, 511 tests XCTest réussis, un ignoré, 10 tests Swift
Testing, 15 tests de métadonnées et inspection du bundle natif réussis.

L’iPhone a été détecté par USB. Le script de livraison a échoué au
provisioning sur `DecodingError: keyNotFound CodingKeys(stringValue: "X-Apple-I-MD-M", intValue: nil)`.
L’iPhone est toujours en 1.5.28 (150). La validation sur appareil attend une
installation réussie. Aucun certificat ni profil n’a été remplacé.
