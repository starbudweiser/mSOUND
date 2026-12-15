import Foundation

/// Textes de l'interface dans les 4 langues (fr, en, es, it). Autre langue système : anglais.
public enum Loc {
    public static var lang: String = {
        if let f = ProcessInfo.processInfo.environment["MSOUND_LANG"], ["fr", "en", "es", "it"].contains(f) { return f }   // essais
        for l in Locale.preferredLanguages {
            let c = String(l.prefix(2))
            if ["fr", "en", "es", "it"].contains(c) { return c }
        }
        return "en"
    }()

    private static let table: [String: [String: String]] = [
        "convertTo": ["fr": "Convertir en %@ — mSOUND", "en": "Convert to %@ — mSOUND",
                      "es": "Convertir a %@ — mSOUND", "it": "Converti in %@ — mSOUND"],
        "cancel": ["fr": "Annuler", "en": "Cancel", "es": "Cancelar", "it": "Annulla"],
        "showInFinder": ["fr": "Afficher dans le Finder", "en": "Show in Finder", "es": "Mostrar en el Finder", "it": "Mostra nel Finder"],
        "waiting": ["fr": "En attente", "en": "Waiting", "es": "En espera", "it": "In attesa"],
        "running": ["fr": "En cours", "en": "Converting", "es": "Convirtiendo", "it": "In corso"],
        "done": ["fr": "Terminé", "en": "Done", "es": "Terminado", "it": "Completato"],
        "failed": ["fr": "Échec", "en": "Failed", "es": "Error", "it": "Errore"],
        "cancelled": ["fr": "Annulé", "en": "Cancelled", "es": "Cancelado", "it": "Annullato"],
        "summary": ["fr": "%d sur %d terminés", "en": "%d of %d done", "es": "%d de %d terminados", "it": "%d di %d completati"],
        "sameFormat": ["fr": "Déjà dans ce format", "en": "Already in this format", "es": "Ya está en este formato", "it": "Già in questo formato"],
        "cut": ["fr": "Couper", "en": "Cut", "es": "Cortar", "it": "Taglia"],
        "copy": ["fr": "Copier", "en": "Copy", "es": "Copiar", "it": "Copia"],
        "paste": ["fr": "Coller", "en": "Paste", "es": "Pegar", "it": "Incolla"],
        "delete": ["fr": "Supprimer", "en": "Delete", "es": "Eliminar", "it": "Elimina"],
        "keep": ["fr": "Garder la sélection", "en": "Keep selection", "es": "Conservar selección", "it": "Mantieni selezione"],
        "split": ["fr": "Séparer ici", "en": "Split here", "es": "Dividir aquí", "it": "Dividi qui"],
        "marker": ["fr": "Ajouter un repère", "en": "Add marker", "es": "Añadir marcador", "it": "Aggiungi marcatore"],
        "merge": ["fr": "Importer des échantillons…", "en": "Import samples…", "es": "Importar muestras…", "it": "Importa campioni…"],
        "undo": ["fr": "Annuler", "en": "Undo", "es": "Deshacer", "it": "Annulla"],
        "redo": ["fr": "Rétablir", "en": "Redo", "es": "Rehacer", "it": "Ripeti"],
        "zoomIn": ["fr": "Zoom avant", "en": "Zoom in", "es": "Acercar", "it": "Ingrandisci"],
        "zoomOut": ["fr": "Zoom arrière", "en": "Zoom out", "es": "Alejar", "it": "Riduci"],
        "fit": ["fr": "Tout afficher", "en": "Show all", "es": "Mostrar todo", "it": "Mostra tutto"],
        "markers": ["fr": "Repères", "en": "Markers", "es": "Marcadores", "it": "Marcatori"],
        "markerName": ["fr": "Repère %d", "en": "Marker %d", "es": "Marcador %d", "it": "Marcatore %d"],
        "detectSilences": ["fr": "Repères aux silences", "en": "Markers at silences", "es": "Marcadores en silencios", "it": "Marcatori ai silenzi"],
        "noMarkers": ["fr": "Aucun repère.\nTouche M pour en ajouter un.", "en": "No markers.\nPress M to add one.", "es": "Sin marcadores.\nPulsa M para añadir uno.", "it": "Nessun marcatore.\nPremi M per aggiungerne uno."],
        "noSelection": ["fr": "Aucune sélection.\nGlissez sur la forme d'onde.", "en": "No selection.\nDrag across the waveform.", "es": "Sin selección.\nArrastra sobre la forma de onda.", "it": "Nessuna selezione.\nTrascina sulla forma d'onda."],
        "dropHint": ["fr": "Déposez un fichier audio pour l'ouvrir", "en": "Drop an audio file to open it", "es": "Suelta un archivo de audio para abrirlo", "it": "Rilascia un file audio per aprirlo"],
        "inspector": ["fr": "Inspecteur", "en": "Inspector", "es": "Inspector", "it": "Ispettore"],
        "menuEffects": ["fr": "Effets", "en": "Effects", "es": "Efectos", "it": "Effetti"],
        "normalize": ["fr": "Normaliser", "en": "Normalize", "es": "Normalizar", "it": "Normalizza"],
        "fadeIn": ["fr": "Fondu entrant", "en": "Fade in", "es": "Fundido de entrada", "it": "Dissolvenza in entrata"],
        "fadeOut": ["fr": "Fondu sortant", "en": "Fade out", "es": "Fundido de salida", "it": "Dissolvenza in uscita"],
        "gainUp": ["fr": "Gain +3 dB", "en": "Gain +3 dB", "es": "Ganancia +3 dB", "it": "Guadagno +3 dB"],
        "gainDown": ["fr": "Gain −3 dB", "en": "Gain −3 dB", "es": "Ganancia −3 dB", "it": "Guadagno −3 dB"],
        "normShort": ["fr": "Normal.", "en": "Normalize", "es": "Normal.", "it": "Normal."],
        "fadeInShort": ["fr": "Fondu ↗", "en": "Fade in", "es": "Fund. ↗", "it": "Diss. ↗"],
        "fadeOutShort": ["fr": "Fondu ↘", "en": "Fade out", "es": "Fund. ↘", "it": "Diss. ↘"],
        "normalizing": ["fr": "Normalisation…", "en": "Normalizing…", "es": "Normalizando…", "it": "Normalizzazione…"],
        "silentSel": ["fr": "La sélection est muette.", "en": "The selection is silent.", "es": "La selección está en silencio.", "it": "La selezione è muta."],
        "settings": ["fr": "Réglages…", "en": "Settings…", "es": "Ajustes…", "it": "Impostazioni…"],
        "settingsTitle": ["fr": "Réglages", "en": "Settings", "es": "Ajustes", "it": "Impostazioni"],
        "setFinder": ["fr": "Menu du Finder", "en": "Finder menu", "es": "Menú del Finder", "it": "Menu del Finder"],
        "setFinderHint": ["fr": "Formats proposés au clic droit sur un fichier audio. Activez l'extension dans Réglages Système › Extensions › Finder.", "en": "Formats offered when right-clicking an audio file. Enable the extension in System Settings › Extensions › Finder.", "es": "Formatos ofrecidos al hacer clic derecho en un archivo de audio. Active la extensión en Ajustes del Sistema › Extensiones › Finder.", "it": "Formati proposti con il clic destro su un file audio. Attiva l'estensione in Impostazioni di Sistema › Estensioni › Finder."],
        "setQuality": ["fr": "Qualité des formats compressés (MP3, AAC)", "en": "Compressed format quality (MP3, AAC)", "es": "Calidad de los formatos comprimidos (MP3, AAC)", "it": "Qualità dei formati compressi (MP3, AAC)"],
        "setTheme": ["fr": "Thème", "en": "Theme", "es": "Tema", "it": "Tema"],
        "themeSystem": ["fr": "Automatique", "en": "Automatic", "es": "Automático", "it": "Automatico"],
        "themeDark": ["fr": "Sombre", "en": "Dark", "es": "Oscuro", "it": "Scuro"],
        "themeSand": ["fr": "Sable", "en": "Sand", "es": "Arena", "it": "Sabbia"],
        "updTitle": ["fr": "Mises à jour", "en": "Updates", "es": "Actualizaciones", "it": "Aggiornamenti"],
        "updAuto": ["fr": "Installer automatiquement les mises à jour", "en": "Install updates automatically", "es": "Instalar las actualizaciones automáticamente", "it": "Installa gli aggiornamenti automaticamente"],
        "updCheck": ["fr": "Rechercher une mise à jour", "en": "Check for updates", "es": "Buscar actualizaciones", "it": "Cerca aggiornamenti"],
        "updInstall": ["fr": "Installer la version %@", "en": "Install version %@", "es": "Instalar la versión %@", "it": "Installa la versione %@"],
        "updVersion": ["fr": "Version %@", "en": "Version %@", "es": "Versión %@", "it": "Versione %@"],
        "updChecking": ["fr": "Recherche en cours…", "en": "Checking…", "es": "Buscando…", "it": "Ricerca in corso…"],
        "updUpToDate": ["fr": "Vous avez la dernière version (%@).", "en": "You have the latest version (%@).", "es": "Tiene la última versión (%@).", "it": "Hai l'ultima versione (%@)."],
        "updAvailable": ["fr": "La version %@ est disponible.", "en": "Version %@ is available.", "es": "La versión %@ está disponible.", "it": "La versione %@ è disponibile."],
        "updDownloading": ["fr": "Téléchargement et installation…", "en": "Downloading and installing…", "es": "Descargando e instalando…", "it": "Download e installazione…"],
        "updFailed": ["fr": "Échec : %@", "en": "Failed: %@", "es": "Error: %@", "it": "Errore: %@"],
        "updErrNone": ["fr": "Aucune version publiée trouvée.", "en": "No published release found.", "es": "No se encontró ninguna versión publicada.", "it": "Nessuna versione pubblicata trovata."],
        "updErrDownload": ["fr": "Téléchargement impossible.", "en": "Download failed.", "es": "Descarga imposible.", "it": "Download non riuscito."],
        "updErrSig": ["fr": "Signature de la mise à jour invalide.", "en": "Invalid update signature.", "es": "Firma de la actualización no válida.", "it": "Firma dell'aggiornamento non valida."],
        "updErrVersion": ["fr": "Cette version n'est pas plus récente.", "en": "This version is not newer.", "es": "Esta versión no es más reciente.", "it": "Questa versione non è più recente."],
        "updBusy": ["fr": "Installation reportée : un traitement est en cours.", "en": "Installation postponed: a job is running.", "es": "Instalación aplazada: hay un proceso en curso.", "it": "Installazione rimandata: un'operazione è in corso."],
        "aboutVersion": ["fr": "Version %@ (%@)", "en": "Version %@ (%@)", "es": "Versión %@ (%@)", "it": "Versione %@ (%@)"],
        "aboutTagline": ["fr": "Convertir, couper et retoucher vos fichiers audio, du clic droit du Finder à l'éditeur.", "en": "Convert, cut and edit your audio files, from the Finder's right-click to the editor.", "es": "Convierta, corte y retoque sus archivos de audio, del clic derecho del Finder al editor.", "it": "Converti, taglia e ritocca i tuoi file audio, dal clic destro del Finder all'editor."],
        "aboutCollection": ["fr": "Fait partie du DESKTOP MAC TOOLKIT", "en": "Part of the DESKTOP MAC TOOLKIT", "es": "Parte del DESKTOP MAC TOOLKIT", "it": "Parte del DESKTOP MAC TOOLKIT"],
        "aboutAuthors": ["fr": "Starbudweiser & Claude Code (Anthropic)", "en": "Starbudweiser & Claude Code (Anthropic)", "es": "Starbudweiser & Claude Code (Anthropic)", "it": "Starbudweiser & Claude Code (Anthropic)"],
        "aboutLicense": ["fr": "Licence MIT. © 2026 Starbudweiser.", "en": "MIT License. © 2026 Starbudweiser.", "es": "Licencia MIT. © 2026 Starbudweiser.", "it": "Licenza MIT. © 2026 Starbudweiser."],
        "aboutDisclaimer": ["fr": "Fourni en l'état, sans garantie. Gardez une copie de vos fichiers originaux.", "en": "Provided as is, without warranty. Keep a copy of your original files.", "es": "Se ofrece tal cual, sin garantía. Conserve una copia de sus archivos originales.", "it": "Fornito così com'è, senza garanzia. Conserva una copia dei file originali."],
        "aboutCredit": ["fr": "Inspiré de Fission et de Sound Studio, sans lien avec Rogue Amoeba ni Felt Tip.", "en": "Inspired by Fission and Sound Studio, not affiliated with Rogue Amoeba or Felt Tip.", "es": "Inspirado en Fission y Sound Studio, sin relación con Rogue Amoeba ni Felt Tip.", "it": "Ispirato a Fission e Sound Studio, senza legami con Rogue Amoeba o Felt Tip."],
        "support": ["fr": "Soutenir le projet", "en": "Support the project", "es": "Apoyar el proyecto", "it": "Sostieni il progetto"],
        "fxScopeSel": ["fr": "Appliqué à la sélection", "en": "Applied to the selection", "es": "Aplicado a la selección", "it": "Applicato alla selezione"],
        "fxScopeAll": ["fr": "Appliqué à tout le fichier", "en": "Applied to the whole file", "es": "Aplicado a todo el archivo", "it": "Applicato a tutto il file"],
        "fxRecipes": ["fr": "Recettes", "en": "Recipes", "es": "Recetas", "it": "Ricette"],
        "fxFilters": ["fr": "Filtres", "en": "Filters", "es": "Filtros", "it": "Filtri"],
        "fxLevels": ["fr": "Niveaux", "en": "Levels", "es": "Niveles", "it": "Livelli"],
        "fxApply": ["fr": "Appliquer", "en": "Apply", "es": "Aplicar", "it": "Applica"],
        "rVoicePro": ["fr": "Voix pro", "en": "Pro voice", "es": "Voz pro", "it": "Voce pro"],
        "rVoiceProD": ["fr": "Voix propre (studio, bureau calme) : podcast, vidéo, −16 LUFS.", "en": "Clean voice (studio, quiet office): podcast, video, −16 LUFS.", "es": "Voz limpia (estudio, oficina tranquila): pódcast, vídeo, −16 LUFS.", "it": "Voce pulita (studio, ufficio tranquillo): podcast, video, −16 LUFS."],
        "rInterview": ["fr": "Interview bruyante", "en": "Noisy interview", "es": "Entrevista ruidosa", "it": "Intervista rumorosa"],
        "rInterviewD": ["fr": "Terrain, pièce qui résonne : voix isolée, compression radio, −16 LUFS.", "en": "Field recording, echoey room: voice isolated, radio compression, −16 LUFS.", "es": "Exterior, sala con eco: voz aislada, compresión radio, −16 LUFS.", "it": "Registrazione sul campo, stanza con eco: voce isolata, compressione radio, −16 LUFS."],
        "rNarration": ["fr": "Voix off chaleureuse", "en": "Warm narration", "es": "Narración cálida", "it": "Narrazione calda"],
        "rNarrationD": ["fr": "Narration, livre audio : voix ronde et régulière, −18 LUFS.", "en": "Narration, audiobook: round, even voice, −18 LUFS.", "es": "Narración, audiolibro: voz redonda y regular, −18 LUFS.", "it": "Narrazione, audiolibro: voce piena e regolare, −18 LUFS."],
        "rInstrument": ["fr": "Instrument / échantillon", "en": "Instrument / sample", "es": "Instrumento / muestra", "it": "Strumento / campione"],
        "rInstrumentD": ["fr": "Nettoyage doux, graves conservés, compression légère, −14 LUFS.", "en": "Gentle cleanup, bass kept, light compression, −14 LUFS.", "es": "Limpieza suave, graves conservados, compresión ligera, −14 LUFS.", "it": "Pulizia leggera, bassi conservati, compressione lieve, −14 LUFS."],
        "fIsolate": ["fr": "Isoler la voix", "en": "Isolate the voice", "es": "Aislar la voz", "it": "Isola la voce"],
        "fModelGet": ["fr": "Télécharger le moteur haute qualité", "en": "Download the high-quality engine", "es": "Descargar el motor de alta calidad", "it": "Scarica il motore ad alta qualità"],
        "fModelWhy": ["fr": "%d Mo. Sans lui : moteur d'Apple.", "en": "%d MB. Without it: Apple's engine.", "es": "%d MB. Sin él: motor de Apple.", "it": "%d MB. Senza: motore di Apple."],
        "fModelLoading": ["fr": "Téléchargement… %d %%", "en": "Downloading… %d%%", "es": "Descargando… %d %%", "it": "Download… %d%%"],
        "fIsolateD": ["fr": "Garde la voix et retire la musique, la rue et les bruits autour. Tout se passe sur le Mac.", "en": "Keeps the voice and removes music, street noise and other sounds. Everything runs on your Mac.", "es": "Conserva la voz y quita la música, la calle y otros ruidos. Todo se procesa en el Mac.", "it": "Tiene la voce e toglie musica, traffico e altri rumori. Tutto avviene sul Mac."],
        "fDenoise": ["fr": "Réduire le bruit", "en": "Reduce noise", "es": "Reducir ruido", "it": "Riduci rumore"],
        "fDenoiseD": ["fr": "Mesure le bruit de fond (souffle, ventilateur) et l'atténue sans abîmer la voix.", "en": "Measures the background noise (hiss, fan) and lowers it without harming the voice.", "es": "Mide el ruido de fondo (soplido, ventilador) y lo atenúa sin dañar la voz.", "it": "Misura il rumore di fondo (fruscio, ventola) e lo attenua senza rovinare la voce."],
        "fClean": ["fr": "Nettoyer", "en": "Clean up", "es": "Limpiar", "it": "Pulisci"],
        "fCleanD": ["fr": "Coupe les grondements graves et supprime le ronflement secteur 50/60 Hz.", "en": "Cuts low rumble and removes 50/60 Hz mains hum.", "es": "Corta los rumores graves y elimina el zumbido de red de 50/60 Hz.", "it": "Taglia i rimbombi gravi ed elimina il ronzio di rete a 50/60 Hz."],
        "fEQ": ["fr": "Égaliser la voix", "en": "Voice EQ", "es": "Ecualizar la voz", "it": "Equalizza la voce"],
        "fEQD": ["fr": "Voix : claire et présente · Chaleur : ronde · Brillance : aérienne.", "en": "Voice: clear and present · Warm: round · Bright: airy.", "es": "Voz: clara y presente · Cálida: redonda · Brillante: aireada.", "it": "Voce: chiara e presente · Calda: rotonda · Brillante: aerea."],
        "fComp": ["fr": "Compresser", "en": "Compress", "es": "Comprimir", "it": "Comprimi"],
        "fCompD": ["fr": "Resserre la dynamique pour une voix régulière ; le niveau perçu est conservé.", "en": "Tightens dynamics for an even voice; perceived level is kept.", "es": "Reduce la dinámica para una voz regular; se conserva el nivel percibido.", "it": "Riduce la dinamica per una voce regolare; il livello percepito è mantenuto."],
        "fLoud": ["fr": "Régler la sonie", "en": "Set loudness", "es": "Ajustar la sonoridad", "it": "Imposta il volume percepito"],
        "fLoudD": ["fr": "Volume perçu cible en LUFS : −23 télé, −16 podcast, −14 streaming. Limiteur à −1 dB.", "en": "Target perceived volume in LUFS: −23 TV, −16 podcast, −14 streaming. −1 dB limiter.", "es": "Volumen percibido objetivo en LUFS: −23 TV, −16 pódcast, −14 streaming. Limitador a −1 dB.", "it": "Volume percepito obiettivo in LUFS: −23 TV, −16 podcast, −14 streaming. Limitatore a −1 dB."],
        "sLight": ["fr": "Léger", "en": "Light", "es": "Suave", "it": "Leggero"],
        "sMedium": ["fr": "Moyen", "en": "Medium", "es": "Medio", "it": "Medio"],
        "sStrong": ["fr": "Fort", "en": "Strong", "es": "Fuerte", "it": "Forte"],
        "eqVoice": ["fr": "Voix", "en": "Voice", "es": "Voz", "it": "Voce"],
        "eqWarm": ["fr": "Chaleur", "en": "Warm", "es": "Cálida", "it": "Calda"],
        "eqBright": ["fr": "Brillance", "en": "Bright", "es": "Brillante", "it": "Brillante"],
        "cSoft": ["fr": "Doux", "en": "Soft", "es": "Suave", "it": "Dolce"],
        "cStudio": ["fr": "Studio", "en": "Studio", "es": "Estudio", "it": "Studio"],
        "cRadio": ["fr": "Radio", "en": "Radio", "es": "Radio", "it": "Radio"],
        "lTV": ["fr": "−23", "en": "−23", "es": "−23", "it": "−23"],
        "lPod": ["fr": "−16", "en": "−16", "es": "−16", "it": "−16"],
        "lStream": ["fr": "−14", "en": "−14", "es": "−14", "it": "−14"],
        "filterSilent": ["fr": "Rien d'audible à traiter.", "en": "Nothing audible to process.", "es": "Nada audible que procesar.", "it": "Niente di udibile da elaborare."],
        "homeDrop": ["fr": "Déposez un fichier audio ici", "en": "Drop an audio file here", "es": "Suelte aquí un archivo de audio", "it": "Trascina qui un file audio"],
        "homeOpen": ["fr": "Ouvrir un fichier…", "en": "Open a file…", "es": "Abrir un archivo…", "it": "Apri un file…"],
        "homeRecent": ["fr": "Récents", "en": "Recent", "es": "Recientes", "it": "Recenti"],
        "homeHint": ["fr": "Pour convertir : clic droit sur un fichier audio dans le Finder.", "en": "To convert: right-click an audio file in the Finder.", "es": "Para convertir: clic derecho en un archivo de audio en el Finder.", "it": "Per convertire: clic destro su un file audio nel Finder."],
        "importTitle": ["fr": "Importer des échantillons…", "en": "Import samples…", "es": "Importar muestras…", "it": "Importa campioni…"],
        "importing": ["fr": "Import…", "en": "Importing…", "es": "Importando…", "it": "Importazione…"],
        "samples": ["fr": "Échantillons", "en": "Samples", "es": "Muestras", "it": "Campioni"],
        "insertHere": ["fr": "Insérer dans cette timeline…", "en": "Insert into this timeline…", "es": "Insertar en esta línea de tiempo…", "it": "Inserisci in questa timeline…"],
        "newTimelines": ["fr": "Ouvrir dans de nouvelles timelines…", "en": "Open in new timelines…", "es": "Abrir en nuevas líneas de tiempo…", "it": "Apri in nuove timeline…"],
        "scopeThis": ["fr": "Cette timeline", "en": "This timeline", "es": "Esta línea de tiempo", "it": "Questa timeline"],
        "scopeAll": ["fr": "Toutes (%d)", "en": "All (%d)", "es": "Todas (%d)", "it": "Tutte (%d)"],
        "exportAll": ["fr": "Tout exporter", "en": "Export all", "es": "Exportar todo", "it": "Esporta tutto"],
        "sc_normalize": ["fr": "Normaliser", "en": "Normalize", "es": "Normalizar", "it": "Normalizza"],
        "sc_normalize_s": ["fr": "Normaliser", "en": "Normalize", "es": "Normalizar", "it": "Normalizza"],
        "sc_isolate": ["fr": "Isoler et nettoyer la voix", "en": "Isolate and clean the voice", "es": "Aislar y limpiar la voz", "it": "Isola e pulisci la voce"],
        "sc_isolate_s": ["fr": "Isoler et nettoyer", "en": "Isolate & clean", "es": "Aislar y limpiar", "it": "Isola e pulisci"],
        "sc_compress": ["fr": "Compression studio", "en": "Studio compression", "es": "Compresión de estudio", "it": "Compressione studio"],
        "sc_compress_s": ["fr": "Compression", "en": "Compression", "es": "Compresión", "it": "Compressione"],
        "sc_voicePro": ["fr": "Voix pro (recette complète)", "en": "Pro voice (full recipe)", "es": "Voz pro (receta completa)", "it": "Voce pro (ricetta completa)"],
        "sc_voicePro_s": ["fr": "Voix pro", "en": "Pro voice", "es": "Voz pro", "it": "Voce pro"],
        "sc_eqVoice": ["fr": "Égaliser la voix", "en": "Voice EQ", "es": "Ecualizar la voz", "it": "Equalizza la voce"],
        "sc_eqVoice_s": ["fr": "Égaliseur", "en": "EQ", "es": "Ecualizador", "it": "Equalizzatore"],
        "sc_loudness": ["fr": "Sonie −16 LUFS", "en": "Loudness −16 LUFS", "es": "Sonoridad −16 LUFS", "it": "Volume −16 LUFS"],
        "sc_loudness_s": ["fr": "Sonie −16", "en": "Loudness −16", "es": "Sonoridad −16", "it": "Volume −16"],
        "setShortcuts": ["fr": "Raccourcis d'effets (fenêtre principale)", "en": "Effect shortcuts (main window)", "es": "Atajos de efectos (ventana principal)", "it": "Scorciatoie degli effetti (finestra principale)"],
        "recStart": ["fr": "Enregistrer au micro", "en": "Record from the microphone", "es": "Grabar con el micrófono", "it": "Registra dal microfono"],
        "recStop": ["fr": "Arrêter et garder", "en": "Stop and keep", "es": "Parar y conservar", "it": "Ferma e conserva"],
        "recDiscard": ["fr": "Abandonner", "en": "Discard", "es": "Descartar", "it": "Scarta"],
        "recRecording": ["fr": "Enregistrement en cours", "en": "Recording", "es": "Grabando", "it": "Registrazione in corso"],
        "recName": ["fr": "Enregistrement", "en": "Recording", "es": "Grabación", "it": "Registrazione"],
        "recDenied": ["fr": "L'accès au micro est refusé. Autorisez mSOUND dans Réglages Système › Confidentialité et sécurité › Micro.", "en": "Microphone access is denied. Allow mSOUND in System Settings › Privacy & Security › Microphone.", "es": "Se denegó el acceso al micrófono. Autorice mSOUND en Ajustes del Sistema › Privacidad y seguridad › Micrófono.", "it": "Accesso al microfono negato. Consenti mSOUND in Impostazioni di Sistema › Privacy e sicurezza › Microfono."],
        "recNoInput": ["fr": "Aucun micro détecté.", "en": "No microphone detected.", "es": "No se detecta ningún micrófono.", "it": "Nessun microfono rilevato."],
        "recFolder": ["fr": "Dossier des enregistrements", "en": "Recordings folder", "es": "Carpeta de grabaciones", "it": "Cartella delle registrazioni"],
        "recChoose": ["fr": "Choisir…", "en": "Choose…", "es": "Elegir…", "it": "Scegli…"],
        "recToggle": ["fr": "Enregistrer / Arrêter", "en": "Record / Stop", "es": "Grabar / Parar", "it": "Registra / Ferma"],
        "recNoSignal": ["fr": "Aucun signal du micro : vérifiez l'entrée choisie dans Réglages Système › Son.", "en": "No signal from the microphone: check the input selected in System Settings › Sound.", "es": "Sin señal del micrófono: compruebe la entrada elegida en Ajustes del Sistema › Sonido.", "it": "Nessun segnale dal microfono: controlla l'ingresso scelto in Impostazioni di Sistema › Audio."],
        "tabGeneral": ["fr": "Général", "en": "General", "es": "General", "it": "Generale"],
        "tabFinder": ["fr": "Menu du Finder", "en": "Finder menu", "es": "Menú del Finder", "it": "Menu del Finder"],
        "tabShortcuts": ["fr": "Raccourcis", "en": "Shortcuts", "es": "Atajos", "it": "Scorciatoie"],
        "keepShort": ["fr": "Garder", "en": "Crop", "es": "Recortar", "it": "Ritaglia"],
        "markerShort": ["fr": "Repère", "en": "Marker", "es": "Marcador", "it": "Marcatore"],
        "mergeShort": ["fr": "Importer un ou plusieurs échantillons (à la tête de lecture, sinon à la suite)", "en": "Import samples (at the playhead, otherwise at the end)", "es": "Importar muestras (en el cabezal, si no al final)", "it": "Importa campioni (alla testina, altrimenti in coda)"],
        "montage": ["fr": "Montage", "en": "Edit", "es": "Montaje", "it": "Montaggio"],
        "segments": ["fr": "Segments", "en": "Segments", "es": "Segmentos", "it": "Segmenti"],
        "file": ["fr": "Fichier", "en": "File", "es": "Archivo", "it": "File"],
        "selection": ["fr": "Sélection", "en": "Selection", "es": "Selección", "it": "Selezione"],
        "whole": ["fr": "Tout le fichier", "en": "Whole file", "es": "Archivo completo", "it": "Intero file"],
        "duration": ["fr": "Durée", "en": "Duration", "es": "Duración", "it": "Durata"],
        "sampleRate": ["fr": "Fréquence", "en": "Sample rate", "es": "Frecuencia", "it": "Frequenza"],
        "channels": ["fr": "Canaux", "en": "Channels", "es": "Canales", "it": "Canali"],
        "bitDepth": ["fr": "Profondeur", "en": "Bit depth", "es": "Profundidad", "it": "Profondità"],
        "size": ["fr": "Poids", "en": "Size", "es": "Tamaño", "it": "Dimensione"],
        "start": ["fr": "Début", "en": "Start", "es": "Inicio", "it": "Inizio"],
        "end": ["fr": "Fin", "en": "End", "es": "Fin", "it": "Fine"],
        "exportTitle": ["fr": "Convertir / exporter", "en": "Convert / export", "es": "Convertir / exportar", "it": "Converti / esporta"],
        "quality": ["fr": "Qualité", "en": "Quality", "es": "Calidad", "it": "Qualità"],
        "scope": ["fr": "Portée", "en": "Scope", "es": "Alcance", "it": "Ambito"],
        "exportSelection": ["fr": "Exporter la sélection", "en": "Export selection", "es": "Exportar selección", "it": "Esporta selezione"],
        "exportWhole": ["fr": "Exporter le fichier", "en": "Export file", "es": "Exportar archivo", "it": "Esporta file"],
        "edited": ["fr": "édité", "en": "edited", "es": "editado", "it": "modificato"],
        "selSuffix": ["fr": "sélection", "en": "selection", "es": "selección", "it": "selezione"],
        "loading": ["fr": "Calcul des formes d'onde…", "en": "Computing waveforms…", "es": "Calculando formas de onda…", "it": "Calcolo delle forme d'onda…"],
        "mergeMismatch": ["fr": "Fusion impossible : nombre de canaux ou fréquence différents.", "en": "Cannot merge: different channel count or sample rate.", "es": "No se puede unir: canales o frecuencia distintos.", "it": "Impossibile unire: canali o frequenza diversi."],
        "editWith": ["fr": "Éditer avec mSOUND", "en": "Edit with mSOUND", "es": "Editar con mSOUND", "it": "Modifica con mSOUND"],
        "about": ["fr": "À propos de mSOUND", "en": "About mSOUND", "es": "Acerca de mSOUND", "it": "Informazioni su mSOUND"],
        "quit": ["fr": "Quitter mSOUND", "en": "Quit mSOUND", "es": "Salir de mSOUND", "it": "Esci da mSOUND"],
        "menuFile": ["fr": "Fichier", "en": "File", "es": "Archivo", "it": "File"],
        "menuEdit": ["fr": "Édition", "en": "Edit", "es": "Edición", "it": "Modifica"],
        "menuPlay": ["fr": "Lecture", "en": "Playback", "es": "Reproducción", "it": "Riproduzione"],
        "menuWindow": ["fr": "Fenêtre", "en": "Window", "es": "Ventana", "it": "Finestra"],
        "open": ["fr": "Ouvrir…", "en": "Open…", "es": "Abrir…", "it": "Apri…"],
        "close": ["fr": "Fermer", "en": "Close", "es": "Cerrar", "it": "Chiudi"],
        "export": ["fr": "Exporter", "en": "Export", "es": "Exportar", "it": "Esporta"],
        "selectAll": ["fr": "Tout sélectionner", "en": "Select all", "es": "Seleccionar todo", "it": "Seleziona tutto"],
        "playPause": ["fr": "Lecture / Pause", "en": "Play / Pause", "es": "Reproducir / Pausa", "it": "Riproduci / Pausa"],
        "toStart": ["fr": "Aller au début", "en": "Go to start", "es": "Ir al inicio", "it": "Vai all'inizio"],
        "toEnd": ["fr": "Aller à la fin", "en": "Go to end", "es": "Ir al final", "it": "Vai alla fine"],
        "chMono": ["fr": "mono", "en": "mono", "es": "mono", "it": "mono"],
        "chStereo": ["fr": "stéréo", "en": "stereo", "es": "estéreo", "it": "stereo"],
        "chMany": ["fr": "%d canaux", "en": "%d channels", "es": "%d canales", "it": "%d canali"],
        "openFailed": ["fr": "Impossible d'ouvrir ce fichier audio.", "en": "Cannot open this audio file.", "es": "No se puede abrir este archivo de audio.", "it": "Impossibile aprire questo file audio."],
    ]

    public static func t(_ key: String) -> String { table[key]?[lang] ?? table[key]?["en"] ?? key }
    /// Taille de fichier dans l'unité de la langue (Mo en français, MB en anglais…).
    public static func size(_ bytes: Int) -> String {
        let f = ByteCountFormatter(); f.countStyle = .file; f.allowsNonnumericFormatting = false
        return f.string(fromByteCount: Int64(bytes))
    }
    public static func t(_ key: String, _ args: CVarArg...) -> String { String(format: t(key), arguments: args) }
}

public enum Prefs {
    /// Formats proposés par défaut dans le menu Finder (ordre d'affichage).
    public static let defaultMenuFormats = ["mp3", "m4a", "flac", "wav", "aiff", "alac", "edit"]
    public static let audioExtensions: Set<String> = ["wav", "wave", "aif", "aiff", "flac", "mp3", "m4a", "aac", "caf"]

    /// Domaine de préférences de l'appli à partir de l'identifiant de l'appli ou de son extension (…finder).
    public static func appDomain(forBundleID id: String) -> String {
        id.hasSuffix(".finder") ? String(id.dropLast(7)) : id
    }
    /// Schéma d'URL de l'appli : « msound » (version installée) ou « msound-dev ».
    public static func urlScheme(forDomain d: String) -> String { d.hasSuffix(".dev") ? "msound-dev" : "msound" }

    public static func menuFormats(domain: String) -> [String] {
        let saved = UserDefaults(suiteName: domain)?.stringArray(forKey: "menuFormats")
        return (saved?.isEmpty == false ? saved! : defaultMenuFormats)
    }
    public static var bitrate: Int {
        get { let v = UserDefaults.standard.integer(forKey: "bitrate"); return v > 0 ? v : 256 }
        set { UserDefaults.standard.set(newValue, forKey: "bitrate") }
    }
    public static func displayName(_ f: String) -> String {
        switch f { case "m4a": return "M4A (AAC)"; default: return f.uppercased() }
    }
}
