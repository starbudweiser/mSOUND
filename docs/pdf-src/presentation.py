"""mSOUND, document « Présentation » (FR | EN)."""
from socle_pdf import *

d = Doc("presentation", ("Présentation", "Overview"), "cover-presentation.jpg")
d.cover(("Convertir, couper et retoucher vos fichiers audio sur Mac, du clic droit du Finder à l'éditeur.",
         "Convert, cut and edit your audio files on Mac, from the Finder's right-click to the editor."))
d.toc()

s = ("Convertir", "Converting")
d.opener("1", ("Dans le Finder", "In the Finder"),
         ("Changer le format d'un son ne demande pas d'ouvrir un logiciel. Le clic droit suffit, un fichier ou cent.",
          "Changing an audio format does not require opening an app. Right-click, for one file or a hundred."), "convert.jpg", s)
d.add(title(s, ("Six formats", "Six formats")) +
      cards([("Au premier niveau", "MP3, M4A (AAC), FLAC, WAV, AIFF et ALAC directement dans le menu contextuel. Vous choisissez ceux qui s'affichent.",
              "At the top level", "MP3, M4A (AAC), FLAC, WAV, AIFF and ALAC right in the context menu. You choose which ones show."),
             ("Sans rien écraser", "Chaque conversion écrit un nouveau fichier à côté de l'original.",
              "Nothing overwritten", "Each conversion writes a new file next to the original.")]) +
      shot("progress", ("Le suivi d'un lot.", "Following a batch."), width="108mm"), s)

s = ("Éditeur", "Editor")
d.opener("2", ("Un éditeur simple", "A simple editor"),
         ("Une forme d'onde, les gestes habituels du Mac, et un original qui reste intact.",
          "A waveform, the usual Mac gestures, and an original that stays untouched."), "edit.jpg", s, right=True)
d.add(title(s, ("Couper et exporter", "Cut and export")) +
      shot("editor", ("Sélection, repères et inspecteur.", "Selection, markers and inspector.")) +
      bullets([("Montage non destructif avec annulation : couper, copier, coller, garder, repères, silences.", "Non-destructive editing with undo: cut, copy, paste, keep, markers, silences."),
               ("Un onglet par fichier, import d'échantillons et export de la sélection.", "One tab per file, sample import and selection export."),
               ("Enregistrement au micro en WAV.", "Microphone recording to WAV.")]), s)

s = ("Effets", "Effects")
d.opener("3", ("Des effets prêts", "Ready-made effects"),
         ("Voix pro, interview bruyante, voix off, instrument : une recette, un bouton.",
          "Pro voice, noisy interview, narration, instrument: one recipe, one button."), "effects.jpg", s)
d.add(title(s, ("Recettes et filtres", "Recipes and filters")) +
      shot("recipes", ("Les quatre recettes.", "The four recipes."), width="112mm") +
      text("À la carte : isoler la voix, réduire le bruit, nettoyer, égaliser, compresser, régler la sonie. Tout le traitement se fait sur le Mac.",
           "One at a time: isolate the voice, reduce noise, clean up, EQ, compress, set loudness. All processing happens on your Mac."), s)

s = ("En bref", "At a glance")
d.chapter("4", s)
d.add(title(s, ("Fiche technique", "Facts and limits")) +
      table((["Sujet", "Détail"], ["Topic", "Detail"]),
            [(["Version", "1.4.3 · licence MIT"], ["Version", "1.4.3 · MIT license"]),
             (["Système", "macOS 14 ou plus · Apple Silicon"], ["System", "macOS 14 or later · Apple Silicon"]),
             (["Langues", "français, anglais, espagnol, italien"], ["Languages", "French, English, Spanish, Italian"]),
             (["Lecture", "WAV, AIFF, FLAC, MP3, M4A, AAC, CAF"], ["Reads", "WAV, AIFF, FLAC, MP3, M4A, AAC, CAF"]),
             (["Écriture", "MP3, AAC, FLAC, WAV, AIFF, ALAC"], ["Writes", "MP3, AAC, FLAC, WAV, AIFF, ALAC"])]) +
      h3(("À savoir", "Good to know")) +
      bullets([("L'audio reste sur le Mac. Le réseau sert aux mises à jour et au téléchargement facultatif du moteur d'isolation.", "Audio stays on your Mac. The network is used for updates and the optional isolation engine download."),
               ("Les étiquettes et la pochette ne sont pas recopiées.", "Tags and cover art are not copied."),
               ("Un export réencode : en MP3 ou M4A, un peu de qualité se perd.", "Export re-encodes: with MP3 or M4A, a little quality is lost.")]), s)
d.chapter("5", ("Licence et soutien", "License and support"))
d.add(title(("Licence", "License"), ("Libre et gratuit", "Free and open source")) +
      identity("mSOUND fait partie du DESKTOP MAC TOOLKIT.", "mSOUND is part of the DESKTOP MAC TOOLKIT.") +
      text("Licence MIT, sans garantie. Code : <b>github.com/starbudweiser/mSOUND</b>. Soutien facultatif : github.com/sponsors/starbudweiser.",
           "MIT license, no warranty. Code: <b>github.com/starbudweiser/mSOUND</b>. Optional support: github.com/sponsors/starbudweiser.", tags=True) +
      stats([("6", ("formats de sortie", "output formats")), ("4", ("recettes", "recipes")), ("4", ("langues", "languages")), ("1.4.3", ("version décrite ici", "version described here"))]),
      ("Licence", "License"))
