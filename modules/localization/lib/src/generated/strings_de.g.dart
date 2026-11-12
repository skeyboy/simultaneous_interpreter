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
class TranslationsDe extends Translations with BaseTranslations<AppLocale, Translations> {
	/// You can call this constructor and build your own translation instance of this locale.
	/// Constructing via the enum [AppLocale.build] is preferred.
	TranslationsDe({Map<String, Node>? overrides, PluralResolver? cardinalResolver, PluralResolver? ordinalResolver, TranslationMetadata<AppLocale, Translations>? meta})
		: assert(overrides == null, 'Set "translation_overrides: true" in order to enable this feature.'),
		  _meta = meta ?? TranslationMetadata(
		    locale: AppLocale.de,
		    overrides: overrides ?? {},
		    cardinalResolver: cardinalResolver,
		    ordinalResolver: ordinalResolver,
		  ),
		  super(cardinalResolver: cardinalResolver, ordinalResolver: ordinalResolver) {
		_meta.setFlatMapFunction(_flatMapFunction);
	}

	/// Metadata for the translations of <de>.
	final TranslationMetadata<AppLocale, Translations> _meta;
	@override TranslationMetadata<AppLocale, Translations> get $meta => _meta;

	/// Access flat map
	@override dynamic operator[](String key) => _meta.getTranslation(key) ?? super[key];

	late final TranslationsDe _root = this; // ignore: unused_field

	@override 
	TranslationsDe $copyWith({TranslationMetadata<AppLocale, Translations>? meta}) => TranslationsDe(meta: meta ?? this.$meta);

	// Translations
	@override String get appTitle => 'Simultandolmetscher';
	@override String get workspaceTitle => 'Dolmetsch-Arbeitsbereich';
	@override String get sendEvent => 'Flutter-Ereignis senden';
	@override String get retry => 'Erneut versuchen';
	@override String get webError => 'Webseite konnte nicht geladen werden';
	@override String get unsupported => 'Diese Version unterstützt nur Windows';
	@override String get startupError => 'WebView2 konnte nicht initialisiert werden. Prüfen Sie, ob Microsoft Edge WebView2 Runtime installiert ist.';
	@override late final _Translations$closeConfirmation$de closeConfirmation = _Translations$closeConfirmation$de._(_root);
	@override late final _Translations$common$de common = _Translations$common$de._(_root);
	@override late final _Translations$developer$de developer = _Translations$developer$de._(_root);
	@override late final _Translations$workspace$de workspace = _Translations$workspace$de._(_root);
	@override late final _Translations$logs$de logs = _Translations$logs$de._(_root);
	@override late final _Translations$web$de web = _Translations$web$de._(_root);
	@override late final _Translations$native$de native = _Translations$native$de._(_root);
	@override late final _Translations$microphonePermission$de microphonePermission = _Translations$microphonePermission$de._(_root);
}

// Path: closeConfirmation
class _Translations$closeConfirmation$de extends Translations$closeConfirmation$en {
	_Translations$closeConfirmation$de._(TranslationsDe root) : this._root = root, super.internal(root);

	final TranslationsDe _root; // ignore: unused_field

	// Translations
	@override String get title => 'Simultandolmetscher-Fenster schließen?';
	@override String get description => 'Beim Minimieren in den Infobereich bleiben die Seite des Hauptfensters und die lokalen Dienste aktiv. Andere Fenster sind nicht betroffen. Beim Beenden der App werden alle Fenster geschlossen und die lokalen Dienste gestoppt.';
	@override String get skipForSession => 'Während dieser Sitzung nicht erneut fragen';
	@override String get skipForSessionHint => 'Beim Schließen des Hauptfensters in den Infobereich minimieren';
	@override String get cancel => 'Abbrechen';
	@override String get exit => 'App beenden';
	@override String get minimizeToTray => 'In den Infobereich minimieren';
}

// Path: common
class _Translations$common$de extends Translations$common$en {
	_Translations$common$de._(TranslationsDe root) : this._root = root, super.internal(root);

	final TranslationsDe _root; // ignore: unused_field

	// Translations
	@override String get openLogs => 'Protokolle anzeigen';
	@override String get languageToggle => '中文 / English';
}

// Path: developer
class _Translations$developer$de extends Translations$developer$en {
	_Translations$developer$de._(TranslationsDe root) : this._root = root, super.internal(root);

	final TranslationsDe _root; // ignore: unused_field

	// Translations
	@override String get title => 'Simultandolmetscher · Entwicklerstart';
	@override String get heading => 'Entwicklermodus';
	@override String get description => 'Wählen Sie ein lokales HTML-Verzeichnis oder geben Sie eine Web-URL ein, um die App zu öffnen.';
	@override String get directory => 'HTML-Verzeichnis';
	@override String get directoryHint => 'Für die integrierte Demo leer lassen oder einen absoluten Verzeichnispfad eingeben';
	@override String get starting => 'Wird gestartet…';
	@override String get start => 'Dienste starten und App öffnen';
	@override String get url => 'Web-URL';
	@override String get urlHint => 'Zum Beispiel http://localhost:5173 oder https://example.com';
	@override String get invalidUrl => 'Geben Sie eine gültige HTTP/HTTPS-Web-URL ein, zum Beispiel http://localhost:5173';
	@override String get loadUrl => 'Webseite laden';
}

// Path: workspace
class _Translations$workspace$de extends Translations$workspace$en {
	_Translations$workspace$de._(TranslationsDe root) : this._root = root, super.internal(root);

	final TranslationsDe _root; // ignore: unused_field

	// Translations
	@override String get registerRuntime => 'runtimeBridge registrieren';
	@override String get removeRuntime => 'runtimeBridge entfernen';
	@override String get noJsCall => 'JS wurde noch nicht aufgerufen';
	@override String logsFailed({required Object error}) => 'Protokolle konnten nicht geöffnet werden: ${error}';
	@override String sendFailed({required Object error}) => 'Nachricht konnte nicht gesendet werden: ${error}';
	@override String get messageSent => 'Nachricht an Webseite gesendet';
	@override String get sendMessage => 'Flutter → JS-Nachricht';
}

// Path: logs
class _Translations$logs$de extends Translations$logs$en {
	_Translations$logs$de._(TranslationsDe root) : this._root = root, super.internal(root);

	final TranslationsDe _root; // ignore: unused_field

	// Translations
	@override String get title => 'Simultandolmetscher · Protokolle';
	@override String readFailed({required Object error}) => 'Protokolle konnten nicht gelesen werden: ${error}';
	@override String get resume => 'Fortsetzen';
	@override String get pause => 'Pausieren';
	@override String get clear => 'Anzeige leeren';
	@override String get search => 'Nach Nachrichten, Quellen oder Fenster-IDs suchen';
	@override String get allLevels => 'Alle Stufen';
	@override String summary({required Object count}) => '${count} Einträge angezeigt · Bis zu 1000 zwischengespeichert · Neueste zuerst';
	@override String get empty => 'Keine passenden Protokolleinträge';
	@override String get window => 'Fenster';
}

// Path: web
class _Translations$web$de extends Translations$web$en {
	_Translations$web$de._(TranslationsDe root) : this._root = root, super.internal(root);

	final TranslationsDe _root; // ignore: unused_field

	// Translations
	@override String get pageTitle => 'Simultandolmetscher · Bridge-Demo';
	@override String get heading => 'Flutter ↔ Web-Bridge-Demo';
	@override String get bridgeWaiting => 'Warten auf die Bridge…';
	@override String get microphoneHeading => 'Mikrofon-Hardwareprüfung';
	@override String get microphoneDescription => 'Prüft Mikrofonspuren und Eingangspegel lokal. Audio wird weder gespeichert noch hochgeladen oder wiedergegeben. Sprechen Sie, um den Pegel zu sehen. Manuelle Prüfungen stoppen automatisch nach 30 Sekunden.';
	@override String get microphoneStart => 'Prüfung starten';
	@override String get microphoneStop => 'Stoppen und freigeben';
	@override String get microphoneVerify => 'Automatisch prüfen (Freigabe nach 2 Sekunden)';
	@override String get microphoneIdle => 'Noch nicht geprüft';
	@override String get inputLevel => 'Eingangspegel';
	@override String get microphonePrompt => 'Starten Sie eine Prüfung, um Mikrofonzugriff anzufordern';
	@override String get promiseHeading => 'JS → Flutter: natives Promise und SDK';
	@override String get promiseDescription => 'Warten Sie zuerst auf interpreter.ready(). Der native Aufruf callHandler gibt {ok, result/error} zurück. Der SDK-Aufruf call gibt result zurück oder wirft einen Error mit einem code.';
	@override String get rawCall => 'Nativer callHandler: Fensterstatus';
	@override String get rawError => 'Nativer Fehler: INVALID_REQUEST';
	@override String get sdkError => 'SDK-Fehler: METHOD_NOT_FOUND';
	@override String get appInfo => 'App-Informationen abrufen';
	@override String get ping => 'Ping testen';
	@override String get complex => 'Chinesischer Text und verschachtelte Objekte';
	@override String get array => 'Array';
	@override String get empty => 'data weglassen (Standard: {})';
	@override String get nullData => 'Explizites null (gibt null zurück)';
	@override String get handlersHeading => 'Benannte Handler und dynamische Registrierung';
	@override String get handlersDescription => 'Die Prüfung mehrerer Handler ruft windowBridge, logBridge und echoBridge (key: invoke) auf und prüft, dass logBridge keine Fenstermethoden aufrufen kann. Registrieren Sie den dynamischen Handler über die Erweiterungsschaltfläche der Flutter-Symbolleiste. Entfernen Sie ihn und rufen Sie ihn erneut auf, um den Fehler zu sehen.';
	@override String get multiHandler => 'Mehrere Handler prüfen';
	@override String get runtimeHandler => 'runtimeBridge aufrufen';
	@override String get openLogs => 'Protokolle anzeigen';
	@override String get writeLog => 'JS-Protokoll senden (gibt null zurück)';
	@override String get windowsHeading => 'Native Fenster';
	@override String get newWindow => 'Natives Fenster erstellen';
	@override String get customWindow => 'Fenster mit Parametern erstellen';
	@override String get windowContext => 'Erstellungsparameter des aktuellen Fensters lesen';
	@override String get pinWindow => 'Aktuelles Fenster immer im Vordergrund halten';
	@override String get unpinWindow => 'Immer im Vordergrund deaktivieren';
	@override String get restoreNormal => 'Normales Fenster wiederherstellen (gespeicherte Position und Größe)';
	@override String get pinDescription => 'Die Schaltflächen rufen interpreterSetPinned direkt mit einem booleschen Wert auf: true aktiviert das Anheften, false deaktiviert es.';
	@override String get width => 'Breite';
	@override String get height => 'Höhe';
	@override String get keep => 'Beibehalten';
	@override String get automatic => 'Automatisch/gespeichert';
	@override String get windowMode => 'Fenstermodus';
	@override String get keepMode => 'Aktuellen Modus beibehalten';
	@override String get floating => 'floating (schwebendes Fenster)';
	@override String get normal => 'normal (Standardfenster)';
	@override String get resizePolicy => 'Größenänderung im schwebenden Modus';
	@override String get keepResize => 'Aktuelle Einstellung beibehalten (beim Wechsel zu floating standardmäßig deaktiviert)';
	@override String get allowResize => 'Größenänderung erlauben';
	@override String get disableResize => 'Größenänderung verbieten';
	@override String get resize => 'Fenstergröße ändern';
	@override String get sizeDescription => 'Alle Felder von interpreterSetWindowSize sind optional. Breite und Höhe werden in logischen Pixeln des Web-Viewports (innerWidth/innerHeight) angegeben, ohne Flutter-Symbolleiste und Statusbereich. X/Y sind physische Bildschirmkoordinaten der linken oberen Ecke des äußeren Fensterrahmens. Die erste schwebende Position hat oben rechts 24 logische Pixel Abstand. Beim Zurückkehren zu normal werden Position und Größe aus dem Cache wiederhergestellt, bevor explizite Positionen angewendet werden.';
	@override String get modeDescription => 'Leere Felder werden nicht gesendet. Beim Wechsel zu normal werden Position, Größe und Bedienelemente wiederhergestellt, bevor die angegebenen Maße angewendet werden. floating ist standardmäßig immer im Vordergrund, verschiebbar und nicht in der Größe veränderbar. Das Erlauben der Größenänderung aktiviert das Ziehen an den Rändern unabhängig vom Anheften.';
	@override String get normalDescription => 'normal erlaubt immer Größenänderungen und stellt Titelleiste, Systemmenü sowie Maximieren, Minimieren und Schließen wieder her. resizable: false gilt nur im Modus floating.';
	@override String get windowState => 'SDK: Fensterstatus';
	@override String get windowTest => 'Fensterfunktionen prüfen';
	@override String get windowTestDescription => 'Die Prüfung schaltet das Anheften um und stellt den ursprünglichen Zustand wieder her. Anschließend wird ein untergeordnetes Fenster mit chinesischen Parametern erstellt. Lesen Sie dort die Erstellungsparameter und schließen Sie es danach manuell.';
	@override String get languageHeading => 'App-Sprache';
	@override String get languageDescription => 'changeLang verwendet den ersten Eintrag eines Spracharrays (z. B. [\'en\']), um die App-Sprache zu ändern. Standardmäßig wird die Gerätesprache verwendet; system stellt diese Einstellung wieder her. Chinesisch und Englisch werden unterstützt, mit Englisch als Rückfallsprache.';
	@override String get chinese => '中文';
	@override String get systemLanguage => 'Gerätesprache verwenden';
	@override String get results => 'Aufrufergebnisse';
	@override String get waiting => 'Warten auf einen Aufruf…';
	@override String get messagesHeading => 'Flutter → JS: receiveFlutter';
	@override String get messagesDescription => 'Klicken Sie in der Flutter-Symbolleiste auf die Nachrichten- oder Zählerschaltfläche, um {key, data} zu sehen. Verarbeiten Sie native.message / native.counter anhand des Schlüssels. Das Senden bestätigt nur die Skriptausführung und wartet nicht auf eine Antwort der Web-Anwendungslogik.';
	@override String get listen => 'Empfang starten';
	@override String get unlisten => 'Empfang stoppen';
	@override String get counter => 'Nativer Zähler:';
	@override String get noMessages => 'Noch keine Flutter-Nachrichten empfangen';
	@override String get listening => 'receiveFlutter wird empfangen';
	@override String get notListening => 'Empfang gestoppt; zum Fortsetzen auf Empfang starten klicken';
	@override String get parameterWindow => 'Simultandolmetscher · Parameterfenster';
	@override String get testWindow => 'Simultandolmetscher · Fensterprüfung';
	@override String get runtimeHint => 'Registrieren Sie runtimeBridge zuerst über die Erweiterungsschaltfläche der Flutter-Symbolleiste. Entfernen Sie es und rufen Sie es erneut auf, um den Fehler zu sehen.';
	@override String get bridgeReady => 'Bridge bereit';
	@override String get bridgeUnavailable => 'Bridge nicht verfügbar. Öffnen Sie diese Seite im Flutter-Arbeitsbereich.';
	@override String get userStopped => 'Vom Benutzer gestoppt';
	@override String get microphonePassed => 'Prüfung erfolgreich; Mikrofon freigegeben';
	@override String get microphoneStopped => 'Prüfung gestoppt';
	@override String get microphoneRequesting => 'Mikrofonzugriff wird angefordert…';
	@override String get insecureContext => 'Öffnen Sie die lokale App-Demo oder eine gültige HTTPS-Seite';
	@override String get permissionTimeout => 'Zeitüberschreitung bei der Berechtigungsanfrage. Stoppen Sie die Prüfung und versuchen Sie es erneut.';
	@override String get deviceDisconnected => 'Gerät getrennt';
	@override String get microphoneActive => 'Mikrofon geöffnet; sprechen Sie, um den Pegel zu sehen';
	@override String get verificationComplete => 'Automatische Prüfung abgeschlossen';
	@override String get checkComplete => '30-Sekunden-Prüfung abgeschlossen';
	@override String get levelUnavailable => 'Audiospur geöffnet; die Pegelanzeige ist in dieser Umgebung nicht verfügbar';
	@override String get permissionDenied => 'Prüfen Sie in Windows den Mikrofonzugriff und den Zugriff für Desktop-Apps sowie Website-Berechtigungen und die iframe-Richtlinie';
	@override String get deviceMissing => 'Kein Mikrofon gefunden. Schließen Sie ein Gerät an und versuchen Sie es erneut.';
	@override String get deviceUnreadable => 'Gerät kann nicht gelesen werden. Prüfen Sie den Treiber oder ob eine andere App es verwendet.';
	@override String get microphoneFailed => 'Prüfung fehlgeschlagen';
	@override String get pageHidden => 'Seite ausgeblendet';
}

// Path: native
class _Translations$native$de extends Translations$native$en {
	_Translations$native$de._(TranslationsDe root) : this._root = root, super.internal(root);

	final TranslationsDe _root; // ignore: unused_field

	// Translations
	@override String get showMain => 'Hauptfenster anzeigen';
	@override String get exit => 'App beenden';
	@override String get secondaryTitle => 'Simultandolmetscher · Zusatzfenster';
}

// Path: microphonePermission
class _Translations$microphonePermission$de extends Translations$microphonePermission$en {
	_Translations$microphonePermission$de._(TranslationsDe root) : this._root = root, super.internal(root);

	final TranslationsDe _root; // ignore: unused_field

	// Translations
	@override String get title => 'Mikrofonberechtigung';
	@override String get blockedTitle => 'Windows blockiert den Mikrofonzugriff';
	@override String request({required Object origin}) => '${origin} fordert für die Sprachaufnahme beim Dolmetschen Zugriff auf das Mikrofon an.';
	@override String get blockedDescription => 'Windows blockiert den Mikrofonzugriff. Prüfen Sie in den Datenschutzeinstellungen den Mikrofonzugriff und den Zugriff für Desktop-Apps. Versuchen Sie es anschließend auf der Webseite erneut.';
	@override String get description => 'Nur diese Webanfrage erlauben. Windows-Datenschutzeinstellungen, eine Stummschaltung oder die Nutzung durch eine andere App können die Aufnahme beeinträchtigen. Diese Berechtigung ändert keine Systemeinstellungen.';
	@override String get unknownStatus => 'Der Zugriffsstatus des Systems ist unbekannt. Das Aufnahmeergebnis zeigt, ob das Gerät verfügbar ist.';
	@override String get deny => 'Ablehnen';
	@override String get close => 'Schließen';
	@override String get openSettings => 'Windows-Mikrofoneinstellungen öffnen';
	@override String get allow => 'Erlauben';
}

/// The flat map containing all translations for locale <de>.
/// Only for edge cases! For simple maps, use the map function of this library.
///
/// The Dart AOT compiler has issues with very large switch statements,
/// so the map is split into smaller functions (512 entries each).
extension on TranslationsDe {
	dynamic _flatMapFunction(String path) {
		return switch (path) {
			'appTitle' => 'Simultandolmetscher',
			'workspaceTitle' => 'Dolmetsch-Arbeitsbereich',
			'sendEvent' => 'Flutter-Ereignis senden',
			'retry' => 'Erneut versuchen',
			'webError' => 'Webseite konnte nicht geladen werden',
			'unsupported' => 'Diese Version unterstützt nur Windows',
			'startupError' => 'WebView2 konnte nicht initialisiert werden. Prüfen Sie, ob Microsoft Edge WebView2 Runtime installiert ist.',
			'closeConfirmation.title' => 'Simultandolmetscher-Fenster schließen?',
			'closeConfirmation.description' => 'Beim Minimieren in den Infobereich bleiben die Seite des Hauptfensters und die lokalen Dienste aktiv. Andere Fenster sind nicht betroffen. Beim Beenden der App werden alle Fenster geschlossen und die lokalen Dienste gestoppt.',
			'closeConfirmation.skipForSession' => 'Während dieser Sitzung nicht erneut fragen',
			'closeConfirmation.skipForSessionHint' => 'Beim Schließen des Hauptfensters in den Infobereich minimieren',
			'closeConfirmation.cancel' => 'Abbrechen',
			'closeConfirmation.exit' => 'App beenden',
			'closeConfirmation.minimizeToTray' => 'In den Infobereich minimieren',
			'common.openLogs' => 'Protokolle anzeigen',
			'common.languageToggle' => '中文 / English',
			'developer.title' => 'Simultandolmetscher · Entwicklerstart',
			'developer.heading' => 'Entwicklermodus',
			'developer.description' => 'Wählen Sie ein lokales HTML-Verzeichnis oder geben Sie eine Web-URL ein, um die App zu öffnen.',
			'developer.directory' => 'HTML-Verzeichnis',
			'developer.directoryHint' => 'Für die integrierte Demo leer lassen oder einen absoluten Verzeichnispfad eingeben',
			'developer.starting' => 'Wird gestartet…',
			'developer.start' => 'Dienste starten und App öffnen',
			'developer.url' => 'Web-URL',
			'developer.urlHint' => 'Zum Beispiel http://localhost:5173 oder https://example.com',
			'developer.invalidUrl' => 'Geben Sie eine gültige HTTP/HTTPS-Web-URL ein, zum Beispiel http://localhost:5173',
			'developer.loadUrl' => 'Webseite laden',
			'workspace.registerRuntime' => 'runtimeBridge registrieren',
			'workspace.removeRuntime' => 'runtimeBridge entfernen',
			'workspace.noJsCall' => 'JS wurde noch nicht aufgerufen',
			'workspace.logsFailed' => ({required Object error}) => 'Protokolle konnten nicht geöffnet werden: ${error}',
			'workspace.sendFailed' => ({required Object error}) => 'Nachricht konnte nicht gesendet werden: ${error}',
			'workspace.messageSent' => 'Nachricht an Webseite gesendet',
			'workspace.sendMessage' => 'Flutter → JS-Nachricht',
			'logs.title' => 'Simultandolmetscher · Protokolle',
			'logs.readFailed' => ({required Object error}) => 'Protokolle konnten nicht gelesen werden: ${error}',
			'logs.resume' => 'Fortsetzen',
			'logs.pause' => 'Pausieren',
			'logs.clear' => 'Anzeige leeren',
			'logs.search' => 'Nach Nachrichten, Quellen oder Fenster-IDs suchen',
			'logs.allLevels' => 'Alle Stufen',
			'logs.summary' => ({required Object count}) => '${count} Einträge angezeigt · Bis zu 1000 zwischengespeichert · Neueste zuerst',
			'logs.empty' => 'Keine passenden Protokolleinträge',
			'logs.window' => 'Fenster',
			'web.pageTitle' => 'Simultandolmetscher · Bridge-Demo',
			'web.heading' => 'Flutter ↔ Web-Bridge-Demo',
			'web.bridgeWaiting' => 'Warten auf die Bridge…',
			'web.microphoneHeading' => 'Mikrofon-Hardwareprüfung',
			'web.microphoneDescription' => 'Prüft Mikrofonspuren und Eingangspegel lokal. Audio wird weder gespeichert noch hochgeladen oder wiedergegeben. Sprechen Sie, um den Pegel zu sehen. Manuelle Prüfungen stoppen automatisch nach 30 Sekunden.',
			'web.microphoneStart' => 'Prüfung starten',
			'web.microphoneStop' => 'Stoppen und freigeben',
			'web.microphoneVerify' => 'Automatisch prüfen (Freigabe nach 2 Sekunden)',
			'web.microphoneIdle' => 'Noch nicht geprüft',
			'web.inputLevel' => 'Eingangspegel',
			'web.microphonePrompt' => 'Starten Sie eine Prüfung, um Mikrofonzugriff anzufordern',
			'web.promiseHeading' => 'JS → Flutter: natives Promise und SDK',
			'web.promiseDescription' => 'Warten Sie zuerst auf interpreter.ready(). Der native Aufruf callHandler gibt {ok, result/error} zurück. Der SDK-Aufruf call gibt result zurück oder wirft einen Error mit einem code.',
			'web.rawCall' => 'Nativer callHandler: Fensterstatus',
			'web.rawError' => 'Nativer Fehler: INVALID_REQUEST',
			'web.sdkError' => 'SDK-Fehler: METHOD_NOT_FOUND',
			'web.appInfo' => 'App-Informationen abrufen',
			'web.ping' => 'Ping testen',
			'web.complex' => 'Chinesischer Text und verschachtelte Objekte',
			'web.array' => 'Array',
			'web.empty' => 'data weglassen (Standard: {})',
			'web.nullData' => 'Explizites null (gibt null zurück)',
			'web.handlersHeading' => 'Benannte Handler und dynamische Registrierung',
			'web.handlersDescription' => 'Die Prüfung mehrerer Handler ruft windowBridge, logBridge und echoBridge (key: invoke) auf und prüft, dass logBridge keine Fenstermethoden aufrufen kann. Registrieren Sie den dynamischen Handler über die Erweiterungsschaltfläche der Flutter-Symbolleiste. Entfernen Sie ihn und rufen Sie ihn erneut auf, um den Fehler zu sehen.',
			'web.multiHandler' => 'Mehrere Handler prüfen',
			'web.runtimeHandler' => 'runtimeBridge aufrufen',
			'web.openLogs' => 'Protokolle anzeigen',
			'web.writeLog' => 'JS-Protokoll senden (gibt null zurück)',
			'web.windowsHeading' => 'Native Fenster',
			'web.newWindow' => 'Natives Fenster erstellen',
			'web.customWindow' => 'Fenster mit Parametern erstellen',
			'web.windowContext' => 'Erstellungsparameter des aktuellen Fensters lesen',
			'web.pinWindow' => 'Aktuelles Fenster immer im Vordergrund halten',
			'web.unpinWindow' => 'Immer im Vordergrund deaktivieren',
			'web.restoreNormal' => 'Normales Fenster wiederherstellen (gespeicherte Position und Größe)',
			'web.pinDescription' => 'Die Schaltflächen rufen interpreterSetPinned direkt mit einem booleschen Wert auf: true aktiviert das Anheften, false deaktiviert es.',
			'web.width' => 'Breite',
			'web.height' => 'Höhe',
			'web.keep' => 'Beibehalten',
			'web.automatic' => 'Automatisch/gespeichert',
			'web.windowMode' => 'Fenstermodus',
			'web.keepMode' => 'Aktuellen Modus beibehalten',
			'web.floating' => 'floating (schwebendes Fenster)',
			'web.normal' => 'normal (Standardfenster)',
			'web.resizePolicy' => 'Größenänderung im schwebenden Modus',
			'web.keepResize' => 'Aktuelle Einstellung beibehalten (beim Wechsel zu floating standardmäßig deaktiviert)',
			'web.allowResize' => 'Größenänderung erlauben',
			'web.disableResize' => 'Größenänderung verbieten',
			'web.resize' => 'Fenstergröße ändern',
			'web.sizeDescription' => 'Alle Felder von interpreterSetWindowSize sind optional. Breite und Höhe werden in logischen Pixeln des Web-Viewports (innerWidth/innerHeight) angegeben, ohne Flutter-Symbolleiste und Statusbereich. X/Y sind physische Bildschirmkoordinaten der linken oberen Ecke des äußeren Fensterrahmens. Die erste schwebende Position hat oben rechts 24 logische Pixel Abstand. Beim Zurückkehren zu normal werden Position und Größe aus dem Cache wiederhergestellt, bevor explizite Positionen angewendet werden.',
			'web.modeDescription' => 'Leere Felder werden nicht gesendet. Beim Wechsel zu normal werden Position, Größe und Bedienelemente wiederhergestellt, bevor die angegebenen Maße angewendet werden. floating ist standardmäßig immer im Vordergrund, verschiebbar und nicht in der Größe veränderbar. Das Erlauben der Größenänderung aktiviert das Ziehen an den Rändern unabhängig vom Anheften.',
			'web.normalDescription' => 'normal erlaubt immer Größenänderungen und stellt Titelleiste, Systemmenü sowie Maximieren, Minimieren und Schließen wieder her. resizable: false gilt nur im Modus floating.',
			'web.windowState' => 'SDK: Fensterstatus',
			'web.windowTest' => 'Fensterfunktionen prüfen',
			'web.windowTestDescription' => 'Die Prüfung schaltet das Anheften um und stellt den ursprünglichen Zustand wieder her. Anschließend wird ein untergeordnetes Fenster mit chinesischen Parametern erstellt. Lesen Sie dort die Erstellungsparameter und schließen Sie es danach manuell.',
			'web.languageHeading' => 'App-Sprache',
			'web.languageDescription' => 'changeLang verwendet den ersten Eintrag eines Spracharrays (z. B. [\'en\']), um die App-Sprache zu ändern. Standardmäßig wird die Gerätesprache verwendet; system stellt diese Einstellung wieder her. Chinesisch und Englisch werden unterstützt, mit Englisch als Rückfallsprache.',
			'web.chinese' => '中文',
			'web.systemLanguage' => 'Gerätesprache verwenden',
			'web.results' => 'Aufrufergebnisse',
			'web.waiting' => 'Warten auf einen Aufruf…',
			'web.messagesHeading' => 'Flutter → JS: receiveFlutter',
			'web.messagesDescription' => 'Klicken Sie in der Flutter-Symbolleiste auf die Nachrichten- oder Zählerschaltfläche, um {key, data} zu sehen. Verarbeiten Sie native.message / native.counter anhand des Schlüssels. Das Senden bestätigt nur die Skriptausführung und wartet nicht auf eine Antwort der Web-Anwendungslogik.',
			'web.listen' => 'Empfang starten',
			'web.unlisten' => 'Empfang stoppen',
			'web.counter' => 'Nativer Zähler:',
			'web.noMessages' => 'Noch keine Flutter-Nachrichten empfangen',
			'web.listening' => 'receiveFlutter wird empfangen',
			'web.notListening' => 'Empfang gestoppt; zum Fortsetzen auf Empfang starten klicken',
			'web.parameterWindow' => 'Simultandolmetscher · Parameterfenster',
			'web.testWindow' => 'Simultandolmetscher · Fensterprüfung',
			'web.runtimeHint' => 'Registrieren Sie runtimeBridge zuerst über die Erweiterungsschaltfläche der Flutter-Symbolleiste. Entfernen Sie es und rufen Sie es erneut auf, um den Fehler zu sehen.',
			'web.bridgeReady' => 'Bridge bereit',
			'web.bridgeUnavailable' => 'Bridge nicht verfügbar. Öffnen Sie diese Seite im Flutter-Arbeitsbereich.',
			'web.userStopped' => 'Vom Benutzer gestoppt',
			'web.microphonePassed' => 'Prüfung erfolgreich; Mikrofon freigegeben',
			'web.microphoneStopped' => 'Prüfung gestoppt',
			'web.microphoneRequesting' => 'Mikrofonzugriff wird angefordert…',
			'web.insecureContext' => 'Öffnen Sie die lokale App-Demo oder eine gültige HTTPS-Seite',
			'web.permissionTimeout' => 'Zeitüberschreitung bei der Berechtigungsanfrage. Stoppen Sie die Prüfung und versuchen Sie es erneut.',
			'web.deviceDisconnected' => 'Gerät getrennt',
			'web.microphoneActive' => 'Mikrofon geöffnet; sprechen Sie, um den Pegel zu sehen',
			'web.verificationComplete' => 'Automatische Prüfung abgeschlossen',
			'web.checkComplete' => '30-Sekunden-Prüfung abgeschlossen',
			'web.levelUnavailable' => 'Audiospur geöffnet; die Pegelanzeige ist in dieser Umgebung nicht verfügbar',
			'web.permissionDenied' => 'Prüfen Sie in Windows den Mikrofonzugriff und den Zugriff für Desktop-Apps sowie Website-Berechtigungen und die iframe-Richtlinie',
			'web.deviceMissing' => 'Kein Mikrofon gefunden. Schließen Sie ein Gerät an und versuchen Sie es erneut.',
			'web.deviceUnreadable' => 'Gerät kann nicht gelesen werden. Prüfen Sie den Treiber oder ob eine andere App es verwendet.',
			'web.microphoneFailed' => 'Prüfung fehlgeschlagen',
			'web.pageHidden' => 'Seite ausgeblendet',
			'native.showMain' => 'Hauptfenster anzeigen',
			'native.exit' => 'App beenden',
			'native.secondaryTitle' => 'Simultandolmetscher · Zusatzfenster',
			'microphonePermission.title' => 'Mikrofonberechtigung',
			'microphonePermission.blockedTitle' => 'Windows blockiert den Mikrofonzugriff',
			'microphonePermission.request' => ({required Object origin}) => '${origin} fordert für die Sprachaufnahme beim Dolmetschen Zugriff auf das Mikrofon an.',
			'microphonePermission.blockedDescription' => 'Windows blockiert den Mikrofonzugriff. Prüfen Sie in den Datenschutzeinstellungen den Mikrofonzugriff und den Zugriff für Desktop-Apps. Versuchen Sie es anschließend auf der Webseite erneut.',
			'microphonePermission.description' => 'Nur diese Webanfrage erlauben. Windows-Datenschutzeinstellungen, eine Stummschaltung oder die Nutzung durch eine andere App können die Aufnahme beeinträchtigen. Diese Berechtigung ändert keine Systemeinstellungen.',
			'microphonePermission.unknownStatus' => 'Der Zugriffsstatus des Systems ist unbekannt. Das Aufnahmeergebnis zeigt, ob das Gerät verfügbar ist.',
			'microphonePermission.deny' => 'Ablehnen',
			'microphonePermission.close' => 'Schließen',
			'microphonePermission.openSettings' => 'Windows-Mikrofoneinstellungen öffnen',
			'microphonePermission.allow' => 'Erlauben',
			_ => null,
		};
	}
}
