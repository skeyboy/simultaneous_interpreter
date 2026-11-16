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
class TranslationsEs extends Translations with BaseTranslations<AppLocale, Translations> {
	/// You can call this constructor and build your own translation instance of this locale.
	/// Constructing via the enum [AppLocale.build] is preferred.
	TranslationsEs({Map<String, Node>? overrides, PluralResolver? cardinalResolver, PluralResolver? ordinalResolver, TranslationMetadata<AppLocale, Translations>? meta})
		: assert(overrides == null, 'Set "translation_overrides: true" in order to enable this feature.'),
		  _meta = meta ?? TranslationMetadata(
		    locale: AppLocale.es,
		    overrides: overrides ?? {},
		    cardinalResolver: cardinalResolver,
		    ordinalResolver: ordinalResolver,
		  ),
		  super(cardinalResolver: cardinalResolver, ordinalResolver: ordinalResolver) {
		_meta.setFlatMapFunction(_flatMapFunction);
	}

	/// Metadata for the translations of <es>.
	final TranslationMetadata<AppLocale, Translations> _meta;
	@override TranslationMetadata<AppLocale, Translations> get $meta => _meta;

	/// Access flat map
	@override dynamic operator[](String key) => _meta.getTranslation(key) ?? super[key];

	late final TranslationsEs _root = this; // ignore: unused_field

	@override 
	TranslationsEs $copyWith({TranslationMetadata<AppLocale, Translations>? meta}) => TranslationsEs(meta: meta ?? this.$meta);

	// Translations
	@override String get appTitle => 'Intérprete simultáneo';
	@override String get workspaceTitle => 'Espacio de interpretación';
	@override String get sendEvent => 'Enviar evento de Flutter';
	@override String get retry => 'Reintentar';
	@override String get webError => 'No se pudo cargar la página web';
	@override String get unsupported => 'Esta versión solo es compatible con Windows';
	@override String get startupError => 'No se pudo inicializar WebView2. Comprueba que Microsoft Edge WebView2 Runtime esté instalado.';
	@override late final _Translations$closeConfirmation$es closeConfirmation = _Translations$closeConfirmation$es._(_root);
	@override late final _Translations$common$es common = _Translations$common$es._(_root);
	@override late final _Translations$developer$es developer = _Translations$developer$es._(_root);
	@override late final _Translations$workspace$es workspace = _Translations$workspace$es._(_root);
	@override late final _Translations$logs$es logs = _Translations$logs$es._(_root);
	@override late final _Translations$web$es web = _Translations$web$es._(_root);
	@override late final _Translations$native$es native = _Translations$native$es._(_root);
	@override late final _Translations$microphonePermission$es microphonePermission = _Translations$microphonePermission$es._(_root);
	@override late final _Translations$shortcuts$es shortcuts = _Translations$shortcuts$es._(_root);
}

// Path: closeConfirmation
class _Translations$closeConfirmation$es extends Translations$closeConfirmation$en {
	_Translations$closeConfirmation$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get title => '¿Cerrar la ventana de Intérprete simultáneo?';
	@override String get description => 'Al minimizar a la bandeja del sistema, la página de la ventana principal y los servicios locales siguen ejecutándose. Las demás ventanas no se ven afectadas. Al salir de la aplicación se cierran todas las ventanas y se detienen los servicios locales.';
	@override String get skipForSession => 'No volver a preguntar durante esta sesión';
	@override String get skipForSessionHint => 'Minimizar a la bandeja del sistema al cerrar la ventana principal';
	@override String get cancel => 'Cancelar';
	@override String get exit => 'Salir de la aplicación';
	@override String get minimizeToTray => 'Minimizar a la bandeja';
}

// Path: common
class _Translations$common$es extends Translations$common$en {
	_Translations$common$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get openLogs => 'Ver registros';
	@override String get languageToggle => '中文 / English';
	@override String get refreshPage => 'Actualizar';
	@override String get goBack => 'Atrás';
}

// Path: developer
class _Translations$developer$es extends Translations$developer$en {
	_Translations$developer$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get title => 'Intérprete simultáneo · Inicio de desarrollo';
	@override String get heading => 'Modo de desarrollo';
	@override String get description => 'Elige un directorio HTML local o introduce una URL web para abrir la aplicación.';
	@override String get directory => 'Directorio HTML';
	@override String get directoryHint => 'Déjalo vacío para usar la demo integrada o introduce una ruta absoluta de directorio';
	@override String get starting => 'Iniciando…';
	@override String get start => 'Iniciar servicios y abrir la aplicación';
	@override String get url => 'URL web';
	@override String get urlHint => 'Por ejemplo, http://localhost:5173 o https://example.com';
	@override String get invalidUrl => 'Introduce una URL web HTTP/HTTPS válida, por ejemplo http://localhost:5173';
	@override String get loadUrl => 'Cargar página web';
}

// Path: workspace
class _Translations$workspace$es extends Translations$workspace$en {
	_Translations$workspace$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get registerRuntime => 'Registrar runtimeBridge';
	@override String get removeRuntime => 'Eliminar runtimeBridge';
	@override String get noJsCall => 'Todavía no se ha llamado a JS';
	@override String logsFailed({required Object error}) => 'No se pudieron abrir los registros: ${error}';
	@override String sendFailed({required Object error}) => 'No se pudo enviar el mensaje: ${error}';
	@override String get messageSent => 'Mensaje enviado a la página web';
	@override String get sendMessage => 'Mensaje Flutter → JS';
}

// Path: logs
class _Translations$logs$es extends Translations$logs$en {
	_Translations$logs$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get title => 'Intérprete simultáneo · Registros';
	@override String readFailed({required Object error}) => 'No se pudieron leer los registros: ${error}';
	@override String get resume => 'Reanudar';
	@override String get pause => 'Pausar';
	@override String get clear => 'Limpiar vista';
	@override String get search => 'Buscar mensajes, fuentes o ID de ventana';
	@override String get allLevels => 'Todos los niveles';
	@override String summary({required Object count}) => '${count} entradas visibles · Hasta 1000 en caché · Las más recientes primero';
	@override String get empty => 'No hay registros coincidentes';
	@override String get window => 'Ventana';
}

// Path: web
class _Translations$web$es extends Translations$web$en {
	_Translations$web$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get pageTitle => 'Intérprete simultáneo · Demo del puente';
	@override String get heading => 'Demo del puente Flutter ↔ Web';
	@override String get bridgeWaiting => 'Esperando al puente…';
	@override String get microphoneHeading => 'Comprobación del hardware del micrófono';
	@override String get microphoneDescription => 'Comprueba las pistas del micrófono y el nivel de entrada de forma local. El audio nunca se guarda, se sube ni se reproduce. Habla para ver el nivel; las comprobaciones manuales se detienen automáticamente tras 30 segundos.';
	@override String get microphoneStart => 'Iniciar comprobación';
	@override String get microphoneStop => 'Detener y liberar';
	@override String get microphoneVerify => 'Verificación automática (liberar tras 2 segundos)';
	@override String get microphoneIdle => 'Sin comprobar';
	@override String get inputLevel => 'Nivel de entrada';
	@override String get microphonePrompt => 'Inicia una comprobación para solicitar acceso al micrófono';
	@override String get promiseHeading => 'JS → Flutter: Promise nativa y SDK';
	@override String get promiseDescription => 'Espera primero a interpreter.ready(). La llamada nativa callHandler devuelve {ok, result/error}; call del SDK devuelve result o lanza un Error con un code.';
	@override String get rawCall => 'callHandler nativo: estado de la ventana';
	@override String get rawError => 'Error nativo: INVALID_REQUEST';
	@override String get sdkError => 'Error del SDK: METHOD_NOT_FOUND';
	@override String get appInfo => 'Obtener información de la aplicación';
	@override String get ping => 'Probar Ping';
	@override String get complex => 'Texto chino y objetos anidados';
	@override String get array => 'Array';
	@override String get empty => 'Omitir data ({} por defecto)';
	@override String get nullData => 'null explícito (devuelve null)';
	@override String get handlersHeading => 'Handlers con nombre y registro dinámico';
	@override String get handlersDescription => 'La comprobación de varios handlers llama a windowBridge, logBridge y echoBridge (key: invoke) y verifica que logBridge no pueda llamar a métodos de ventana. Registra el handler dinámico con el botón de extensión de la barra de herramientas de Flutter; elimínalo y vuelve a llamarlo para observar el fallo.';
	@override String get multiHandler => 'Verificar varios handlers';
	@override String get runtimeHandler => 'Llamar a runtimeBridge';
	@override String get openLogs => 'Ver registros';
	@override String get writeLog => 'Enviar registro JS (devuelve null)';
	@override String get windowsHeading => 'Ventanas nativas';
	@override String get newWindow => 'Crear ventana nativa';
	@override String get customWindow => 'Crear ventana con parámetros';
	@override String get windowContext => 'Leer parámetros de creación de la ventana actual';
	@override String get pinWindow => 'Mantener la ventana actual siempre visible';
	@override String get unpinWindow => 'Desactivar siempre visible';
	@override String get restoreNormal => 'Restaurar ventana normal (posición y tamaño en caché)';
	@override String get pinDescription => 'Los botones llaman directamente a interpreterSetPinned con un único booleano: true para mantener siempre visible y false para desactivarlo.';
	@override String get width => 'Ancho';
	@override String get height => 'Alto';
	@override String get keep => 'Mantener';
	@override String get automatic => 'Automático/en caché';
	@override String get windowMode => 'Modo de ventana';
	@override String get keepMode => 'Mantener el modo actual';
	@override String get floating => 'floating (ventana flotante)';
	@override String get normal => 'normal (ventana estándar)';
	@override String get resizePolicy => 'Ajuste de tamaño en modo flotante';
	@override String get keepResize => 'Mantener el ajuste actual (desactivado por defecto al pasar a flotante)';
	@override String get allowResize => 'Permitir cambiar el tamaño';
	@override String get disableResize => 'Impedir cambiar el tamaño';
	@override String get resize => 'Cambiar tamaño de la ventana';
	@override String get sizeDescription => 'Todos los campos de interpreterSetWindowSize son opcionales. El ancho y el alto son píxeles lógicos del área visible web (innerWidth/innerHeight), sin la barra de herramientas de Flutter ni el área de estado. X/Y son las coordenadas físicas de pantalla de la esquina superior izquierda del marco exterior. La primera posición flotante deja un margen de 24 píxeles lógicos en la esquina superior derecha. Al volver a normal se restauran la posición y el tamaño en caché antes de aplicar las posiciones explícitas.';
	@override String get modeDescription => 'Los campos vacíos no se envían. Al cambiar a normal se restauran la posición, el tamaño y los controles antes de aplicar las dimensiones indicadas. Por defecto, floating está siempre visible, se puede arrastrar y no permite cambiar el tamaño. Permitir el ajuste de tamaño habilita el cambio desde los bordes, independientemente de la fijación.';
	@override String get normalDescription => 'normal siempre permite cambiar el tamaño y restaura la barra de título, el menú del sistema y los controles para maximizar, minimizar y cerrar. resizable: false solo se aplica al modo floating.';
	@override String get windowState => 'SDK: estado de la ventana';
	@override String get windowTest => 'Verificar funciones de ventana';
	@override String get windowTestDescription => 'La comprobación alterna y restaura el estado de fijación actual, y crea una ventana secundaria con parámetros chinos. Lee sus parámetros de creación en esa ventana y ciérrala manualmente al terminar.';
	@override String get languageHeading => 'Idioma de la aplicación';
	@override String get languageDescription => 'changeLang usa el primer elemento de un array de idiomas (por ejemplo [\'en\']) para cambiar el idioma de la aplicación. Por defecto sigue el idioma del dispositivo; system restaura ese ajuste. Se admiten chino e inglés, con inglés como idioma de respaldo.';
	@override String get chinese => '中文';
	@override String get systemLanguage => 'Usar el idioma del dispositivo';
	@override String get results => 'Resultados de las llamadas';
	@override String get waiting => 'Esperando una llamada…';
	@override String get messagesHeading => 'Flutter → JS: receiveFlutter';
	@override String get messagesDescription => 'Haz clic en el botón de mensaje o contador de la barra de herramientas de Flutter para ver {key, data}. Procesa native.message / native.counter según la clave. El envío solo confirma la ejecución del script; no espera una respuesta de la lógica web.';
	@override String get listen => 'Iniciar escucha';
	@override String get unlisten => 'Detener escucha';
	@override String get counter => 'Contador nativo:';
	@override String get noMessages => 'Todavía no se han recibido mensajes de Flutter';
	@override String get listening => 'Escuchando receiveFlutter';
	@override String get notListening => 'Escucha detenida; haz clic en Iniciar escucha para reanudar';
	@override String get parameterWindow => 'Intérprete simultáneo · Ventana de parámetros';
	@override String get testWindow => 'Intérprete simultáneo · Comprobación de ventanas';
	@override String get runtimeHint => 'Registra primero runtimeBridge con el botón de extensión de la barra de herramientas de Flutter. Elimínalo y vuelve a llamarlo para observar el fallo.';
	@override String get bridgeReady => 'Puente listo';
	@override String get bridgeUnavailable => 'Puente no disponible. Abre esta página en el espacio de Flutter.';
	@override String get userStopped => 'Detenido por el usuario';
	@override String get microphonePassed => 'Comprobación superada; micrófono liberado';
	@override String get microphoneStopped => 'Comprobación detenida';
	@override String get microphoneRequesting => 'Solicitando acceso al micrófono…';
	@override String get insecureContext => 'Abre la demo local de la aplicación o una página HTTPS válida';
	@override String get permissionTimeout => 'La solicitud de permiso ha caducado. Detén la comprobación e inténtalo de nuevo.';
	@override String get deviceDisconnected => 'Dispositivo desconectado';
	@override String get microphoneActive => 'Micrófono abierto; habla para ver el nivel';
	@override String get verificationComplete => 'Verificación automática terminada';
	@override String get checkComplete => 'Comprobación de 30 segundos terminada';
	@override String get levelUnavailable => 'Pista de audio abierta; este entorno no permite mostrar el nivel';
	@override String get permissionDenied => 'Comprueba el acceso al micrófono y a las aplicaciones de escritorio en Windows, los permisos del sitio y la política de iframe';
	@override String get deviceMissing => 'No se encontró ningún micrófono. Conecta un dispositivo e inténtalo de nuevo.';
	@override String get deviceUnreadable => 'No se puede leer el dispositivo. Comprueba su controlador o si lo está usando otra aplicación.';
	@override String get microphoneFailed => 'Comprobación fallida';
	@override String get pageHidden => 'Página oculta';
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
class _Translations$native$es extends Translations$native$en {
	_Translations$native$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get showMain => 'Mostrar ventana principal';
	@override String get exit => 'Salir de la aplicación';
	@override String get secondaryTitle => 'Intérprete simultáneo · Ventana secundaria';
}

// Path: microphonePermission
class _Translations$microphonePermission$es extends Translations$microphonePermission$en {
	_Translations$microphonePermission$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get title => 'Permiso del micrófono';
	@override String get blockedTitle => 'Acceso al micrófono bloqueado';
	@override String request({required Object origin}) => '${origin}\nSolicita el micrófono para capturar voz.';
	@override String get blockedDescription => 'Active el acceso al micrófono y a las aplicaciones de escritorio en la privacidad de Windows y vuelva a intentarlo.';
	@override String get description => 'El permiso se conserva al reiniciar. El acceso al micrófono de Windows debe seguir activado.';
	@override String get unknownStatus => 'Estado del sistema desconocido. Compruebe la captura.';
	@override String get deny => 'Denegar';
	@override String get close => 'Cerrar';
	@override String get openSettings => 'Ajustes del micrófono';
	@override String get allow => 'Permitir';
}

// Path: shortcuts
class _Translations$shortcuts$es extends Translations$shortcuts$en {
	_Translations$shortcuts$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get conflict => 'Esta combinación ya está asignada. Cambie o elimine la asignación existente.';
	@override String get unavailable => 'El sistema no pudo registrar esta combinación. Elija otra tecla o reintente.';
	@override String get unsupportedKey => 'Use Control o Alt con F1–F24, excepto F12.';
	@override String get unsupportedScope => 'No se admite este ámbito de atajo.';
	@override String get revision => 'Otra ventana cambió los ajustes. Actualice la página.';
	@override String get persistence => 'No se pudieron guardar los ajustes. Se conservan los anteriores.';
	@override String get forbidden => 'Esta página no tiene permiso para gestionar estos atajos.';
	@override String get stale => 'La página cambió. Vuelva a conectarse.';
	@override String get notReady => 'La página web aún no está lista.';
	@override String get actionMissing => 'La aplicación no autoriza esta acción.';
	@override String get backend => 'El servicio de atajos no está disponible.';
	@override String get invalid => 'Solicitud de atajo no válida.';
	@override String get timeout => 'Se agotó el tiempo. Compruebe los ajustes guardados antes de reintentar.';
	@override String get closed => 'La conexión de atajos se cerró.';
	@override String get cleanup => 'No se pudieron liberar los registros. Reintente antes de cambiar los ajustes.';
}

/// The flat map containing all translations for locale <es>.
/// Only for edge cases! For simple maps, use the map function of this library.
///
/// The Dart AOT compiler has issues with very large switch statements,
/// so the map is split into smaller functions (512 entries each).
extension on TranslationsEs {
	dynamic _flatMapFunction(String path) {
		return switch (path) {
			'appTitle' => 'Intérprete simultáneo',
			'workspaceTitle' => 'Espacio de interpretación',
			'sendEvent' => 'Enviar evento de Flutter',
			'retry' => 'Reintentar',
			'webError' => 'No se pudo cargar la página web',
			'unsupported' => 'Esta versión solo es compatible con Windows',
			'startupError' => 'No se pudo inicializar WebView2. Comprueba que Microsoft Edge WebView2 Runtime esté instalado.',
			'closeConfirmation.title' => '¿Cerrar la ventana de Intérprete simultáneo?',
			'closeConfirmation.description' => 'Al minimizar a la bandeja del sistema, la página de la ventana principal y los servicios locales siguen ejecutándose. Las demás ventanas no se ven afectadas. Al salir de la aplicación se cierran todas las ventanas y se detienen los servicios locales.',
			'closeConfirmation.skipForSession' => 'No volver a preguntar durante esta sesión',
			'closeConfirmation.skipForSessionHint' => 'Minimizar a la bandeja del sistema al cerrar la ventana principal',
			'closeConfirmation.cancel' => 'Cancelar',
			'closeConfirmation.exit' => 'Salir de la aplicación',
			'closeConfirmation.minimizeToTray' => 'Minimizar a la bandeja',
			'common.openLogs' => 'Ver registros',
			'common.languageToggle' => '中文 / English',
			'common.refreshPage' => 'Actualizar',
			'common.goBack' => 'Atrás',
			'developer.title' => 'Intérprete simultáneo · Inicio de desarrollo',
			'developer.heading' => 'Modo de desarrollo',
			'developer.description' => 'Elige un directorio HTML local o introduce una URL web para abrir la aplicación.',
			'developer.directory' => 'Directorio HTML',
			'developer.directoryHint' => 'Déjalo vacío para usar la demo integrada o introduce una ruta absoluta de directorio',
			'developer.starting' => 'Iniciando…',
			'developer.start' => 'Iniciar servicios y abrir la aplicación',
			'developer.url' => 'URL web',
			'developer.urlHint' => 'Por ejemplo, http://localhost:5173 o https://example.com',
			'developer.invalidUrl' => 'Introduce una URL web HTTP/HTTPS válida, por ejemplo http://localhost:5173',
			'developer.loadUrl' => 'Cargar página web',
			'workspace.registerRuntime' => 'Registrar runtimeBridge',
			'workspace.removeRuntime' => 'Eliminar runtimeBridge',
			'workspace.noJsCall' => 'Todavía no se ha llamado a JS',
			'workspace.logsFailed' => ({required Object error}) => 'No se pudieron abrir los registros: ${error}',
			'workspace.sendFailed' => ({required Object error}) => 'No se pudo enviar el mensaje: ${error}',
			'workspace.messageSent' => 'Mensaje enviado a la página web',
			'workspace.sendMessage' => 'Mensaje Flutter → JS',
			'logs.title' => 'Intérprete simultáneo · Registros',
			'logs.readFailed' => ({required Object error}) => 'No se pudieron leer los registros: ${error}',
			'logs.resume' => 'Reanudar',
			'logs.pause' => 'Pausar',
			'logs.clear' => 'Limpiar vista',
			'logs.search' => 'Buscar mensajes, fuentes o ID de ventana',
			'logs.allLevels' => 'Todos los niveles',
			'logs.summary' => ({required Object count}) => '${count} entradas visibles · Hasta 1000 en caché · Las más recientes primero',
			'logs.empty' => 'No hay registros coincidentes',
			'logs.window' => 'Ventana',
			'web.pageTitle' => 'Intérprete simultáneo · Demo del puente',
			'web.heading' => 'Demo del puente Flutter ↔ Web',
			'web.bridgeWaiting' => 'Esperando al puente…',
			'web.microphoneHeading' => 'Comprobación del hardware del micrófono',
			'web.microphoneDescription' => 'Comprueba las pistas del micrófono y el nivel de entrada de forma local. El audio nunca se guarda, se sube ni se reproduce. Habla para ver el nivel; las comprobaciones manuales se detienen automáticamente tras 30 segundos.',
			'web.microphoneStart' => 'Iniciar comprobación',
			'web.microphoneStop' => 'Detener y liberar',
			'web.microphoneVerify' => 'Verificación automática (liberar tras 2 segundos)',
			'web.microphoneIdle' => 'Sin comprobar',
			'web.inputLevel' => 'Nivel de entrada',
			'web.microphonePrompt' => 'Inicia una comprobación para solicitar acceso al micrófono',
			'web.promiseHeading' => 'JS → Flutter: Promise nativa y SDK',
			'web.promiseDescription' => 'Espera primero a interpreter.ready(). La llamada nativa callHandler devuelve {ok, result/error}; call del SDK devuelve result o lanza un Error con un code.',
			'web.rawCall' => 'callHandler nativo: estado de la ventana',
			'web.rawError' => 'Error nativo: INVALID_REQUEST',
			'web.sdkError' => 'Error del SDK: METHOD_NOT_FOUND',
			'web.appInfo' => 'Obtener información de la aplicación',
			'web.ping' => 'Probar Ping',
			'web.complex' => 'Texto chino y objetos anidados',
			'web.array' => 'Array',
			'web.empty' => 'Omitir data ({} por defecto)',
			'web.nullData' => 'null explícito (devuelve null)',
			'web.handlersHeading' => 'Handlers con nombre y registro dinámico',
			'web.handlersDescription' => 'La comprobación de varios handlers llama a windowBridge, logBridge y echoBridge (key: invoke) y verifica que logBridge no pueda llamar a métodos de ventana. Registra el handler dinámico con el botón de extensión de la barra de herramientas de Flutter; elimínalo y vuelve a llamarlo para observar el fallo.',
			'web.multiHandler' => 'Verificar varios handlers',
			'web.runtimeHandler' => 'Llamar a runtimeBridge',
			'web.openLogs' => 'Ver registros',
			'web.writeLog' => 'Enviar registro JS (devuelve null)',
			'web.windowsHeading' => 'Ventanas nativas',
			'web.newWindow' => 'Crear ventana nativa',
			'web.customWindow' => 'Crear ventana con parámetros',
			'web.windowContext' => 'Leer parámetros de creación de la ventana actual',
			'web.pinWindow' => 'Mantener la ventana actual siempre visible',
			'web.unpinWindow' => 'Desactivar siempre visible',
			'web.restoreNormal' => 'Restaurar ventana normal (posición y tamaño en caché)',
			'web.pinDescription' => 'Los botones llaman directamente a interpreterSetPinned con un único booleano: true para mantener siempre visible y false para desactivarlo.',
			'web.width' => 'Ancho',
			'web.height' => 'Alto',
			'web.keep' => 'Mantener',
			'web.automatic' => 'Automático/en caché',
			'web.windowMode' => 'Modo de ventana',
			'web.keepMode' => 'Mantener el modo actual',
			'web.floating' => 'floating (ventana flotante)',
			'web.normal' => 'normal (ventana estándar)',
			'web.resizePolicy' => 'Ajuste de tamaño en modo flotante',
			'web.keepResize' => 'Mantener el ajuste actual (desactivado por defecto al pasar a flotante)',
			'web.allowResize' => 'Permitir cambiar el tamaño',
			'web.disableResize' => 'Impedir cambiar el tamaño',
			'web.resize' => 'Cambiar tamaño de la ventana',
			'web.sizeDescription' => 'Todos los campos de interpreterSetWindowSize son opcionales. El ancho y el alto son píxeles lógicos del área visible web (innerWidth/innerHeight), sin la barra de herramientas de Flutter ni el área de estado. X/Y son las coordenadas físicas de pantalla de la esquina superior izquierda del marco exterior. La primera posición flotante deja un margen de 24 píxeles lógicos en la esquina superior derecha. Al volver a normal se restauran la posición y el tamaño en caché antes de aplicar las posiciones explícitas.',
			'web.modeDescription' => 'Los campos vacíos no se envían. Al cambiar a normal se restauran la posición, el tamaño y los controles antes de aplicar las dimensiones indicadas. Por defecto, floating está siempre visible, se puede arrastrar y no permite cambiar el tamaño. Permitir el ajuste de tamaño habilita el cambio desde los bordes, independientemente de la fijación.',
			'web.normalDescription' => 'normal siempre permite cambiar el tamaño y restaura la barra de título, el menú del sistema y los controles para maximizar, minimizar y cerrar. resizable: false solo se aplica al modo floating.',
			'web.windowState' => 'SDK: estado de la ventana',
			'web.windowTest' => 'Verificar funciones de ventana',
			'web.windowTestDescription' => 'La comprobación alterna y restaura el estado de fijación actual, y crea una ventana secundaria con parámetros chinos. Lee sus parámetros de creación en esa ventana y ciérrala manualmente al terminar.',
			'web.languageHeading' => 'Idioma de la aplicación',
			'web.languageDescription' => 'changeLang usa el primer elemento de un array de idiomas (por ejemplo [\'en\']) para cambiar el idioma de la aplicación. Por defecto sigue el idioma del dispositivo; system restaura ese ajuste. Se admiten chino e inglés, con inglés como idioma de respaldo.',
			'web.chinese' => '中文',
			'web.systemLanguage' => 'Usar el idioma del dispositivo',
			'web.results' => 'Resultados de las llamadas',
			'web.waiting' => 'Esperando una llamada…',
			'web.messagesHeading' => 'Flutter → JS: receiveFlutter',
			'web.messagesDescription' => 'Haz clic en el botón de mensaje o contador de la barra de herramientas de Flutter para ver {key, data}. Procesa native.message / native.counter según la clave. El envío solo confirma la ejecución del script; no espera una respuesta de la lógica web.',
			'web.listen' => 'Iniciar escucha',
			'web.unlisten' => 'Detener escucha',
			'web.counter' => 'Contador nativo:',
			'web.noMessages' => 'Todavía no se han recibido mensajes de Flutter',
			'web.listening' => 'Escuchando receiveFlutter',
			'web.notListening' => 'Escucha detenida; haz clic en Iniciar escucha para reanudar',
			'web.parameterWindow' => 'Intérprete simultáneo · Ventana de parámetros',
			'web.testWindow' => 'Intérprete simultáneo · Comprobación de ventanas',
			'web.runtimeHint' => 'Registra primero runtimeBridge con el botón de extensión de la barra de herramientas de Flutter. Elimínalo y vuelve a llamarlo para observar el fallo.',
			'web.bridgeReady' => 'Puente listo',
			'web.bridgeUnavailable' => 'Puente no disponible. Abre esta página en el espacio de Flutter.',
			'web.userStopped' => 'Detenido por el usuario',
			'web.microphonePassed' => 'Comprobación superada; micrófono liberado',
			'web.microphoneStopped' => 'Comprobación detenida',
			'web.microphoneRequesting' => 'Solicitando acceso al micrófono…',
			'web.insecureContext' => 'Abre la demo local de la aplicación o una página HTTPS válida',
			'web.permissionTimeout' => 'La solicitud de permiso ha caducado. Detén la comprobación e inténtalo de nuevo.',
			'web.deviceDisconnected' => 'Dispositivo desconectado',
			'web.microphoneActive' => 'Micrófono abierto; habla para ver el nivel',
			'web.verificationComplete' => 'Verificación automática terminada',
			'web.checkComplete' => 'Comprobación de 30 segundos terminada',
			'web.levelUnavailable' => 'Pista de audio abierta; este entorno no permite mostrar el nivel',
			'web.permissionDenied' => 'Comprueba el acceso al micrófono y a las aplicaciones de escritorio en Windows, los permisos del sitio y la política de iframe',
			'web.deviceMissing' => 'No se encontró ningún micrófono. Conecta un dispositivo e inténtalo de nuevo.',
			'web.deviceUnreadable' => 'No se puede leer el dispositivo. Comprueba su controlador o si lo está usando otra aplicación.',
			'web.microphoneFailed' => 'Comprobación fallida',
			'web.pageHidden' => 'Página oculta',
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
			'native.showMain' => 'Mostrar ventana principal',
			'native.exit' => 'Salir de la aplicación',
			'native.secondaryTitle' => 'Intérprete simultáneo · Ventana secundaria',
			'microphonePermission.title' => 'Permiso del micrófono',
			'microphonePermission.blockedTitle' => 'Acceso al micrófono bloqueado',
			'microphonePermission.request' => ({required Object origin}) => '${origin}\nSolicita el micrófono para capturar voz.',
			'microphonePermission.blockedDescription' => 'Active el acceso al micrófono y a las aplicaciones de escritorio en la privacidad de Windows y vuelva a intentarlo.',
			'microphonePermission.description' => 'El permiso se conserva al reiniciar. El acceso al micrófono de Windows debe seguir activado.',
			'microphonePermission.unknownStatus' => 'Estado del sistema desconocido. Compruebe la captura.',
			'microphonePermission.deny' => 'Denegar',
			'microphonePermission.close' => 'Cerrar',
			'microphonePermission.openSettings' => 'Ajustes del micrófono',
			'microphonePermission.allow' => 'Permitir',
			'shortcuts.conflict' => 'Esta combinación ya está asignada. Cambie o elimine la asignación existente.',
			'shortcuts.unavailable' => 'El sistema no pudo registrar esta combinación. Elija otra tecla o reintente.',
			'shortcuts.unsupportedKey' => 'Use Control o Alt con F1–F24, excepto F12.',
			'shortcuts.unsupportedScope' => 'No se admite este ámbito de atajo.',
			'shortcuts.revision' => 'Otra ventana cambió los ajustes. Actualice la página.',
			'shortcuts.persistence' => 'No se pudieron guardar los ajustes. Se conservan los anteriores.',
			'shortcuts.forbidden' => 'Esta página no tiene permiso para gestionar estos atajos.',
			'shortcuts.stale' => 'La página cambió. Vuelva a conectarse.',
			'shortcuts.notReady' => 'La página web aún no está lista.',
			'shortcuts.actionMissing' => 'La aplicación no autoriza esta acción.',
			'shortcuts.backend' => 'El servicio de atajos no está disponible.',
			'shortcuts.invalid' => 'Solicitud de atajo no válida.',
			'shortcuts.timeout' => 'Se agotó el tiempo. Compruebe los ajustes guardados antes de reintentar.',
			'shortcuts.closed' => 'La conexión de atajos se cerró.',
			'shortcuts.cleanup' => 'No se pudieron liberar los registros. Reintente antes de cambiar los ajustes.',
			_ => null,
		};
	}
}
