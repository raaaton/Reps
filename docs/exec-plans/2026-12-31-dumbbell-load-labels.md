# Reps 1.5.31 (153) — Montages d’haltères

## Objectif
Afficher une seule ligne lorsque chaque extrémité reçoit les mêmes disques.
Par exemple, « 2 × 2,5 kg + 1,25 kg per end ». Les quantités unitaires sont
implicites. Les montages différents gardent le détail de chaque côté.

## Vérification
Tester les montages symétriques et les montages de même masse mais composés
de disques différents. Vérifier la compilation iOS, les tests, le lint et
l’inspection de l’IPA Release. Copier l’IPA dans Firefox Downloads, relire la
copie, puis publier le commit et la release GitHub.

## Résultat
Lint strict, tests Swift, compilation Debug et Release et inspection de
l’IPA réussis. L’IPA non signée a été relue dans Firefox Downloads avec
un SHA-256 identique. Le rendu sur iPhone reste à valider.
