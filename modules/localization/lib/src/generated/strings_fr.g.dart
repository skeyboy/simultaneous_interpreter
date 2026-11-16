///
/// Generated file. Do not edit.
///
// coverage:ignore-file
// ignore_for_file: type=lint, unused_import
// dart format off

import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:slang/generated.dart';
import 'strings.g.dart';

// Path: <root>
class TranslationsFr extends Translations with BaseTranslations<AppLocale, Translations> {
	/// You can call this constructor and build your own translation instance of this locale.
	/// Constructing via the enum [AppLocale.build] is preferred.
	TranslationsFr({Map<String, Node>? overrides, PluralResolver? cardinalResolver, PluralResolver? ordinalResolver, TranslationMetadata<AppLocale, Translations>? meta})
		: assert(overrides == null, 'Set "translation_overrides: true" in order to enable this feature.'),
		  _meta = meta ?? TranslationMetadata(
		    locale: AppLocale.fr,
		    overrides: overrides ?? {},
		    cardinalResolver: cardinalResolver,
		    ordinalResolver: ordinalResolver,
		  ),
		  super(cardinalResolver: cardinalResolver, ordinalResolver: ordinalResolver) {
		_meta.setFlatMapFunction(_flatMapFunction);
	}

	/// Metadata for the translations of <fr>.
	final TranslationMetadata<AppLocale, Translations> _meta;
	@override TranslationMetadata<AppLocale, Translations> get $meta => _meta;

	/// Access flat map
	@override dynamic operator[](String key) => _meta.getTranslation(key) ?? super[key];

	late final TranslationsFr _root = this; // ignore: unused_field

	@override 
	TranslationsFr $copyWith({TranslationMetadata<AppLocale, Translations>? meta}) => TranslationsFr(meta: meta ?? this.$meta);

	// Translations
	@override String get appTitle => 'Interprète simultané';
	@override String get workspaceTitle => 'Espace d’interprétation';
	@override String get sendEvent => 'Envoyer un événement Flutter';
	@override String get retry => 'Réessayer';
	@override String get webError => 'Échec du chargement de la page web';
	@override String get unsupported => 'Cette version prend uniquement en charge Windows';
	@override String get startupError => 'Échec de l’initialisation de WebView2. Vérifiez que Microsoft Edge WebView2 Runtime est installé.';
	@override late final _Translations$closeConfirmation$fr closeConfirmation = _Translations$closeConfirmation$fr._(_root);
	@override late final _Translations$common$fr common = _Translations$common$fr._(_root);
	@override late final _Translations$developer$fr developer = _Translations$developer$fr._(_root);
	@override late final _Translations$workspace$fr workspace = _Translations$workspace$fr._(_root);
	@override late final _Translations$logs$fr logs = _Translations$logs$fr._(_root);
	@override late final _Translations$web$fr web = _Translations$web$fr._(_root);
	@override late final _Translations$native$fr native = _Translations$native$fr._(_root);
	@override late final _Translations$microphonePermission$fr microphonePermission = _Translations$microphonePermission$fr._(_root);
	@override late final _Translations$shortcuts$fr shortcuts = _Translations$shortcuts$fr._(_root);
}

// Path: closeConfirmation
class _Translations$closeConfirmation$fr extends Translations$closeConfirmation$en {
	_Translations$closeConfirmation$fr._(TranslationsFr root) : this._root = root, super.internal(root);

	final TranslationsFr _root; // ignore: unused_field

	// Translations
	@override String get title => 'Fermer la fenêtre d’Interprète simultané ?';
	@override String get description => 'La réduction dans la zone de notification maintient la page de la fenêtre principale et les services locaux en cours d’exécution. Les autres fenêtres ne sont pas affectées. Quitter l’application ferme toutes les fenêtres et arrête les services locaux.';
	@override String get skipForSession => 'Ne plus demander pendant cette session';
	@override String get skipForSessionHint => 'Réduire dans la zone de notification à la fermeture de la fenêtre principale';
	@override String get cancel => 'Annuler';
	@override String get exit => 'Quitter l’application';
	@override String get minimizeToTray => 'Réduire dans la zone de notification';
}

// Path: common
class _Translations$common$fr extends Translations$common$en {
	_Translations$common$fr._(TranslationsFr root) : this._root = root, super.internal(root);

	final TranslationsFr _root; // ignore: unused_field

	// Translations
	@override String get openLogs => 'Afficher les journaux';
	@override String get languageToggle => '中文 / English';
	@override String get refreshPage => 'Actualiser';
	@override String get goBack => 'Retour';
}

// Path: developer
class _Translations$developer$fr extends Translations$developer$en {
	_Translations$developer$fr._(TranslationsFr root) : this._root = root, super.internal(root);

	final TranslationsFr _root; // ignore: unused_field

	// Translations
	@override String get title => 'Interprète simultané · Démarrage développeur';
	@override String get heading => 'Mode développeur';
	@override String get description => 'Choisissez un répertoire HTML local ou saisissez une URL web pour ouvrir l’application.';
	@override String get directory => 'Répertoire HTML';
	@override String get directoryHint => 'Laissez vide pour utiliser la démo intégrée, ou saisissez le chemin absolu d’un répertoire';
	@override String get starting => 'Démarrage…';
	@override String get start => 'Démarrer les services et ouvrir l’application';
	@override String get url => 'URL web';
	@override String get urlHint => 'Par exemple http://localhost:5173 ou https://example.com';
	@override String get invalidUrl => 'Saisissez une URL web HTTP/HTTPS valide, par exemple http://localhost:5173';
	@override String get loadUrl => 'Charger la page web';
}

// Path: workspace
class _Translations$workspace$fr extends Translations$workspace$en {
	_Translations$workspace$fr._(TranslationsFr root) : this._root = root, super.internal(root);

	final TranslationsFr _root; // ignore: unused_field

	// Translations
	@override String get registerRuntime => 'Enregistrer runtimeBridge';
	@override String get removeRuntime => 'Supprimer runtimeBridge';
	@override String get noJsCall => 'JS n’a pas encore été appelé';
	@override String logsFailed({required Object error}) => 'Impossible d’ouvrir les journaux : ${error}';
	@override String sendFailed({required Object error}) => 'Échec de l’envoi du message : ${error}';
	@override String get messageSent => 'Message envoyé à la page web';
	@override String get sendMessage => 'Message Flutter → JS';
}

// Path: logs
class _Translations$logs$fr extends Translations$logs$en {
	_Translations$logs$fr._(TranslationsFr root) : this._root = root, super.internal(root);

	final TranslationsFr _root; // ignore: unused_field

	// Translations
	@override String get title => 'Interprète simultané · Journaux';
	@override String readFailed({required Object error}) => 'Impossible de lire les journaux : ${error}';
	@override String get resume => 'Reprendre';
	@override String get pause => 'Suspendre';
	@override String get clear => 'Effacer l’affichage';
	@override String get search => 'Rechercher dans les messages, les sources ou les ID de fenêtre';
	@override String get allLevels => 'Tous les niveaux';
	@override String summary({required Object count}) => '${count} entrées affichées · Jusqu’à 1000 en cache · Les plus récentes en premier';
	@override String get empty => 'Aucune entrée correspondante';
	@override String get window => 'Fenêtre';
}

// Path: web
class _Translations$web$fr extends Translations$web$en {
	_Translations$web$fr._(TranslationsFr root) : this._root = root, super.internal(root);

	final TranslationsFr _root; // ignore: unused_field

	// Translations
	@override String get pageTitle => 'Interprète simultané · Démo du pont';
	@override String get heading => 'Démo du pont Flutter ↔ Web';
	@override String get bridgeWaiting => 'En attente du pont…';
	@override String get microphoneHeading => 'Vérification matérielle du microphone';
	@override String get microphoneDescription => 'Vérifie localement les pistes du microphone et le niveau d’entrée. Le son n’est jamais enregistré, envoyé ni lu. Parlez pour voir le niveau ; les vérifications manuelles s’arrêtent automatiquement après 30 secondes.';
	@override String get microphoneStart => 'Démarrer la vérification';
	@override String get microphoneStop => 'Arrêter et libérer';
	@override String get microphoneVerify => 'Vérification automatique (libération après 2 secondes)';
	@override String get microphoneIdle => 'Pas encore vérifié';
	@override String get inputLevel => 'Niveau d’entrée';
	@override String get microphonePrompt => 'Démarrez une vérification pour demander l’accès au microphone';
	@override String get promiseHeading => 'JS → Flutter : Promise native et SDK';
	@override String get promiseDescription => 'Attendez d’abord interpreter.ready(). L’appel natif callHandler renvoie {ok, result/error} ; call du SDK renvoie result ou lève une Error avec un code.';
	@override String get rawCall => 'callHandler natif : état de la fenêtre';
	@override String get rawError => 'Erreur native : INVALID_REQUEST';
	@override String get sdkError => 'Erreur SDK : METHOD_NOT_FOUND';
	@override String get appInfo => 'Obtenir les informations de l’application';
	@override String get ping => 'Tester Ping';
	@override String get complex => 'Texte chinois et objets imbriqués';
	@override String get array => 'Tableau';
	@override String get empty => 'Omettre data ({} par défaut)';
	@override String get nullData => 'null explicite (renvoie null)';
	@override String get handlersHeading => 'Handlers nommés et enregistrement dynamique';
	@override String get handlersDescription => 'La vérification de plusieurs handlers appelle windowBridge, logBridge et echoBridge (key: invoke), puis vérifie que logBridge ne peut pas appeler les méthodes de fenêtre. Enregistrez le handler dynamique avec le bouton d’extension de la barre d’outils Flutter ; supprimez-le et rappelez-le pour observer l’échec.';
	@override String get multiHandler => 'Vérifier plusieurs handlers';
	@override String get runtimeHandler => 'Appeler runtimeBridge';
	@override String get openLogs => 'Afficher les journaux';
	@override String get writeLog => 'Envoyer un journal JS (renvoie null)';
	@override String get windowsHeading => 'Fenêtres natives';
	@override String get newWindow => 'Créer une fenêtre native';
	@override String get customWindow => 'Créer une fenêtre avec des paramètres';
	@override String get windowContext => 'Lire les paramètres de création de la fenêtre actuelle';
	@override String get pinWindow => 'Garder la fenêtre actuelle au premier plan';
	@override String get unpinWindow => 'Désactiver le maintien au premier plan';
	@override String get restoreNormal => 'Restaurer la fenêtre normale (position et taille en cache)';
	@override String get pinDescription => 'Les boutons appellent directement interpreterSetPinned avec un seul booléen : true pour garder au premier plan, false pour désactiver ce comportement.';
	@override String get width => 'Largeur';
	@override String get height => 'Hauteur';
	@override String get keep => 'Conserver';
	@override String get automatic => 'Automatique/en cache';
	@override String get windowMode => 'Mode de fenêtre';
	@override String get keepMode => 'Conserver le mode actuel';
	@override String get floating => 'floating (fenêtre flottante)';
	@override String get normal => 'normal (fenêtre standard)';
	@override String get resizePolicy => 'Redimensionnement de la fenêtre flottante';
	@override String get keepResize => 'Conserver le réglage actuel (désactivé par défaut en mode flottant)';
	@override String get allowResize => 'Autoriser le redimensionnement';
	@override String get disableResize => 'Interdire le redimensionnement';
	@override String get resize => 'Redimensionner la fenêtre';
	@override String get sizeDescription => 'Tous les champs d’interpreterSetWindowSize sont facultatifs. La largeur et la hauteur sont exprimées en pixels logiques de la zone d’affichage web (innerWidth/innerHeight), hors barre d’outils Flutter et zone d’état. X/Y sont les coordonnées physiques à l’écran du coin supérieur gauche du cadre extérieur. La première position flottante laisse une marge de 24 pixels logiques en haut à droite. Le retour au mode normal restaure la position et la taille en cache avant d’appliquer les positions explicites.';
	@override String get modeDescription => 'Les champs vides sont omis. Le passage à normal restaure la position, la taille et les commandes avant d’appliquer les dimensions fournies. Par défaut, floating reste au premier plan, peut être déplacée et ne peut pas être redimensionnée. Autoriser le redimensionnement active la manipulation des bords indépendamment du maintien au premier plan.';
	@override String get normalDescription => 'Le mode normal autorise toujours le redimensionnement et restaure la barre de titre, le menu système et les commandes d’agrandissement, de réduction et de fermeture. resizable: false s’applique uniquement au mode floating.';
	@override String get windowState => 'SDK : état de la fenêtre';
	@override String get windowTest => 'Vérifier les fonctions de fenêtre';
	@override String get windowTestDescription => 'La vérification modifie puis restaure le maintien au premier plan, puis crée une fenêtre enfant avec des paramètres chinois. Lisez ses paramètres de création dans la fenêtre enfant et fermez-la manuellement une fois terminé.';
	@override String get languageHeading => 'Langue de l’application';
	@override String get languageDescription => 'changeLang utilise le premier élément d’un tableau de langues (par exemple [\'en\']) pour changer la langue de l’application. Par défaut, la langue de l’appareil est utilisée ; system rétablit ce réglage. Le chinois et l’anglais sont pris en charge, avec l’anglais comme langue de repli.';
	@override String get chinese => '中文';
	@override String get systemLanguage => 'Suivre la langue de l’appareil';
	@override String get results => 'Résultats des appels';
	@override String get waiting => 'En attente d’un appel…';
	@override String get messagesHeading => 'Flutter → JS : receiveFlutter';
	@override String get messagesDescription => 'Cliquez sur le bouton de message ou de compteur de la barre d’outils Flutter pour voir {key, data}. Traitez native.message / native.counter selon la clé. L’envoi confirme uniquement l’exécution du script ; il n’attend pas de réponse du traitement web.';
	@override String get listen => 'Démarrer l’écoute';
	@override String get unlisten => 'Arrêter l’écoute';
	@override String get counter => 'Compteur natif :';
	@override String get noMessages => 'Aucun message Flutter reçu pour le moment';
	@override String get listening => 'Écoute de receiveFlutter en cours';
	@override String get notListening => 'Écoute arrêtée ; cliquez sur Démarrer l’écoute pour reprendre';
	@override String get parameterWindow => 'Interprète simultané · Fenêtre de paramètres';
	@override String get testWindow => 'Interprète simultané · Vérification des fenêtres';
	@override String get runtimeHint => 'Enregistrez d’abord runtimeBridge avec le bouton d’extension de la barre d’outils Flutter. Supprimez-le et rappelez-le pour observer l’échec.';
	@override String get bridgeReady => 'Pont prêt';
	@override String get bridgeUnavailable => 'Pont indisponible. Ouvrez cette page dans l’espace Flutter.';
	@override String get userStopped => 'Arrêté par l’utilisateur';
	@override String get microphonePassed => 'Vérification réussie ; microphone libéré';
	@override String get microphoneStopped => 'Vérification arrêtée';
	@override String get microphoneRequesting => 'Demande d’accès au microphone…';
	@override String get insecureContext => 'Ouvrez la démo locale de l’application ou une page HTTPS valide';
	@override String get permissionTimeout => 'La demande d’autorisation a expiré. Arrêtez et réessayez.';
	@override String get deviceDisconnected => 'Périphérique déconnecté';
	@override String get microphoneActive => 'Microphone ouvert ; parlez pour voir le niveau';
	@override String get verificationComplete => 'Vérification automatique terminée';
	@override String get checkComplete => 'Vérification de 30 secondes terminée';
	@override String get levelUnavailable => 'Piste audio ouverte ; l’affichage du niveau est indisponible dans cet environnement';
	@override String get permissionDenied => 'Vérifiez l’accès au microphone et aux applications de bureau dans Windows, les autorisations du site et la politique iframe';
	@override String get deviceMissing => 'Aucun microphone trouvé. Connectez un périphérique et réessayez.';
	@override String get deviceUnreadable => 'Impossible de lire le périphérique. Vérifiez son pilote ou s’il est utilisé par une autre application.';
	@override String get microphoneFailed => 'Échec de la vérification';
	@override String get pageHidden => 'Page masquée';
	@override String get shortcutHeading => 'Shortcut settings · Debug';
	@override String get shortcutDescription => 'Use simulated settings tests or real system hotkeys. Native bindings are saved independently and restored when this Debug demo starts again. Actions toggle demo state only; no translation service is started.';
	@override String get shortcutMode => 'Test mode';
	@override String get shortcutSimulated => 'Simulated · no system registration';
	@override String get shortcutNative => 'Native · global hotkeys';
	@override String get shortcutConnect => 'Connect native backend';
	@override String get shortcutAction => 'Demo action';
	@override String get shortcutInterpretation => 'Toggle demo interpretation';
	@override String get shortcutSubtitle => 'Toggle demo subtitles';
	@override String get shortcutKey => 'Function key';
	@override String get shortcutRecord => 'Record shortcut';
	@override String get shortcutRecordHint => 'Click Record, then press Ctrl/Alt + F-key; Esc cancels';
	@override String get shortcutCheck => 'Check conflicts';
	@override String get shortcutSave => 'Save / update selected action';
	@override String get shortcutEnable => 'Enable / disable selected action';
	@override String get shortcutDelete => 'Delete selected binding';
	@override String get shortcutRetry => 'Retry registration';
	@override String get shortcutRefresh => 'Read bindings / results';
	@override String get shortcutSimulationTests => 'Simulated failure and restore tests';
	@override String get shortcutSimulationHint => 'Simulation is isolated from system hotkeys and native settings. Restore recreates a service from an in-memory snapshot; refreshing this page clears simulated settings.';
	@override String get shortcutFailure => 'Next simulated save failure';
	@override String get shortcutFailureOccupied => 'System combination unavailable';
	@override String get shortcutFailureStore => 'Settings write failed';
	@override String get shortcutInject => 'Inject failure';
	@override String get shortcutRestore => 'Simulate service restart';
	@override String get shortcutSimFire => 'Simulate selected action';
	@override String get shortcutVerify => 'Run isolated simulated suite';
	@override String get shortcutNativeTests => 'Native tests: focus, background and persistence';
	@override String get shortcutNativeStep1 => 'Choose Native mode and save a binding. Assign the same key to the other action to check the conflict message. A disabled binding keeps its key reservation; delete or change it to release that reservation.';
	@override String get shortcutNativeStep2 => 'Press the saved key with the WebView focused, then while another app is focused, then minimized or hidden to the tray. Each accepted action must update the native counter without restoring the window.';
	@override String get shortcutNativeStep3 => 'Refresh this page, then exit and restart the Debug app. Open the built-in demo and press the saved key without saving again.';
	@override String get shortcutNativeStep4 => 'Read results after 1, 5 and 30 minutes in the background. Compare fired/complete records and focus state. Disabled/deleted bindings must stop responding; delete test bindings when finished.';
	@override String get shortcutBindings => 'Bindings and native execution history';
	@override String get shortcutResults => 'Test result';
	@override String get shortcutEvents => 'Web action counters and events';
	@override String get shortcutNativeHint => 'Real system registration in the Debug main window. Saved bindings stay active in simulation mode too; disable or delete them explicitly to release them.';
	@override String get shortcutConflict => 'This combination is already configured for another action. View saved bindings and change or delete the existing binding; this change was not saved.';
	@override String get shortcutOccupied => 'System registration failed: the combination may be reserved or used by another app. Choose another key or retry after releasing it. Existing settings are retained.';
	@override String get shortcutSaveFailed => 'Settings could not be saved. The previous binding is retained; inspect the results for cleanup errors.';
	@override String get shortcutRevision => 'Settings changed. Read the latest bindings and save again.';
	@override String get shortcutInvalidKey => 'Use Ctrl and/or Alt with F1–F24, excluding F12. Win/Meta and modifier-only bindings are unsupported.';
	@override String get shortcutNotReady => 'The web page is not ready. Reconnect after it finishes loading.';
	@override String get shortcutPrecheck => 'No configured conflict found. System availability is checked only when saving.';
	@override String get shortcutSaved => 'Native binding saved. Check registration and delivery status below.';
	@override String get shortcutSimSaved => 'Simulated binding saved; no system registration was made.';
	@override String get shortcutSelectSaved => 'Save the selected demo action first.';
	@override String get shortcutNativeUnavailable => 'Native tests require the built-in assets demo in the Debug main window. Simulation remains available; read backend results if initialization failed.';
	@override String get webShortcutHeading => 'Web-driven shortcuts · Debug';
	@override String get webShortcutDescription => 'The Web sends the complete configuration on startup and after edits. The app binds keys and returns the matching action. Input focus pauses registration.';
	@override String get webShortcutConfig => 'Configuration (enabled, bindings)';
	@override String get webShortcutApply => 'Apply configuration';
	@override String get webShortcutPause => 'Pause / resume';
	@override String get webShortcutHint => 'Initially disabled. Set enabled to true and apply to test F20; action names and keys are editable. Changes replace all bindings for this page.';
	@override String get webShortcutEvents => 'Actions received from the app';
	@override String get webShortcutLegacy => 'The section below exercises the separate persistent shortcut API.';
}

// Path: native
class _Translations$native$fr extends Translations$native$en {
	_Translations$native$fr._(TranslationsFr root) : this._root = root, super.internal(root);

	final TranslationsFr _root; // ignore: unused_field

	// Translations
	@override String get showMain => 'Afficher la fenêtre principale';
	@override String get exit => 'Quitter l’application';
	@override String get secondaryTitle => 'Interprète simultané · Fenêtre secondaire';
}

// Path: microphonePermission
class _Translations$microphonePermission$fr extends Translations$microphonePermission$en {
	_Translations$microphonePermission$fr._(TranslationsFr root) : this._root = root, super.internal(root);

	final TranslationsFr _root; // ignore: unused_field

	// Translations
	@override String get title => 'Autorisation du microphone';
	@override String get blockedTitle => 'Accès au microphone bloqué';
	@override String request({required Object origin}) => '${origin}\nDemande l’accès au microphone pour capter la voix.';
	@override String get blockedDescription => 'Activez l’accès au microphone et aux applications de bureau dans la confidentialité Windows, puis réessayez.';
	@override String get description => 'L’autorisation est conservée après redémarrage. L’accès au microphone dans Windows doit rester activé.';
	@override String get unknownStatus => 'État système inconnu. Vérifiez le résultat de la capture.';
	@override String get deny => 'Refuser';
	@override String get close => 'Fermer';
	@override String get openSettings => 'Paramètres du microphone';
	@override String get allow => 'Autoriser';
}

// Path: shortcuts
class _Translations$shortcuts$fr extends Translations$shortcuts$en {
	_Translations$shortcuts$fr._(TranslationsFr root) : this._root = root, super.internal(root);

	final TranslationsFr _root; // ignore: unused_field

	// Translations
	@override String get conflict => 'Cette combinaison est déjà attribuée. Modifiez ou supprimez le raccourci existant.';
	@override String get unavailable => 'Le système ne peut pas enregistrer cette combinaison. Choisissez une autre touche ou réessayez.';
	@override String get unsupportedKey => 'Utilisez Control ou Alt avec F1–F24, sauf F12.';
	@override String get unsupportedScope => 'Cette portée de raccourci est indisponible.';
	@override String get revision => 'Une autre fenêtre a modifié les réglages. Actualisez la page.';
	@override String get persistence => 'Échec de sauvegarde. Les réglages précédents sont conservés.';
	@override String get forbidden => 'Cette page ne peut pas gérer ces raccourcis.';
	@override String get stale => 'La page a changé. Reconnectez-vous.';
	@override String get notReady => 'La page web n’est pas prête.';
	@override String get actionMissing => 'Cette action n’est pas autorisée par l’application.';
	@override String get backend => 'Le service de raccourcis est indisponible.';
	@override String get invalid => 'Requête de raccourci invalide.';
	@override String get timeout => 'Délai dépassé. Vérifiez les réglages sauvegardés avant de réessayer.';
	@override String get closed => 'La connexion aux raccourcis est fermée.';
	@override String get cleanup => 'Échec de suppression des enregistrements. Réessayez avant de modifier les réglages.';
}

/// The flat map containing all translations for locale <fr>.
/// Only for edge cases! For simple maps, use the map function of this library.
///
/// The Dart AOT compiler has issues with very large switch statements,
/// so the map is split into smaller functions (512 entries each).
extension on TranslationsFr {
	dynamic _flatMapFunction(String path) {
		return switch (path) {
			'appTitle' => 'Interprète simultané',
			'workspaceTitle' => 'Espace d’interprétation',
			'sendEvent' => 'Envoyer un événement Flutter',
			'retry' => 'Réessayer',
			'webError' => 'Échec du chargement de la page web',
			'unsupported' => 'Cette version prend uniquement en charge Windows',
			'startupError' => 'Échec de l’initialisation de WebView2. Vérifiez que Microsoft Edge WebView2 Runtime est installé.',
			'closeConfirmation.title' => 'Fermer la fenêtre d’Interprète simultané ?',
			'closeConfirmation.description' => 'La réduction dans la zone de notification maintient la page de la fenêtre principale et les services locaux en cours d’exécution. Les autres fenêtres ne sont pas affectées. Quitter l’application ferme toutes les fenêtres et arrête les services locaux.',
			'closeConfirmation.skipForSession' => 'Ne plus demander pendant cette session',
			'closeConfirmation.skipForSessionHint' => 'Réduire dans la zone de notification à la fermeture de la fenêtre principale',
			'closeConfirmation.cancel' => 'Annuler',
			'closeConfirmation.exit' => 'Quitter l’application',
			'closeConfirmation.minimizeToTray' => 'Réduire dans la zone de notification',
			'common.openLogs' => 'Afficher les journaux',
			'common.languageToggle' => '中文 / English',
			'common.refreshPage' => 'Actualiser',
			'common.goBack' => 'Retour',
			'developer.title' => 'Interprète simultané · Démarrage développeur',
			'developer.heading' => 'Mode développeur',
			'developer.description' => 'Choisissez un répertoire HTML local ou saisissez une URL web pour ouvrir l’application.',
			'developer.directory' => 'Répertoire HTML',
			'developer.directoryHint' => 'Laissez vide pour utiliser la démo intégrée, ou saisissez le chemin absolu d’un répertoire',
			'developer.starting' => 'Démarrage…',
			'developer.start' => 'Démarrer les services et ouvrir l’application',
			'developer.url' => 'URL web',
			'developer.urlHint' => 'Par exemple http://localhost:5173 ou https://example.com',
			'developer.invalidUrl' => 'Saisissez une URL web HTTP/HTTPS valide, par exemple http://localhost:5173',
			'developer.loadUrl' => 'Charger la page web',
			'workspace.registerRuntime' => 'Enregistrer runtimeBridge',
			'workspace.removeRuntime' => 'Supprimer runtimeBridge',
			'workspace.noJsCall' => 'JS n’a pas encore été appelé',
			'workspace.logsFailed' => ({required Object error}) => 'Impossible d’ouvrir les journaux : ${error}',
			'workspace.sendFailed' => ({required Object error}) => 'Échec de l’envoi du message : ${error}',
			'workspace.messageSent' => 'Message envoyé à la page web',
			'workspace.sendMessage' => 'Message Flutter → JS',
			'logs.title' => 'Interprète simultané · Journaux',
			'logs.readFailed' => ({required Object error}) => 'Impossible de lire les journaux : ${error}',
			'logs.resume' => 'Reprendre',
			'logs.pause' => 'Suspendre',
			'logs.clear' => 'Effacer l’affichage',
			'logs.search' => 'Rechercher dans les messages, les sources ou les ID de fenêtre',
			'logs.allLevels' => 'Tous les niveaux',
			'logs.summary' => ({required Object count}) => '${count} entrées affichées · Jusqu’à 1000 en cache · Les plus récentes en premier',
			'logs.empty' => 'Aucune entrée correspondante',
			'logs.window' => 'Fenêtre',
			'web.pageTitle' => 'Interprète simultané · Démo du pont',
			'web.heading' => 'Démo du pont Flutter ↔ Web',
			'web.bridgeWaiting' => 'En attente du pont…',
			'web.microphoneHeading' => 'Vérification matérielle du microphone',
			'web.microphoneDescription' => 'Vérifie localement les pistes du microphone et le niveau d’entrée. Le son n’est jamais enregistré, envoyé ni lu. Parlez pour voir le niveau ; les vérifications manuelles s’arrêtent automatiquement après 30 secondes.',
			'web.microphoneStart' => 'Démarrer la vérification',
			'web.microphoneStop' => 'Arrêter et libérer',
			'web.microphoneVerify' => 'Vérification automatique (libération après 2 secondes)',
			'web.microphoneIdle' => 'Pas encore vérifié',
			'web.inputLevel' => 'Niveau d’entrée',
			'web.microphonePrompt' => 'Démarrez une vérification pour demander l’accès au microphone',
			'web.promiseHeading' => 'JS → Flutter : Promise native et SDK',
			'web.promiseDescription' => 'Attendez d’abord interpreter.ready(). L’appel natif callHandler renvoie {ok, result/error} ; call du SDK renvoie result ou lève une Error avec un code.',
			'web.rawCall' => 'callHandler natif : état de la fenêtre',
			'web.rawError' => 'Erreur native : INVALID_REQUEST',
			'web.sdkError' => 'Erreur SDK : METHOD_NOT_FOUND',
			'web.appInfo' => 'Obtenir les informations de l’application',
			'web.ping' => 'Tester Ping',
			'web.complex' => 'Texte chinois et objets imbriqués',
			'web.array' => 'Tableau',
			'web.empty' => 'Omettre data ({} par défaut)',
			'web.nullData' => 'null explicite (renvoie null)',
			'web.handlersHeading' => 'Handlers nommés et enregistrement dynamique',
			'web.handlersDescription' => 'La vérification de plusieurs handlers appelle windowBridge, logBridge et echoBridge (key: invoke), puis vérifie que logBridge ne peut pas appeler les méthodes de fenêtre. Enregistrez le handler dynamique avec le bouton d’extension de la barre d’outils Flutter ; supprimez-le et rappelez-le pour observer l’échec.',
			'web.multiHandler' => 'Vérifier plusieurs handlers',
			'web.runtimeHandler' => 'Appeler runtimeBridge',
			'web.openLogs' => 'Afficher les journaux',
			'web.writeLog' => 'Envoyer un journal JS (renvoie null)',
			'web.windowsHeading' => 'Fenêtres natives',
			'web.newWindow' => 'Créer une fenêtre native',
			'web.customWindow' => 'Créer une fenêtre avec des paramètres',
			'web.windowContext' => 'Lire les paramètres de création de la fenêtre actuelle',
			'web.pinWindow' => 'Garder la fenêtre actuelle au premier plan',
			'web.unpinWindow' => 'Désactiver le maintien au premier plan',
			'web.restoreNormal' => 'Restaurer la fenêtre normale (position et taille en cache)',
			'web.pinDescription' => 'Les boutons appellent directement interpreterSetPinned avec un seul booléen : true pour garder au premier plan, false pour désactiver ce comportement.',
			'web.width' => 'Largeur',
			'web.height' => 'Hauteur',
			'web.keep' => 'Conserver',
			'web.automatic' => 'Automatique/en cache',
			'web.windowMode' => 'Mode de fenêtre',
			'web.keepMode' => 'Conserver le mode actuel',
			'web.floating' => 'floating (fenêtre flottante)',
			'web.normal' => 'normal (fenêtre standard)',
			'web.resizePolicy' => 'Redimensionnement de la fenêtre flottante',
			'web.keepResize' => 'Conserver le réglage actuel (désactivé par défaut en mode flottant)',
			'web.allowResize' => 'Autoriser le redimensionnement',
			'web.disableResize' => 'Interdire le redimensionnement',
			'web.resize' => 'Redimensionner la fenêtre',
			'web.sizeDescription' => 'Tous les champs d’interpreterSetWindowSize sont facultatifs. La largeur et la hauteur sont exprimées en pixels logiques de la zone d’affichage web (innerWidth/innerHeight), hors barre d’outils Flutter et zone d’état. X/Y sont les coordonnées physiques à l’écran du coin supérieur gauche du cadre extérieur. La première position flottante laisse une marge de 24 pixels logiques en haut à droite. Le retour au mode normal restaure la position et la taille en cache avant d’appliquer les positions explicites.',
			'web.modeDescription' => 'Les champs vides sont omis. Le passage à normal restaure la position, la taille et les commandes avant d’appliquer les dimensions fournies. Par défaut, floating reste au premier plan, peut être déplacée et ne peut pas être redimensionnée. Autoriser le redimensionnement active la manipulation des bords indépendamment du maintien au premier plan.',
			'web.normalDescription' => 'Le mode normal autorise toujours le redimensionnement et restaure la barre de titre, le menu système et les commandes d’agrandissement, de réduction et de fermeture. resizable: false s’applique uniquement au mode floating.',
			'web.windowState' => 'SDK : état de la fenêtre',
			'web.windowTest' => 'Vérifier les fonctions de fenêtre',
			'web.windowTestDescription' => 'La vérification modifie puis restaure le maintien au premier plan, puis crée une fenêtre enfant avec des paramètres chinois. Lisez ses paramètres de création dans la fenêtre enfant et fermez-la manuellement une fois terminé.',
			'web.languageHeading' => 'Langue de l’application',
			'web.languageDescription' => 'changeLang utilise le premier élément d’un tableau de langues (par exemple [\'en\']) pour changer la langue de l’application. Par défaut, la langue de l’appareil est utilisée ; system rétablit ce réglage. Le chinois et l’anglais sont pris en charge, avec l’anglais comme langue de repli.',
			'web.chinese' => '中文',
			'web.systemLanguage' => 'Suivre la langue de l’appareil',
			'web.results' => 'Résultats des appels',
			'web.waiting' => 'En attente d’un appel…',
			'web.messagesHeading' => 'Flutter → JS : receiveFlutter',
			'web.messagesDescription' => 'Cliquez sur le bouton de message ou de compteur de la barre d’outils Flutter pour voir {key, data}. Traitez native.message / native.counter selon la clé. L’envoi confirme uniquement l’exécution du script ; il n’attend pas de réponse du traitement web.',
			'web.listen' => 'Démarrer l’écoute',
			'web.unlisten' => 'Arrêter l’écoute',
			'web.counter' => 'Compteur natif :',
			'web.noMessages' => 'Aucun message Flutter reçu pour le moment',
			'web.listening' => 'Écoute de receiveFlutter en cours',
			'web.notListening' => 'Écoute arrêtée ; cliquez sur Démarrer l’écoute pour reprendre',
			'web.parameterWindow' => 'Interprète simultané · Fenêtre de paramètres',
			'web.testWindow' => 'Interprète simultané · Vérification des fenêtres',
			'web.runtimeHint' => 'Enregistrez d’abord runtimeBridge avec le bouton d’extension de la barre d’outils Flutter. Supprimez-le et rappelez-le pour observer l’échec.',
			'web.bridgeReady' => 'Pont prêt',
			'web.bridgeUnavailable' => 'Pont indisponible. Ouvrez cette page dans l’espace Flutter.',
			'web.userStopped' => 'Arrêté par l’utilisateur',
			'web.microphonePassed' => 'Vérification réussie ; microphone libéré',
			'web.microphoneStopped' => 'Vérification arrêtée',
			'web.microphoneRequesting' => 'Demande d’accès au microphone…',
			'web.insecureContext' => 'Ouvrez la démo locale de l’application ou une page HTTPS valide',
			'web.permissionTimeout' => 'La demande d’autorisation a expiré. Arrêtez et réessayez.',
			'web.deviceDisconnected' => 'Périphérique déconnecté',
			'web.microphoneActive' => 'Microphone ouvert ; parlez pour voir le niveau',
			'web.verificationComplete' => 'Vérification automatique terminée',
			'web.checkComplete' => 'Vérification de 30 secondes terminée',
			'web.levelUnavailable' => 'Piste audio ouverte ; l’affichage du niveau est indisponible dans cet environnement',
			'web.permissionDenied' => 'Vérifiez l’accès au microphone et aux applications de bureau dans Windows, les autorisations du site et la politique iframe',
			'web.deviceMissing' => 'Aucun microphone trouvé. Connectez un périphérique et réessayez.',
			'web.deviceUnreadable' => 'Impossible de lire le périphérique. Vérifiez son pilote ou s’il est utilisé par une autre application.',
			'web.microphoneFailed' => 'Échec de la vérification',
			'web.pageHidden' => 'Page masquée',
			'web.shortcutHeading' => 'Shortcut settings · Debug',
			'web.shortcutDescription' => 'Use simulated settings tests or real system hotkeys. Native bindings are saved independently and restored when this Debug demo starts again. Actions toggle demo state only; no translation service is started.',
			'web.shortcutMode' => 'Test mode',
			'web.shortcutSimulated' => 'Simulated · no system registration',
			'web.shortcutNative' => 'Native · global hotkeys',
			'web.shortcutConnect' => 'Connect native backend',
			'web.shortcutAction' => 'Demo action',
			'web.shortcutInterpretation' => 'Toggle demo interpretation',
			'web.shortcutSubtitle' => 'Toggle demo subtitles',
			'web.shortcutKey' => 'Function key',
			'web.shortcutRecord' => 'Record shortcut',
			'web.shortcutRecordHint' => 'Click Record, then press Ctrl/Alt + F-key; Esc cancels',
			'web.shortcutCheck' => 'Check conflicts',
			'web.shortcutSave' => 'Save / update selected action',
			'web.shortcutEnable' => 'Enable / disable selected action',
			'web.shortcutDelete' => 'Delete selected binding',
			'web.shortcutRetry' => 'Retry registration',
			'web.shortcutRefresh' => 'Read bindings / results',
			'web.shortcutSimulationTests' => 'Simulated failure and restore tests',
			'web.shortcutSimulationHint' => 'Simulation is isolated from system hotkeys and native settings. Restore recreates a service from an in-memory snapshot; refreshing this page clears simulated settings.',
			'web.shortcutFailure' => 'Next simulated save failure',
			'web.shortcutFailureOccupied' => 'System combination unavailable',
			'web.shortcutFailureStore' => 'Settings write failed',
			'web.shortcutInject' => 'Inject failure',
			'web.shortcutRestore' => 'Simulate service restart',
			'web.shortcutSimFire' => 'Simulate selected action',
			'web.shortcutVerify' => 'Run isolated simulated suite',
			'web.shortcutNativeTests' => 'Native tests: focus, background and persistence',
			'web.shortcutNativeStep1' => 'Choose Native mode and save a binding. Assign the same key to the other action to check the conflict message. A disabled binding keeps its key reservation; delete or change it to release that reservation.',
			'web.shortcutNativeStep2' => 'Press the saved key with the WebView focused, then while another app is focused, then minimized or hidden to the tray. Each accepted action must update the native counter without restoring the window.',
			'web.shortcutNativeStep3' => 'Refresh this page, then exit and restart the Debug app. Open the built-in demo and press the saved key without saving again.',
			'web.shortcutNativeStep4' => 'Read results after 1, 5 and 30 minutes in the background. Compare fired/complete records and focus state. Disabled/deleted bindings must stop responding; delete test bindings when finished.',
			'web.shortcutBindings' => 'Bindings and native execution history',
			'web.shortcutResults' => 'Test result',
			'web.shortcutEvents' => 'Web action counters and events',
			'web.shortcutNativeHint' => 'Real system registration in the Debug main window. Saved bindings stay active in simulation mode too; disable or delete them explicitly to release them.',
			'web.shortcutConflict' => 'This combination is already configured for another action. View saved bindings and change or delete the existing binding; this change was not saved.',
			'web.shortcutOccupied' => 'System registration failed: the combination may be reserved or used by another app. Choose another key or retry after releasing it. Existing settings are retained.',
			'web.shortcutSaveFailed' => 'Settings could not be saved. The previous binding is retained; inspect the results for cleanup errors.',
			'web.shortcutRevision' => 'Settings changed. Read the latest bindings and save again.',
			'web.shortcutInvalidKey' => 'Use Ctrl and/or Alt with F1–F24, excluding F12. Win/Meta and modifier-only bindings are unsupported.',
			'web.shortcutNotReady' => 'The web page is not ready. Reconnect after it finishes loading.',
			'web.shortcutPrecheck' => 'No configured conflict found. System availability is checked only when saving.',
			'web.shortcutSaved' => 'Native binding saved. Check registration and delivery status below.',
			'web.shortcutSimSaved' => 'Simulated binding saved; no system registration was made.',
			'web.shortcutSelectSaved' => 'Save the selected demo action first.',
			'web.shortcutNativeUnavailable' => 'Native tests require the built-in assets demo in the Debug main window. Simulation remains available; read backend results if initialization failed.',
			'web.webShortcutHeading' => 'Web-driven shortcuts · Debug',
			'web.webShortcutDescription' => 'The Web sends the complete configuration on startup and after edits. The app binds keys and returns the matching action. Input focus pauses registration.',
			'web.webShortcutConfig' => 'Configuration (enabled, bindings)',
			'web.webShortcutApply' => 'Apply configuration',
			'web.webShortcutPause' => 'Pause / resume',
			'web.webShortcutHint' => 'Initially disabled. Set enabled to true and apply to test F20; action names and keys are editable. Changes replace all bindings for this page.',
			'web.webShortcutEvents' => 'Actions received from the app',
			'web.webShortcutLegacy' => 'The section below exercises the separate persistent shortcut API.',
			'native.showMain' => 'Afficher la fenêtre principale',
			'native.exit' => 'Quitter l’application',
			'native.secondaryTitle' => 'Interprète simultané · Fenêtre secondaire',
			'microphonePermission.title' => 'Autorisation du microphone',
			'microphonePermission.blockedTitle' => 'Accès au microphone bloqué',
			'microphonePermission.request' => ({required Object origin}) => '${origin}\nDemande l’accès au microphone pour capter la voix.',
			'microphonePermission.blockedDescription' => 'Activez l’accès au microphone et aux applications de bureau dans la confidentialité Windows, puis réessayez.',
			'microphonePermission.description' => 'L’autorisation est conservée après redémarrage. L’accès au microphone dans Windows doit rester activé.',
			'microphonePermission.unknownStatus' => 'État système inconnu. Vérifiez le résultat de la capture.',
			'microphonePermission.deny' => 'Refuser',
			'microphonePermission.close' => 'Fermer',
			'microphonePermission.openSettings' => 'Paramètres du microphone',
			'microphonePermission.allow' => 'Autoriser',
			'shortcuts.conflict' => 'Cette combinaison est déjà attribuée. Modifiez ou supprimez le raccourci existant.',
			'shortcuts.unavailable' => 'Le système ne peut pas enregistrer cette combinaison. Choisissez une autre touche ou réessayez.',
			'shortcuts.unsupportedKey' => 'Utilisez Control ou Alt avec F1–F24, sauf F12.',
			'shortcuts.unsupportedScope' => 'Cette portée de raccourci est indisponible.',
			'shortcuts.revision' => 'Une autre fenêtre a modifié les réglages. Actualisez la page.',
			'shortcuts.persistence' => 'Échec de sauvegarde. Les réglages précédents sont conservés.',
			'shortcuts.forbidden' => 'Cette page ne peut pas gérer ces raccourcis.',
			'shortcuts.stale' => 'La page a changé. Reconnectez-vous.',
			'shortcuts.notReady' => 'La page web n’est pas prête.',
			'shortcuts.actionMissing' => 'Cette action n’est pas autorisée par l’application.',
			'shortcuts.backend' => 'Le service de raccourcis est indisponible.',
			'shortcuts.invalid' => 'Requête de raccourci invalide.',
			'shortcuts.timeout' => 'Délai dépassé. Vérifiez les réglages sauvegardés avant de réessayer.',
			'shortcuts.closed' => 'La connexion aux raccourcis est fermée.',
			'shortcuts.cleanup' => 'Échec de suppression des enregistrements. Réessayez avant de modifier les réglages.',
			_ => null,
		};
	}
}
