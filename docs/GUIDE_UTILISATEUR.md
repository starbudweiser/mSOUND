# mSOUND : guide de l'utilisateur

Version 1.4.3. mSOUND convertit vos fichiers audio depuis le Finder et les retouche dans un éditeur à forme d'onde. Il faut macOS 14 ou plus sur un Mac Apple Silicon. L'interface existe en français, anglais, espagnol et italien.

## Prise en main

1. Placez mSOUND dans vos applications et ouvrez-le.
2. Activez l'extension dans Réglages Système › Extensions › Finder.
3. Dans la fenêtre d'accueil, déposez un fichier, ouvrez-en un ou lancez un enregistrement. Les trois derniers fichiers ouverts y sont listés.

![Accueil](img/home-fr.png)

## Convertir depuis le Finder

Faites un clic droit sur un ou plusieurs fichiers audio (WAV, AIFF, FLAC, MP3, M4A, AAC, CAF). Le menu propose, sans sous-menu, la conversion en MP3, M4A (AAC), FLAC, WAV, AIFF ou ALAC, et « Éditer avec mSOUND ».

- Le nouveau fichier est écrit à côté de l'original. Rien n'est écrasé : si le nom est pris, un numéro est ajouté.
- Pour un seul fichier, une jauge s'affiche sur son icône. La fenêtre n'apparaît qu'en cas d'échec.
- Pour plusieurs fichiers, une petite fenêtre en haut à droite suit le lot sans prendre le focus. Vous pouvez annuler ou afficher les résultats dans le Finder.
- Un fichier déjà dans le format demandé est laissé tel quel (M4A et ALAC sont réencodés).
- Les étiquettes et la pochette ne sont pas recopiées. Gardez l'original.

![Conversion par lot](img/progress-fr.png)

## L'éditeur

![Éditeur](img/editor-fr.png)

Le fichier d'origine n'est jamais modifié. Glissez sur la forme d'onde pour sélectionner (⇧ clic pour étendre, double-clic pour tout prendre), puis coupez, copiez, collez, supprimez ou gardez la sélection. Tout s'annule avec ⌘Z.

- Plusieurs fichiers ouverts ensemble donnent des onglets ; le presse-papiers passe de l'un à l'autre.
- ⌘I importe des échantillons à la tête de lecture si vous l'avez placée, sinon à la suite.
- M ajoute un repère. L'inspecteur les liste et peut en poser à la fin de chaque silence d'au moins 0,5 s sous −50 dB. Clic droit sur un repère pour le supprimer.
- « Exporter la sélection » ou « Exporter le fichier » crée un nouveau fichier à côté de l'original. L'export réencode l'audio : en MP3 ou M4A, un peu de qualité se perd à chaque fois.

| Action | Geste |
| --- | --- |
| Lecture / pause | Espace ou ⌘P |
| Ouvrir, importer, exporter | ⌘O, ⌘I, ⌘E |
| Couper, copier, coller | ⌘X, ⌘C, ⌘V |
| Supprimer, garder | ⌫, ⌘K |
| Annuler, rétablir | ⌘Z, ⇧⌘Z |
| Normaliser | ⇧⌘N |
| Enregistrer / arrêter | ⌘R |
| Zoom, tout afficher | ⌘+, ⌘−, ⌘0, pincement ou ⌘ + défilement |
| Tête de lecture | ← → (⇧ plus vite, ⌥ plus fin) |
| Niveau ±1 dB (⇧ : 3 dB) | ↑ ↓ |
| Faire glisser l'onde | bouton de la molette maintenu |

## Les effets

Le bouton Effets agit sur la sélection, ou sur tout le fichier. Avec plusieurs onglets, vous choisissez cette timeline ou toutes.

![Recettes](img/recipes-fr.png)

Les recettes (Voix pro, Interview bruyante, Voix off chaleureuse, Instrument / échantillon) enchaînent plusieurs traitements et règlent la sonie.

![Filtres](img/filters-fr.png)

Les filtres : isoler la voix, réduire le bruit, nettoyer (graves et ronflement secteur), égaliser la voix, compresser, régler la sonie (−23, −16 ou −14 LUFS). Les niveaux : normaliser (crête à −1 dBFS), fondus, gain de ±3 dB.

L'isolation de la voix tourne sur le Mac et demande confirmation avant de démarrer. Le moteur d'Apple est utilisé par défaut ; un moteur haute qualité (420 Mo) se télécharge depuis le panneau, ou est réutilisé s'il est déjà sur le Mac.

La barre d'outils porte trois raccourcis d'effets, réglables dans les Réglages. Avec ⌥, ils s'appliquent à toutes les timelines.

## Enregistrer au micro

⌘R ou le bouton rouge. « Arrêter et garder » ouvre la prise dans une nouvelle timeline, « Abandonner » l'efface. Les fichiers WAV vont dans `~/Music/mSOUND` ou le dossier choisi. macOS demande l'accès au micro la première fois.

## Réglages

![Réglages](img/settings-fr.png)

Formats du clic droit, thème (automatique, sombre, sable), débit MP3 et AAC (128 à 320 kb/s), raccourcis d'effets, dossiers des enregistrements et des modèles, mises à jour.

mSOUND cherche une mise à jour une fois par jour sur GitHub, vérifie sa signature et attend qu'aucune conversion ni fenêtre d'édition ne soit ouverte pour l'installer.

## Dépannage

| Problème | À faire |
| --- | --- |
| Pas d'entrée au clic droit | Vérifier l'extension ; la sélection ne doit contenir que de l'audio |
| Format absent du menu | Le cocher dans Réglages › Menu du Finder |
| Micro refusé | Réglages Système › Confidentialité et sécurité › Micro |
| Aucun signal | Choisir l'entrée dans Réglages Système › Son |

## Licence

MIT, sans garantie. Code : https://github.com/starbudweiser/mSOUND. Soutien facultatif : https://github.com/sponsors/starbudweiser. mSOUND s'inspire de Fission et de Sound Studio, sans lien avec Rogue Amoeba ni Felt Tip.
