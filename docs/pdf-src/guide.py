"""mSOUND, document « Guide » (FR | EN)."""
from socle_pdf import *

G = ("Guide", "Guide")
d = Doc("guide", ("Guide de l'utilisateur", "User guide"), "cover-guide.jpg")
d.cover(("Convertir un fichier audio depuis le Finder, le couper, le retoucher et l'enregistrer.",
         "Convert an audio file from the Finder, cut it, clean it up and record."))
d.toc()

# 1
d.chapter("1", ("Prise en main", "Getting started"))
s = ("Prise en main", "Getting started")
d.add(title(s, ("Installer et ouvrir", "Install and open")) +
      steps([("Il faut macOS 14 ou plus sur un Mac Apple Silicon. Placez mSOUND dans vos applications et ouvrez-le.",
              "You need macOS 14 or later on an Apple Silicon Mac. Put mSOUND in your applications folder and open it."),
             ("Activez l'extension dans <b>Réglages Système › Extensions › Finder</b> pour avoir les entrées du clic droit.",
              "Enable the extension in <b>System Settings › Extensions › Finder</b> to get the right-click entries."),
             ("Dans la fenêtre d'accueil, déposez un fichier, ouvrez-le avec <b>Ouvrir un fichier…</b> ou lancez un enregistrement. Les trois derniers fichiers ouverts y restent listés.",
              "In the home window, drop a file, use <b>Open a file…</b> or start a recording. The last three files you opened stay listed there.")]) +
      shot("home", ("La fenêtre d'accueil.", "The home window."), width="104mm"), s)

# 2
s = ("Convertir", "Converting")
d.opener("2", ("Convertir depuis le Finder", "Convert from the Finder"),
         ("Sélectionnez un ou plusieurs fichiers audio, faites un clic droit et choisissez le format.",
          "Select one or more audio files, right-click and pick a format."), "convert.jpg", s)
d.add(title(s, ("Le menu du clic droit", "The right-click menu")) +
      text("Les entrées sont au premier niveau du menu, sans sous-menu : <b>Convertir en MP3, M4A (AAC), FLAC, WAV, AIFF, ALAC</b> et <b>Éditer avec mSOUND</b>. Elles apparaissent quand toute la sélection est faite de fichiers WAV, AIFF, FLAC, MP3, M4A, AAC ou CAF. Les formats peuvent être mélangés.",
           "The entries sit at the top level of the menu, with no submenu: <b>Convert to MP3, M4A (AAC), FLAC, WAV, AIFF, ALAC</b> and <b>Edit with mSOUND</b>. They show up when everything selected is a WAV, AIFF, FLAC, MP3, M4A, AAC or CAF file. You can mix formats.", tags=True) +
      bullets([("Le nouveau fichier est écrit à côté de l'original. Rien n'est écrasé : si le nom est pris, un numéro est ajouté.", "The new file is written next to the original. Nothing is overwritten: if the name is taken, a number is added."),
               ("Un seul fichier : une jauge s'affiche sur son icône dans le Finder, et la fenêtre n'apparaît qu'en cas d'échec.", "One file: a progress gauge shows on its icon in the Finder, and the window only appears if something fails."),
               ("Plusieurs fichiers : une petite fenêtre en haut à droite suit le lot sans prendre le focus. Elle se ferme quelques secondes après la fin.", "Several files: a small window at the top right follows the batch without taking focus. It closes a few seconds after the end."),
               ("Un fichier déjà dans le format demandé est signalé et laissé tel quel (M4A et ALAC sont réencodés).", "A file already in the requested format is flagged and left alone (M4A and ALAC are re-encoded).")]) +
      note(("Les étiquettes (titre, artiste) et la pochette ne sont pas recopiées dans le nouveau fichier. Gardez l'original.",
            "Tags (title, artist) and cover art are not copied to the new file. Keep the original.")), s)
d.add(title(s, ("Suivre un lot", "Following a batch")) +
      shot("progress", ("Trois fichiers convertis en MP3, avec le poids avant et après.", "Three files converted to MP3, with the size before and after."), width="112mm") +
      text("<b>Annuler</b> arrête le lot. <b>Afficher dans le Finder</b> montre les fichiers créés. Le débit des formats MP3 et AAC se règle dans les Réglages : 128, 192, 256 (par défaut) ou 320 kb/s.",
           "<b>Cancel</b> stops the batch. <b>Show in Finder</b> reveals the new files. The bitrate for MP3 and AAC is set in Settings: 128, 192, 256 (default) or 320 kb/s."), s)

# 3
s = ("Éditeur", "Editor")
d.opener("3", ("L'éditeur", "The editor"),
         ("Couper, copier, coller, poser des repères et exporter. Le fichier d'origine n'est jamais modifié.",
          "Cut, copy, paste, drop markers and export. The original file is never modified."), "edit.jpg", s, right=True)
d.add(title(s, ("La fenêtre", "The window")) +
      shot_marked("editor", [(20.5, 3.7), (2, 13.8), (38, 17.4), (25, 55), (38.5, 92.5), (86.5, 30)],
                  [("Nom et caractéristiques du fichier ; format et export à droite.", "File name and details; format and export on the right."),
                   ("Annuler, montage, effets, repères et import.", "Undo, editing, effects, markers and import."),
                   ("Vue d'ensemble : cliquez ou glissez pour vous déplacer.", "Overview: click or drag to move around."),
                   ("Forme d'onde : glissez pour sélectionner.", "Waveform: drag to select."),
                   ("Enregistrement, lecture et temps restant.", "Record, playback and time left."),
                   ("Inspecteur (bouton à droite des outils) : repères et fiche du fichier.", "Inspector (button at the right of the tools): markers and file details.")]), s)
d.add(title(s, ("Monter et exporter", "Edit and export")) +
      text("Sélectionnez à la souris (⇧ clic pour étendre, double-clic pour tout prendre). Couper, copier, coller, supprimer ou <b>garder la sélection</b> : chaque geste s'annule avec ⌘Z.",
           "Select with the mouse (⇧ click to extend, double-click for everything). Cut, copy, paste, delete or <b>keep the selection</b>: every step can be undone with ⌘Z.", tags=True) +
      bullets([("Plusieurs fichiers ouverts ensemble donnent des onglets dans la même fenêtre, et le presse-papiers passe de l'un à l'autre.", "Several files opened together become tabs in one window, and the clipboard works across them."),
               ("Le bouton d'import (⌘I) ajoute des échantillons à la tête de lecture si vous l'avez placée, sinon à la suite.", "The import button (⌘I) adds samples at the playhead if you have placed it, otherwise at the end."),
               ("<b>Repères aux silences</b> pose un repère à la fin de chaque silence d'au moins 0,5 s sous −50 dB.", "<b>Markers at silences</b> drops a marker at the end of each silence of 0.5 s or more below −50 dB."),
               ("<b>Exporter la sélection</b> ou <b>le fichier</b> crée un nouveau fichier à côté de l'original, dans le format choisi.", "<b>Export selection</b> or <b>file</b> creates a new file next to the original, in the chosen format."),
               ("L'export réencode l'audio. En MP3 ou M4A, chaque nouvel encodage perd un peu de qualité.", "Export re-encodes the audio. With MP3 or M4A, each new encode loses a little quality.")]), s)
d.add(title(("Raccourcis", "Shortcuts"), ("Clavier et souris", "Keyboard and mouse")) +
      table((["Action", "Geste"], ["Action", "Shortcut"]),
            [(["Lecture / pause", "Espace ou ⌘P"], ["Play / pause", "Space or ⌘P"]),
             (["Ouvrir · importer · exporter", "⌘O · ⌘I · ⌘E"], ["Open · import · export", "⌘O · ⌘I · ⌘E"]),
             (["Couper · copier · coller", "⌘X · ⌘C · ⌘V"], ["Cut · copy · paste", "⌘X · ⌘C · ⌘V"]),
             (["Supprimer · garder", "⌫ · ⌘K"], ["Delete · keep", "⌫ · ⌘K"]),
             (["Annuler · rétablir", "⌘Z · ⇧⌘Z"], ["Undo · redo", "⌘Z · ⇧⌘Z"]),
             (["Ajouter un repère", "M"], ["Add a marker", "M"]),
             (["Normaliser", "⇧⌘N"], ["Normalize", "⇧⌘N"]),
             (["Enregistrer / arrêter", "⌘R"], ["Record / stop", "⌘R"]),
             (["Zoom · tout afficher", "⌘+ ⌘− · ⌘0, pincement ou ⌘ + défilement"], ["Zoom · show all", "⌘+ ⌘− · ⌘0, pinch or ⌘ + scroll"]),
             (["Déplacer la tête de lecture", "← → (⇧ plus vite, ⌥ plus fin)"], ["Move the playhead", "← → (⇧ faster, ⌥ finer)"]),
             (["Niveau ±1 dB", "↑ ↓ (⇧ : 3 dB)"], ["Level ±1 dB", "↑ ↓ (⇧: 3 dB)"]),
             (["Faire glisser l'onde", "bouton de la molette maintenu"], ["Drag the waveform", "hold the wheel button"])]), ("Raccourcis", "Shortcuts"))

# 4
s = ("Effets", "Effects")
d.opener("4", ("Les effets", "Effects"),
         ("Des recettes toutes prêtes et quelques filtres, sur la sélection ou sur tout le fichier.",
          "Ready-made recipes and a few filters, on the selection or the whole file."), "effects.jpg", s)
d.add(title(s, ("Les recettes", "Recipes")) +
      shot("recipes", ("Bouton Effets de la barre d'outils.", "The Effects button in the toolbar."), width="112mm") +
      text("Une recette enchaîne nettoyage, isolation de la voix ou réduction de bruit, égalisation ou compression, puis réglage de la sonie. Avec plusieurs onglets, vous pouvez l'appliquer à cette timeline ou à toutes.",
           "A recipe chains cleanup, voice isolation or noise reduction, EQ or compression, then loudness. With several tabs, you can apply it to this timeline or to all of them."), s)
d.add(title(s, ("Les filtres et les niveaux", "Filters and levels")) +
      shot("filters", ("Filtres, puis normaliser, fondus et gain.", "Filters, then normalize, fades and gain."), width="96mm") +
      text("<b>Normaliser</b> amène la crête à −1 dBFS. Sans sélection, un fondu dure 1 s au début ou à la fin.",
           "<b>Normalize</b> brings the peak to −1 dBFS. With no selection, a fade lasts 1 s at the start or end."), s)
d.add(title(s, ("Isoler une voix", "Isolating a voice")) +
      text(["L'isolation garde la voix et retire la musique et les bruits autour. Elle tourne sur le Mac. Comme elle peut être longue, mSOUND demande d'abord confirmation et indique la portée ; <b>Annuler</b> ne change rien.",
            "Par défaut, c'est le moteur d'Apple. Le moteur haute qualité (420 Mo) se télécharge depuis le panneau Effets. Si ce modèle est déjà sur le Mac, mSOUND le réutilise."],
           ["Isolation keeps the voice and removes music and surrounding noise. It runs on your Mac. Because it can take a while, mSOUND asks you to confirm first and shows the scope; <b>Cancel</b> changes nothing.",
            "Apple's engine is used by default. The high-quality engine (420 MB) can be downloaded from the Effects panel. If that model is already on your Mac, mSOUND reuses it."], tags=True) +
      note(("Trois raccourcis de la barre d'outils se choisissent dans les Réglages : Normaliser, Isoler et nettoyer, Compression (par défaut), Voix pro, Égaliseur, Sonie −16. Avec ⌥, ils s'appliquent à toutes les timelines.",
            "Three toolbar shortcuts are chosen in Settings: Normalize, Isolate &amp; clean, Compression (default), Pro voice, EQ, Loudness −16. Hold ⌥ to apply to all timelines.")), s)

# 5
s = ("Enregistrement et réglages", "Recording and settings")
d.chapter("5", s)
d.add(title(s, ("Micro et réglages", "Microphone and settings")) +
      text("⌘R ou le bouton rouge lance l'enregistrement. Des vumètres suivent le niveau, puis <b>Arrêter et garder</b> ouvre le son dans une nouvelle timeline ; <b>Abandonner</b> l'efface. Les fichiers WAV vont dans <code>~/Music/mSOUND</code>, ou dans le dossier de votre choix. macOS demande l'accès au micro la première fois.",
           "⌘R or the red button starts recording. Meters follow the level, then <b>Stop and keep</b> opens the take in a new timeline; <b>Discard</b> deletes it. WAV files go to <code>~/Music/mSOUND</code>, or a folder you choose. macOS asks for microphone access the first time.", tags=True) +
      shot("settings", ("Formats du clic droit, thème (automatique, sombre, sable), qualité, raccourcis, dossiers et mises à jour.", "Right-click formats, theme (automatic, dark, sand), quality, shortcuts, folders and updates."), width="122mm"), s)
d.add(title(s, ("Mises à jour et dépannage", "Updates and troubleshooting")) +
      text("mSOUND cherche une nouvelle version une fois par jour sur GitHub et vérifie sa signature. Il n'installe rien pendant une conversion ou quand une fenêtre d'édition est ouverte. La case se décoche dans les Réglages.",
           "mSOUND checks GitHub for a new version once a day and verifies its signature. It installs nothing during a conversion or while an editor window is open. You can turn this off in Settings.", tags=True) +
      table((["Problème", "À faire"], ["Problem", "What to do"]),
            [(["Pas d'entrée au clic droit", "Vérifiez l'extension dans Réglages Système et que la sélection ne contient que de l'audio."], ["No right-click entry", "Check the extension in System Settings and that only audio files are selected."]),
             (["Micro refusé", "Réglages Système › Confidentialité et sécurité › Micro."], ["Microphone denied", "System Settings › Privacy &amp; Security › Microphone."]),
             (["Aucun signal", "Choisissez l'entrée dans Réglages Système › Son."], ["No signal", "Pick the input in System Settings › Sound."]),
             (["Format absent du menu", "Cochez-le dans Réglages › Menu du Finder."], ["Format missing from the menu", "Tick it in Settings › Finder menu."])]), s)

d.chapter("6", ("Licence et soutien", "License and support"))
d.add(title(("Licence", "License"), ("Libre et gratuit", "Free and open source")) +
      identity("mSOUND fait partie du DESKTOP MAC TOOLKIT.", "mSOUND is part of the DESKTOP MAC TOOLKIT.") +
      text(["mSOUND est publié sous <b>licence MIT</b>, en l'état et sans garantie. Gardez une copie de vos fichiers originaux. Le code est sur <b>github.com/starbudweiser/mSOUND</b>.",
            "Inspiré de Fission et de Sound Studio, sans lien avec Rogue Amoeba ni Felt Tip."],
           ["mSOUND is released under the <b>MIT license</b>, as is and without warranty. Keep a copy of your original files. The code is at <b>github.com/starbudweiser/mSOUND</b>.",
            "Inspired by Fission and Sound Studio, not affiliated with Rogue Amoeba or Felt Tip."], tags=True) +
      note(("<b>♥ Soutenir le projet</b> : facultatif, aucune fonction bloquée. github.com/sponsors/starbudweiser",
            "<b>♥ Support the project</b>: optional, nothing is locked. github.com/sponsors/starbudweiser")), ("Licence", "License"))
