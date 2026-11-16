///
/// Generated file. Do not edit.
///
// coverage:ignore-file
// ignore_for_file: type=lint, unused_import
// dart format off

part of 'strings.g.dart';

// Path: <root>
typedef TranslationsEn = Translations; // ignore: unused_element
class Translations with BaseTranslations<AppLocale, Translations> {
	/// Returns the current translations of the given [context].
	///
	/// Usage:
	/// final t = Translations.of(context);
	static Translations of(BuildContext context) => InheritedLocaleData.of<AppLocale, Translations>(context).translations;

	/// You can call this constructor and build your own translation instance of this locale.
	/// Constructing via the enum [AppLocale.build] is preferred.
	Translations({Map<String, Node>? overrides, PluralResolver? cardinalResolver, PluralResolver? ordinalResolver, TranslationMetadata<AppLocale, Translations>? meta})
		: assert(overrides == null, 'Set "translation_overrides: true" in order to enable this feature.'),
		  _meta = meta ?? TranslationMetadata(
		    locale: AppLocale.en,
		    overrides: overrides ?? {},
		    cardinalResolver: cardinalResolver,
		    ordinalResolver: ordinalResolver,
		  ) {
		_meta.setFlatMapFunction(_flatMapFunction);
	}

	/// Metadata for the translations of <en>.
	final TranslationMetadata<AppLocale, Translations> _meta;
	@override TranslationMetadata<AppLocale, Translations> get $meta => _meta;

	/// Access flat map
	dynamic operator[](String key) => _meta.getTranslation(key);

	late final Translations _root = this; // ignore: unused_field

	Translations $copyWith({TranslationMetadata<AppLocale, Translations>? meta}) => Translations(meta: meta ?? this.$meta);

	// Translations

	/// en: 'Simultaneous Interpreter'
	String get appTitle => 'Simultaneous Interpreter';

	/// en: 'Interpretation workspace'
	String get workspaceTitle => 'Interpretation workspace';

	/// en: 'Send Flutter event'
	String get sendEvent => 'Send Flutter event';

	/// en: 'Retry'
	String get retry => 'Retry';

	/// en: 'Web page failed to load'
	String get webError => 'Web page failed to load';

	/// en: 'This version supports Windows only'
	String get unsupported => 'This version supports Windows only';

	/// en: 'WebView2 initialization failed. Check Microsoft Edge WebView2 Runtime installation.'
	String get startupError => 'WebView2 initialization failed. Check Microsoft Edge WebView2 Runtime installation.';

	late final Translations$closeConfirmation$en closeConfirmation = Translations$closeConfirmation$en.internal(_root);
	late final Translations$common$en common = Translations$common$en.internal(_root);
	late final Translations$developer$en developer = Translations$developer$en.internal(_root);
	late final Translations$workspace$en workspace = Translations$workspace$en.internal(_root);
	late final Translations$logs$en logs = Translations$logs$en.internal(_root);
	late final Translations$web$en web = Translations$web$en.internal(_root);
	late final Translations$native$en native = Translations$native$en.internal(_root);
	late final Translations$microphonePermission$en microphonePermission = Translations$microphonePermission$en.internal(_root);
	late final Translations$shortcuts$en shortcuts = Translations$shortcuts$en.internal(_root);
}

// Path: closeConfirmation
class Translations$closeConfirmation$en {
	Translations$closeConfirmation$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Close Simultaneous Interpreter window?'
	String get title => 'Close Simultaneous Interpreter window?';

	/// en: 'Minimizing to the system tray keeps the main window's page and local services running. Other windows are unaffected. Exiting the app closes all windows and stops local services.'
	String get description => 'Minimizing to the system tray keeps the main window\'s page and local services running. Other windows are unaffected. Exiting the app closes all windows and stops local services.';

	/// en: 'Don't ask again during this session'
	String get skipForSession => 'Don\'t ask again during this session';

	/// en: 'Minimize to the system tray when closing the main window'
	String get skipForSessionHint => 'Minimize to the system tray when closing the main window';

	/// en: 'Cancel'
	String get cancel => 'Cancel';

	/// en: 'Exit app'
	String get exit => 'Exit app';

	/// en: 'Minimize to tray'
	String get minimizeToTray => 'Minimize to tray';
}

// Path: common
class Translations$common$en {
	Translations$common$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'View logs'
	String get openLogs => 'View logs';

	/// en: '中文 / English'
	String get languageToggle => '中文 / English';

	/// en: 'Refresh'
	String get refreshPage => 'Refresh';

	/// en: 'Back'
	String get goBack => 'Back';
}

// Path: developer
class Translations$developer$en {
	Translations$developer$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Simultaneous Interpreter · Developer start'
	String get title => 'Simultaneous Interpreter · Developer start';

	/// en: 'Developer mode'
	String get heading => 'Developer mode';

	/// en: 'Choose a local HTML directory or enter a web URL to open the app.'
	String get description => 'Choose a local HTML directory or enter a web URL to open the app.';

	/// en: 'HTML directory'
	String get directory => 'HTML directory';

	/// en: 'Leave empty for the built-in demo, or enter an absolute directory path'
	String get directoryHint => 'Leave empty for the built-in demo, or enter an absolute directory path';

	/// en: 'Starting…'
	String get starting => 'Starting…';

	/// en: 'Start services and open app'
	String get start => 'Start services and open app';

	/// en: 'Web URL'
	String get url => 'Web URL';

	/// en: 'e.g. http://localhost:5173 or https://example.com'
	String get urlHint => 'e.g. http://localhost:5173 or https://example.com';

	/// en: 'Enter a valid HTTP/HTTPS web URL, e.g. http://localhost:5173'
	String get invalidUrl => 'Enter a valid HTTP/HTTPS web URL, e.g. http://localhost:5173';

	/// en: 'Load web page'
	String get loadUrl => 'Load web page';
}

// Path: workspace
class Translations$workspace$en {
	Translations$workspace$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Register runtimeBridge'
	String get registerRuntime => 'Register runtimeBridge';

	/// en: 'Remove runtimeBridge'
	String get removeRuntime => 'Remove runtimeBridge';

	/// en: 'JS has not been called yet'
	String get noJsCall => 'JS has not been called yet';

	/// en: 'Failed to open logs: $error'
	String logsFailed({required Object error}) => 'Failed to open logs: ${error}';

	/// en: 'Failed to send message: $error'
	String sendFailed({required Object error}) => 'Failed to send message: ${error}';

	/// en: 'Message sent to web page'
	String get messageSent => 'Message sent to web page';

	/// en: 'Flutter → JS message'
	String get sendMessage => 'Flutter → JS message';
}

// Path: logs
class Translations$logs$en {
	Translations$logs$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Simultaneous Interpreter · Logs'
	String get title => 'Simultaneous Interpreter · Logs';

	/// en: 'Failed to read logs: $error'
	String readFailed({required Object error}) => 'Failed to read logs: ${error}';

	/// en: 'Resume'
	String get resume => 'Resume';

	/// en: 'Pause'
	String get pause => 'Pause';

	/// en: 'Clear display'
	String get clear => 'Clear display';

	/// en: 'Search messages, sources or window IDs'
	String get search => 'Search messages, sources or window IDs';

	/// en: 'All levels'
	String get allLevels => 'All levels';

	/// en: 'Showing $count entries · Up to 1000 cached · Newest first'
	String summary({required Object count}) => 'Showing ${count} entries · Up to 1000 cached · Newest first';

	/// en: 'No matching logs'
	String get empty => 'No matching logs';

	/// en: 'Window'
	String get window => 'Window';
}

// Path: web
class Translations$web$en {
	Translations$web$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Simultaneous Interpreter · Bridge demo'
	String get pageTitle => 'Simultaneous Interpreter · Bridge demo';

	/// en: 'Flutter ↔ Web bridge demo'
	String get heading => 'Flutter ↔ Web bridge demo';

	/// en: 'Waiting for the bridge…'
	String get bridgeWaiting => 'Waiting for the bridge…';

	/// en: 'Microphone hardware check'
	String get microphoneHeading => 'Microphone hardware check';

	/// en: 'Checks microphone tracks and input levels locally. Audio is never saved, uploaded or played. Speak to see the level; manual checks stop automatically after 30 seconds.'
	String get microphoneDescription => 'Checks microphone tracks and input levels locally. Audio is never saved, uploaded or played. Speak to see the level; manual checks stop automatically after 30 seconds.';

	/// en: 'Start check'
	String get microphoneStart => 'Start check';

	/// en: 'Stop and release'
	String get microphoneStop => 'Stop and release';

	/// en: 'Auto verify (release after 2 seconds)'
	String get microphoneVerify => 'Auto verify (release after 2 seconds)';

	/// en: 'Not checked yet'
	String get microphoneIdle => 'Not checked yet';

	/// en: 'Input level'
	String get inputLevel => 'Input level';

	/// en: 'Start a check to request microphone access'
	String get microphonePrompt => 'Start a check to request microphone access';

	/// en: 'JS → Flutter: native Promise and SDK'
	String get promiseHeading => 'JS → Flutter: native Promise and SDK';

	/// en: 'Wait for interpreter.ready() first. Native callHandler returns {ok, result/error}; SDK call returns result or throws an Error with a code.'
	String get promiseDescription => 'Wait for interpreter.ready() first. Native callHandler returns {ok, result/error}; SDK call returns result or throws an Error with a code.';

	/// en: 'Native callHandler: window state'
	String get rawCall => 'Native callHandler: window state';

	/// en: 'Native error: INVALID_REQUEST'
	String get rawError => 'Native error: INVALID_REQUEST';

	/// en: 'SDK error: METHOD_NOT_FOUND'
	String get sdkError => 'SDK error: METHOD_NOT_FOUND';

	/// en: 'Get app info'
	String get appInfo => 'Get app info';

	/// en: 'Test Ping'
	String get ping => 'Test Ping';

	/// en: 'Chinese text and nested objects'
	String get complex => 'Chinese text and nested objects';

	/// en: 'Array'
	String get array => 'Array';

	/// en: 'Omit data (defaults to {})'
	String get empty => 'Omit data (defaults to {})';

	/// en: 'Explicit null (returns null)'
	String get nullData => 'Explicit null (returns null)';

	/// en: 'Named handlers and dynamic registration'
	String get handlersHeading => 'Named handlers and dynamic registration';

	/// en: 'The multi-handler check calls windowBridge, logBridge and echoBridge (key: invoke), and verifies that logBridge cannot call window methods. Register the dynamic handler using the Flutter toolbar extension button; remove it and call again to see the failure.'
	String get handlersDescription => 'The multi-handler check calls windowBridge, logBridge and echoBridge (key: invoke), and verifies that logBridge cannot call window methods. Register the dynamic handler using the Flutter toolbar extension button; remove it and call again to see the failure.';

	/// en: 'Verify multiple handlers'
	String get multiHandler => 'Verify multiple handlers';

	/// en: 'Call runtimeBridge'
	String get runtimeHandler => 'Call runtimeBridge';

	/// en: 'View logs'
	String get openLogs => 'View logs';

	/// en: 'Send JS log (returns null)'
	String get writeLog => 'Send JS log (returns null)';

	/// en: 'Native windows'
	String get windowsHeading => 'Native windows';

	/// en: 'Create native window'
	String get newWindow => 'Create native window';

	/// en: 'Create window with parameters'
	String get customWindow => 'Create window with parameters';

	/// en: 'Read current window creation parameters'
	String get windowContext => 'Read current window creation parameters';

	/// en: 'Keep current window on top'
	String get pinWindow => 'Keep current window on top';

	/// en: 'Stop keeping window on top'
	String get unpinWindow => 'Stop keeping window on top';

	/// en: 'Restore normal window (cached bounds)'
	String get restoreNormal => 'Restore normal window (cached bounds)';

	/// en: 'The pin buttons call interpreterSetPinned directly with a single boolean: true to pin, false to unpin.'
	String get pinDescription => 'The pin buttons call interpreterSetPinned directly with a single boolean: true to pin, false to unpin.';

	/// en: 'Width'
	String get width => 'Width';

	/// en: 'Height'
	String get height => 'Height';

	/// en: 'Keep'
	String get keep => 'Keep';

	/// en: 'Automatic/cached'
	String get automatic => 'Automatic/cached';

	/// en: 'Window mode'
	String get windowMode => 'Window mode';

	/// en: 'Keep current mode'
	String get keepMode => 'Keep current mode';

	/// en: 'floating (floating window)'
	String get floating => 'floating (floating window)';

	/// en: 'normal (standard window)'
	String get normal => 'normal (standard window)';

	/// en: 'Floating resize policy'
	String get resizePolicy => 'Floating resize policy';

	/// en: 'Keep current (disabled by default when floating)'
	String get keepResize => 'Keep current (disabled by default when floating)';

	/// en: 'Allow resizing'
	String get allowResize => 'Allow resizing';

	/// en: 'Disable resizing'
	String get disableResize => 'Disable resizing';

	/// en: 'Resize window'
	String get resize => 'Resize window';

	/// en: 'All interpreterSetWindowSize fields are optional. Width and height are web viewport logical pixels (innerWidth/innerHeight), excluding the Flutter toolbar and status area. X/Y are physical screen coordinates of the outer window top-left. The first floating position has a 24 logical pixel top-right margin. Returning to normal restores cached bounds before applying explicit positions.'
	String get sizeDescription => 'All interpreterSetWindowSize fields are optional. Width and height are web viewport logical pixels (innerWidth/innerHeight), excluding the Flutter toolbar and status area. X/Y are physical screen coordinates of the outer window top-left. The first floating position has a 24 logical pixel top-right margin. Returning to normal restores cached bounds before applying explicit positions.';

	/// en: 'Empty fields are omitted. Switching to normal restores its position, size and controls before applying supplied dimensions. Floating defaults to always on top, draggable and not resizable. Allow resizing enables edge resizing independently of pinning.'
	String get modeDescription => 'Empty fields are omitted. Switching to normal restores its position, size and controls before applying supplied dimensions. Floating defaults to always on top, draggable and not resizable. Allow resizing enables edge resizing independently of pinning.';

	/// en: 'Normal mode always allows resizing and restores the title bar, system menu and maximize/minimize/close controls. resizable: false only applies in floating mode.'
	String get normalDescription => 'Normal mode always allows resizing and restores the title bar, system menu and maximize/minimize/close controls. resizable: false only applies in floating mode.';

	/// en: 'SDK: window state'
	String get windowState => 'SDK: window state';

	/// en: 'Verify window features'
	String get windowTest => 'Verify window features';

	/// en: 'The check toggles and restores the current pin state, then creates a child window with Chinese parameters. Read its creation parameters in the child window and close it manually when finished.'
	String get windowTestDescription => 'The check toggles and restores the current pin state, then creates a child window with Chinese parameters. Read its creation parameters in the child window and close it manually when finished.';

	/// en: 'App language'
	String get languageHeading => 'App language';

	/// en: 'changeLang uses the first item of a language array (e.g. ['en']) to switch the app language. The default follows the device; system restores that setting. Chinese and English are supported, with English fallback.'
	String get languageDescription => 'changeLang uses the first item of a language array (e.g. [\'en\']) to switch the app language. The default follows the device; system restores that setting. Chinese and English are supported, with English fallback.';

	/// en: '中文'
	String get chinese => '中文';

	/// en: 'Follow device language'
	String get systemLanguage => 'Follow device language';

	/// en: 'Call results'
	String get results => 'Call results';

	/// en: 'Waiting for a call…'
	String get waiting => 'Waiting for a call…';

	/// en: 'Flutter → JS: receiveFlutter'
	String get messagesHeading => 'Flutter → JS: receiveFlutter';

	/// en: 'Click the Flutter toolbar message or counter button to see {key, data}. Handle native.message / native.counter by key. Sending only confirms script execution; it does not wait for a web business response.'
	String get messagesDescription => 'Click the Flutter toolbar message or counter button to see {key, data}. Handle native.message / native.counter by key. Sending only confirms script execution; it does not wait for a web business response.';

	/// en: 'Start listening'
	String get listen => 'Start listening';

	/// en: 'Stop listening'
	String get unlisten => 'Stop listening';

	/// en: 'Native count:'
	String get counter => 'Native count:';

	/// en: 'No Flutter messages received yet'
	String get noMessages => 'No Flutter messages received yet';

	/// en: 'Listening to receiveFlutter'
	String get listening => 'Listening to receiveFlutter';

	/// en: 'Listening stopped; click Start listening to resume'
	String get notListening => 'Listening stopped; click Start listening to resume';

	/// en: 'Simultaneous Interpreter · Parameter window'
	String get parameterWindow => 'Simultaneous Interpreter · Parameter window';

	/// en: 'Simultaneous Interpreter · Window check'
	String get testWindow => 'Simultaneous Interpreter · Window check';

	/// en: 'Register runtimeBridge with the Flutter toolbar extension button first. Remove it and call again to see the failure.'
	String get runtimeHint => 'Register runtimeBridge with the Flutter toolbar extension button first. Remove it and call again to see the failure.';

	/// en: 'Bridge ready'
	String get bridgeReady => 'Bridge ready';

	/// en: 'Bridge unavailable. Open this page in the Flutter workspace.'
	String get bridgeUnavailable => 'Bridge unavailable. Open this page in the Flutter workspace.';

	/// en: 'Stopped by user'
	String get userStopped => 'Stopped by user';

	/// en: 'Check passed; microphone released'
	String get microphonePassed => 'Check passed; microphone released';

	/// en: 'Check stopped'
	String get microphoneStopped => 'Check stopped';

	/// en: 'Requesting microphone…'
	String get microphoneRequesting => 'Requesting microphone…';

	/// en: 'Open the local app demo or use a valid HTTPS page'
	String get insecureContext => 'Open the local app demo or use a valid HTTPS page';

	/// en: 'Permission request timed out. Stop and try again.'
	String get permissionTimeout => 'Permission request timed out. Stop and try again.';

	/// en: 'Device disconnected'
	String get deviceDisconnected => 'Device disconnected';

	/// en: 'Microphone open; speak to see the level'
	String get microphoneActive => 'Microphone open; speak to see the level';

	/// en: 'Automatic verification complete'
	String get verificationComplete => 'Automatic verification complete';

	/// en: '30-second check complete'
	String get checkComplete => '30-second check complete';

	/// en: 'Audio track open; level display is unavailable in this environment'
	String get levelUnavailable => 'Audio track open; level display is unavailable in this environment';

	/// en: 'Check Windows microphone and desktop app access, site permissions and iframe policy'
	String get permissionDenied => 'Check Windows microphone and desktop app access, site permissions and iframe policy';

	/// en: 'No microphone found. Connect a device and try again.'
	String get deviceMissing => 'No microphone found. Connect a device and try again.';

	/// en: 'Cannot read device. Check its driver or whether another app is using it.'
	String get deviceUnreadable => 'Cannot read device. Check its driver or whether another app is using it.';

	/// en: 'Check failed'
	String get microphoneFailed => 'Check failed';

	/// en: 'Page hidden'
	String get pageHidden => 'Page hidden';

	/// en: 'Shortcut settings · Debug'
	String get shortcutHeading => 'Shortcut settings · Debug';

	/// en: 'Use simulated settings tests or real system hotkeys. Native bindings are saved independently and restored when this Debug demo starts again. Actions toggle demo state only; no translation service is started.'
	String get shortcutDescription => 'Use simulated settings tests or real system hotkeys. Native bindings are saved independently and restored when this Debug demo starts again. Actions toggle demo state only; no translation service is started.';

	/// en: 'Test mode'
	String get shortcutMode => 'Test mode';

	/// en: 'Simulated · no system registration'
	String get shortcutSimulated => 'Simulated · no system registration';

	/// en: 'Native · global hotkeys'
	String get shortcutNative => 'Native · global hotkeys';

	/// en: 'Connect native backend'
	String get shortcutConnect => 'Connect native backend';

	/// en: 'Demo action'
	String get shortcutAction => 'Demo action';

	/// en: 'Toggle demo interpretation'
	String get shortcutInterpretation => 'Toggle demo interpretation';

	/// en: 'Toggle demo subtitles'
	String get shortcutSubtitle => 'Toggle demo subtitles';

	/// en: 'Function key'
	String get shortcutKey => 'Function key';

	/// en: 'Record shortcut'
	String get shortcutRecord => 'Record shortcut';

	/// en: 'Click Record, then press Ctrl/Alt + F-key; Esc cancels'
	String get shortcutRecordHint => 'Click Record, then press Ctrl/Alt + F-key; Esc cancels';

	/// en: 'Check conflicts'
	String get shortcutCheck => 'Check conflicts';

	/// en: 'Save / update selected action'
	String get shortcutSave => 'Save / update selected action';

	/// en: 'Enable / disable selected action'
	String get shortcutEnable => 'Enable / disable selected action';

	/// en: 'Delete selected binding'
	String get shortcutDelete => 'Delete selected binding';

	/// en: 'Retry registration'
	String get shortcutRetry => 'Retry registration';

	/// en: 'Read bindings / results'
	String get shortcutRefresh => 'Read bindings / results';

	/// en: 'Simulated failure and restore tests'
	String get shortcutSimulationTests => 'Simulated failure and restore tests';

	/// en: 'Simulation is isolated from system hotkeys and native settings. Restore recreates a service from an in-memory snapshot; refreshing this page clears simulated settings.'
	String get shortcutSimulationHint => 'Simulation is isolated from system hotkeys and native settings. Restore recreates a service from an in-memory snapshot; refreshing this page clears simulated settings.';

	/// en: 'Next simulated save failure'
	String get shortcutFailure => 'Next simulated save failure';

	/// en: 'System combination unavailable'
	String get shortcutFailureOccupied => 'System combination unavailable';

	/// en: 'Settings write failed'
	String get shortcutFailureStore => 'Settings write failed';

	/// en: 'Inject failure'
	String get shortcutInject => 'Inject failure';

	/// en: 'Simulate service restart'
	String get shortcutRestore => 'Simulate service restart';

	/// en: 'Simulate selected action'
	String get shortcutSimFire => 'Simulate selected action';

	/// en: 'Run isolated simulated suite'
	String get shortcutVerify => 'Run isolated simulated suite';

	/// en: 'Native tests: focus, background and persistence'
	String get shortcutNativeTests => 'Native tests: focus, background and persistence';

	/// en: 'Choose Native mode and save a binding. Assign the same key to the other action to check the conflict message. A disabled binding keeps its key reservation; delete or change it to release that reservation.'
	String get shortcutNativeStep1 => 'Choose Native mode and save a binding. Assign the same key to the other action to check the conflict message. A disabled binding keeps its key reservation; delete or change it to release that reservation.';

	/// en: 'Press the saved key with the WebView focused, then while another app is focused, then minimized or hidden to the tray. Each accepted action must update the native counter without restoring the window.'
	String get shortcutNativeStep2 => 'Press the saved key with the WebView focused, then while another app is focused, then minimized or hidden to the tray. Each accepted action must update the native counter without restoring the window.';

	/// en: 'Refresh this page, then exit and restart the Debug app. Open the built-in demo and press the saved key without saving again.'
	String get shortcutNativeStep3 => 'Refresh this page, then exit and restart the Debug app. Open the built-in demo and press the saved key without saving again.';

	/// en: 'Read results after 1, 5 and 30 minutes in the background. Compare fired/complete records and focus state. Disabled/deleted bindings must stop responding; delete test bindings when finished.'
	String get shortcutNativeStep4 => 'Read results after 1, 5 and 30 minutes in the background. Compare fired/complete records and focus state. Disabled/deleted bindings must stop responding; delete test bindings when finished.';

	/// en: 'Bindings and native execution history'
	String get shortcutBindings => 'Bindings and native execution history';

	/// en: 'Test result'
	String get shortcutResults => 'Test result';

	/// en: 'Web action counters and events'
	String get shortcutEvents => 'Web action counters and events';

	/// en: 'Real system registration in the Debug main window. Saved bindings stay active in simulation mode too; disable or delete them explicitly to release them.'
	String get shortcutNativeHint => 'Real system registration in the Debug main window. Saved bindings stay active in simulation mode too; disable or delete them explicitly to release them.';

	/// en: 'This combination is already configured for another action. View saved bindings and change or delete the existing binding; this change was not saved.'
	String get shortcutConflict => 'This combination is already configured for another action. View saved bindings and change or delete the existing binding; this change was not saved.';

	/// en: 'System registration failed: the combination may be reserved or used by another app. Choose another key or retry after releasing it. Existing settings are retained.'
	String get shortcutOccupied => 'System registration failed: the combination may be reserved or used by another app. Choose another key or retry after releasing it. Existing settings are retained.';

	/// en: 'Settings could not be saved. The previous binding is retained; inspect the results for cleanup errors.'
	String get shortcutSaveFailed => 'Settings could not be saved. The previous binding is retained; inspect the results for cleanup errors.';

	/// en: 'Settings changed. Read the latest bindings and save again.'
	String get shortcutRevision => 'Settings changed. Read the latest bindings and save again.';

	/// en: 'Use Ctrl and/or Alt with F1–F24, excluding F12. Win/Meta and modifier-only bindings are unsupported.'
	String get shortcutInvalidKey => 'Use Ctrl and/or Alt with F1–F24, excluding F12. Win/Meta and modifier-only bindings are unsupported.';

	/// en: 'The web page is not ready. Reconnect after it finishes loading.'
	String get shortcutNotReady => 'The web page is not ready. Reconnect after it finishes loading.';

	/// en: 'No configured conflict found. System availability is checked only when saving.'
	String get shortcutPrecheck => 'No configured conflict found. System availability is checked only when saving.';

	/// en: 'Native binding saved. Check registration and delivery status below.'
	String get shortcutSaved => 'Native binding saved. Check registration and delivery status below.';

	/// en: 'Simulated binding saved; no system registration was made.'
	String get shortcutSimSaved => 'Simulated binding saved; no system registration was made.';

	/// en: 'Save the selected demo action first.'
	String get shortcutSelectSaved => 'Save the selected demo action first.';

	/// en: 'Native tests require the built-in assets demo in the Debug main window. Simulation remains available; read backend results if initialization failed.'
	String get shortcutNativeUnavailable => 'Native tests require the built-in assets demo in the Debug main window. Simulation remains available; read backend results if initialization failed.';

	/// en: 'Web-driven shortcuts · Debug'
	String get webShortcutHeading => 'Web-driven shortcuts · Debug';

	/// en: 'The Web sends the complete configuration on startup and after edits. The app binds keys and returns the matching action. Input focus pauses registration.'
	String get webShortcutDescription => 'The Web sends the complete configuration on startup and after edits. The app binds keys and returns the matching action. Input focus pauses registration.';

	/// en: 'Configuration (enabled, bindings)'
	String get webShortcutConfig => 'Configuration (enabled, bindings)';

	/// en: 'Apply configuration'
	String get webShortcutApply => 'Apply configuration';

	/// en: 'Pause / resume'
	String get webShortcutPause => 'Pause / resume';

	/// en: 'Initially disabled. Set enabled to true and apply to test F20; action names and keys are editable. Changes replace all bindings for this page.'
	String get webShortcutHint => 'Initially disabled. Set enabled to true and apply to test F20; action names and keys are editable. Changes replace all bindings for this page.';

	/// en: 'Actions received from the app'
	String get webShortcutEvents => 'Actions received from the app';

	/// en: 'The section below exercises the separate persistent shortcut API.'
	String get webShortcutLegacy => 'The section below exercises the separate persistent shortcut API.';
}

// Path: native
class Translations$native$en {
	Translations$native$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Show main window'
	String get showMain => 'Show main window';

	/// en: 'Exit app'
	String get exit => 'Exit app';

	/// en: 'Simultaneous Interpreter · Secondary window'
	String get secondaryTitle => 'Simultaneous Interpreter · Secondary window';
}

// Path: microphonePermission
class Translations$microphonePermission$en {
	Translations$microphonePermission$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Microphone permission'
	String get title => 'Microphone permission';

	/// en: 'Microphone access blocked'
	String get blockedTitle => 'Microphone access blocked';

	/// en: '$origin Requests microphone access for speech capture.'
	String request({required Object origin}) => '${origin}\nRequests microphone access for speech capture.';

	/// en: 'Enable microphone access and desktop app access in Windows privacy settings, then retry.'
	String get blockedDescription => 'Enable microphone access and desktop app access in Windows privacy settings, then retry.';

	/// en: 'Permission is saved across app restarts. Windows microphone access must remain enabled.'
	String get description => 'Permission is saved across app restarts. Windows microphone access must remain enabled.';

	/// en: 'System access status is unknown. Check the capture result.'
	String get unknownStatus => 'System access status is unknown. Check the capture result.';

	/// en: 'Deny'
	String get deny => 'Deny';

	/// en: 'Close'
	String get close => 'Close';

	/// en: 'Microphone settings'
	String get openSettings => 'Microphone settings';

	/// en: 'Allow'
	String get allow => 'Allow';
}

// Path: shortcuts
class Translations$shortcuts$en {
	Translations$shortcuts$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'This combination is already assigned. Change or remove the existing binding.'
	String get conflict => 'This combination is already assigned. Change or remove the existing binding.';

	/// en: 'The system could not register this combination. Choose another key or retry.'
	String get unavailable => 'The system could not register this combination. Choose another key or retry.';

	/// en: 'Use Control or Alt with F1–F24, excluding F12.'
	String get unsupportedKey => 'Use Control or Alt with F1–F24, excluding F12.';

	/// en: 'This shortcut scope is not supported.'
	String get unsupportedScope => 'This shortcut scope is not supported.';

	/// en: 'Settings changed in another window. Refresh and save again.'
	String get revision => 'Settings changed in another window. Refresh and save again.';

	/// en: 'Settings could not be saved. Previous settings are retained.'
	String get persistence => 'Settings could not be saved. Previous settings are retained.';

	/// en: 'This page is not authorized to manage these shortcuts.'
	String get forbidden => 'This page is not authorized to manage these shortcuts.';

	/// en: 'The page changed. Connect again.'
	String get stale => 'The page changed. Connect again.';

	/// en: 'The web page is not ready.'
	String get notReady => 'The web page is not ready.';

	/// en: 'The action is not approved by the application.'
	String get actionMissing => 'The action is not approved by the application.';

	/// en: 'The shortcut service is unavailable.'
	String get backend => 'The shortcut service is unavailable.';

	/// en: 'Invalid shortcut request.'
	String get invalid => 'Invalid shortcut request.';

	/// en: 'Shortcut operation timed out. Check the saved settings before retrying.'
	String get timeout => 'Shortcut operation timed out. Check the saved settings before retrying.';

	/// en: 'The shortcut connection closed.'
	String get closed => 'The shortcut connection closed.';

	/// en: 'Registration cleanup failed. Retry before changing settings.'
	String get cleanup => 'Registration cleanup failed. Retry before changing settings.';
}

/// The flat map containing all translations for locale <en>.
/// Only for edge cases! For simple maps, use the map function of this library.
///
/// The Dart AOT compiler has issues with very large switch statements,
/// so the map is split into smaller functions (512 entries each).
extension on Translations {
	dynamic _flatMapFunction(String path) {
		return switch (path) {
			'appTitle' => 'Simultaneous Interpreter',
			'workspaceTitle' => 'Interpretation workspace',
			'sendEvent' => 'Send Flutter event',
			'retry' => 'Retry',
			'webError' => 'Web page failed to load',
			'unsupported' => 'This version supports Windows only',
			'startupError' => 'WebView2 initialization failed. Check Microsoft Edge WebView2 Runtime installation.',
			'closeConfirmation.title' => 'Close Simultaneous Interpreter window?',
			'closeConfirmation.description' => 'Minimizing to the system tray keeps the main window\'s page and local services running. Other windows are unaffected. Exiting the app closes all windows and stops local services.',
			'closeConfirmation.skipForSession' => 'Don\'t ask again during this session',
			'closeConfirmation.skipForSessionHint' => 'Minimize to the system tray when closing the main window',
			'closeConfirmation.cancel' => 'Cancel',
			'closeConfirmation.exit' => 'Exit app',
			'closeConfirmation.minimizeToTray' => 'Minimize to tray',
			'common.openLogs' => 'View logs',
			'common.languageToggle' => '中文 / English',
			'common.refreshPage' => 'Refresh',
			'common.goBack' => 'Back',
			'developer.title' => 'Simultaneous Interpreter · Developer start',
			'developer.heading' => 'Developer mode',
			'developer.description' => 'Choose a local HTML directory or enter a web URL to open the app.',
			'developer.directory' => 'HTML directory',
			'developer.directoryHint' => 'Leave empty for the built-in demo, or enter an absolute directory path',
			'developer.starting' => 'Starting…',
			'developer.start' => 'Start services and open app',
			'developer.url' => 'Web URL',
			'developer.urlHint' => 'e.g. http://localhost:5173 or https://example.com',
			'developer.invalidUrl' => 'Enter a valid HTTP/HTTPS web URL, e.g. http://localhost:5173',
			'developer.loadUrl' => 'Load web page',
			'workspace.registerRuntime' => 'Register runtimeBridge',
			'workspace.removeRuntime' => 'Remove runtimeBridge',
			'workspace.noJsCall' => 'JS has not been called yet',
			'workspace.logsFailed' => ({required Object error}) => 'Failed to open logs: ${error}',
			'workspace.sendFailed' => ({required Object error}) => 'Failed to send message: ${error}',
			'workspace.messageSent' => 'Message sent to web page',
			'workspace.sendMessage' => 'Flutter → JS message',
			'logs.title' => 'Simultaneous Interpreter · Logs',
			'logs.readFailed' => ({required Object error}) => 'Failed to read logs: ${error}',
			'logs.resume' => 'Resume',
			'logs.pause' => 'Pause',
			'logs.clear' => 'Clear display',
			'logs.search' => 'Search messages, sources or window IDs',
			'logs.allLevels' => 'All levels',
			'logs.summary' => ({required Object count}) => 'Showing ${count} entries · Up to 1000 cached · Newest first',
			'logs.empty' => 'No matching logs',
			'logs.window' => 'Window',
			'web.pageTitle' => 'Simultaneous Interpreter · Bridge demo',
			'web.heading' => 'Flutter ↔ Web bridge demo',
			'web.bridgeWaiting' => 'Waiting for the bridge…',
			'web.microphoneHeading' => 'Microphone hardware check',
			'web.microphoneDescription' => 'Checks microphone tracks and input levels locally. Audio is never saved, uploaded or played. Speak to see the level; manual checks stop automatically after 30 seconds.',
			'web.microphoneStart' => 'Start check',
			'web.microphoneStop' => 'Stop and release',
			'web.microphoneVerify' => 'Auto verify (release after 2 seconds)',
			'web.microphoneIdle' => 'Not checked yet',
			'web.inputLevel' => 'Input level',
			'web.microphonePrompt' => 'Start a check to request microphone access',
			'web.promiseHeading' => 'JS → Flutter: native Promise and SDK',
			'web.promiseDescription' => 'Wait for interpreter.ready() first. Native callHandler returns {ok, result/error}; SDK call returns result or throws an Error with a code.',
			'web.rawCall' => 'Native callHandler: window state',
			'web.rawError' => 'Native error: INVALID_REQUEST',
			'web.sdkError' => 'SDK error: METHOD_NOT_FOUND',
			'web.appInfo' => 'Get app info',
			'web.ping' => 'Test Ping',
			'web.complex' => 'Chinese text and nested objects',
			'web.array' => 'Array',
			'web.empty' => 'Omit data (defaults to {})',
			'web.nullData' => 'Explicit null (returns null)',
			'web.handlersHeading' => 'Named handlers and dynamic registration',
			'web.handlersDescription' => 'The multi-handler check calls windowBridge, logBridge and echoBridge (key: invoke), and verifies that logBridge cannot call window methods. Register the dynamic handler using the Flutter toolbar extension button; remove it and call again to see the failure.',
			'web.multiHandler' => 'Verify multiple handlers',
			'web.runtimeHandler' => 'Call runtimeBridge',
			'web.openLogs' => 'View logs',
			'web.writeLog' => 'Send JS log (returns null)',
			'web.windowsHeading' => 'Native windows',
			'web.newWindow' => 'Create native window',
			'web.customWindow' => 'Create window with parameters',
			'web.windowContext' => 'Read current window creation parameters',
			'web.pinWindow' => 'Keep current window on top',
			'web.unpinWindow' => 'Stop keeping window on top',
			'web.restoreNormal' => 'Restore normal window (cached bounds)',
			'web.pinDescription' => 'The pin buttons call interpreterSetPinned directly with a single boolean: true to pin, false to unpin.',
			'web.width' => 'Width',
			'web.height' => 'Height',
			'web.keep' => 'Keep',
			'web.automatic' => 'Automatic/cached',
			'web.windowMode' => 'Window mode',
			'web.keepMode' => 'Keep current mode',
			'web.floating' => 'floating (floating window)',
			'web.normal' => 'normal (standard window)',
			'web.resizePolicy' => 'Floating resize policy',
			'web.keepResize' => 'Keep current (disabled by default when floating)',
			'web.allowResize' => 'Allow resizing',
			'web.disableResize' => 'Disable resizing',
			'web.resize' => 'Resize window',
			'web.sizeDescription' => 'All interpreterSetWindowSize fields are optional. Width and height are web viewport logical pixels (innerWidth/innerHeight), excluding the Flutter toolbar and status area. X/Y are physical screen coordinates of the outer window top-left. The first floating position has a 24 logical pixel top-right margin. Returning to normal restores cached bounds before applying explicit positions.',
			'web.modeDescription' => 'Empty fields are omitted. Switching to normal restores its position, size and controls before applying supplied dimensions. Floating defaults to always on top, draggable and not resizable. Allow resizing enables edge resizing independently of pinning.',
			'web.normalDescription' => 'Normal mode always allows resizing and restores the title bar, system menu and maximize/minimize/close controls. resizable: false only applies in floating mode.',
			'web.windowState' => 'SDK: window state',
			'web.windowTest' => 'Verify window features',
			'web.windowTestDescription' => 'The check toggles and restores the current pin state, then creates a child window with Chinese parameters. Read its creation parameters in the child window and close it manually when finished.',
			'web.languageHeading' => 'App language',
			'web.languageDescription' => 'changeLang uses the first item of a language array (e.g. [\'en\']) to switch the app language. The default follows the device; system restores that setting. Chinese and English are supported, with English fallback.',
			'web.chinese' => '中文',
			'web.systemLanguage' => 'Follow device language',
			'web.results' => 'Call results',
			'web.waiting' => 'Waiting for a call…',
			'web.messagesHeading' => 'Flutter → JS: receiveFlutter',
			'web.messagesDescription' => 'Click the Flutter toolbar message or counter button to see {key, data}. Handle native.message / native.counter by key. Sending only confirms script execution; it does not wait for a web business response.',
			'web.listen' => 'Start listening',
			'web.unlisten' => 'Stop listening',
			'web.counter' => 'Native count:',
			'web.noMessages' => 'No Flutter messages received yet',
			'web.listening' => 'Listening to receiveFlutter',
			'web.notListening' => 'Listening stopped; click Start listening to resume',
			'web.parameterWindow' => 'Simultaneous Interpreter · Parameter window',
			'web.testWindow' => 'Simultaneous Interpreter · Window check',
			'web.runtimeHint' => 'Register runtimeBridge with the Flutter toolbar extension button first. Remove it and call again to see the failure.',
			'web.bridgeReady' => 'Bridge ready',
			'web.bridgeUnavailable' => 'Bridge unavailable. Open this page in the Flutter workspace.',
			'web.userStopped' => 'Stopped by user',
			'web.microphonePassed' => 'Check passed; microphone released',
			'web.microphoneStopped' => 'Check stopped',
			'web.microphoneRequesting' => 'Requesting microphone…',
			'web.insecureContext' => 'Open the local app demo or use a valid HTTPS page',
			'web.permissionTimeout' => 'Permission request timed out. Stop and try again.',
			'web.deviceDisconnected' => 'Device disconnected',
			'web.microphoneActive' => 'Microphone open; speak to see the level',
			'web.verificationComplete' => 'Automatic verification complete',
			'web.checkComplete' => '30-second check complete',
			'web.levelUnavailable' => 'Audio track open; level display is unavailable in this environment',
			'web.permissionDenied' => 'Check Windows microphone and desktop app access, site permissions and iframe policy',
			'web.deviceMissing' => 'No microphone found. Connect a device and try again.',
			'web.deviceUnreadable' => 'Cannot read device. Check its driver or whether another app is using it.',
			'web.microphoneFailed' => 'Check failed',
			'web.pageHidden' => 'Page hidden',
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
			'native.showMain' => 'Show main window',
			'native.exit' => 'Exit app',
			'native.secondaryTitle' => 'Simultaneous Interpreter · Secondary window',
			'microphonePermission.title' => 'Microphone permission',
			'microphonePermission.blockedTitle' => 'Microphone access blocked',
			'microphonePermission.request' => ({required Object origin}) => '${origin}\nRequests microphone access for speech capture.',
			'microphonePermission.blockedDescription' => 'Enable microphone access and desktop app access in Windows privacy settings, then retry.',
			'microphonePermission.description' => 'Permission is saved across app restarts. Windows microphone access must remain enabled.',
			'microphonePermission.unknownStatus' => 'System access status is unknown. Check the capture result.',
			'microphonePermission.deny' => 'Deny',
			'microphonePermission.close' => 'Close',
			'microphonePermission.openSettings' => 'Microphone settings',
			'microphonePermission.allow' => 'Allow',
			'shortcuts.conflict' => 'This combination is already assigned. Change or remove the existing binding.',
			'shortcuts.unavailable' => 'The system could not register this combination. Choose another key or retry.',
			'shortcuts.unsupportedKey' => 'Use Control or Alt with F1–F24, excluding F12.',
			'shortcuts.unsupportedScope' => 'This shortcut scope is not supported.',
			'shortcuts.revision' => 'Settings changed in another window. Refresh and save again.',
			'shortcuts.persistence' => 'Settings could not be saved. Previous settings are retained.',
			'shortcuts.forbidden' => 'This page is not authorized to manage these shortcuts.',
			'shortcuts.stale' => 'The page changed. Connect again.',
			'shortcuts.notReady' => 'The web page is not ready.',
			'shortcuts.actionMissing' => 'The action is not approved by the application.',
			'shortcuts.backend' => 'The shortcut service is unavailable.',
			'shortcuts.invalid' => 'Invalid shortcut request.',
			'shortcuts.timeout' => 'Shortcut operation timed out. Check the saved settings before retrying.',
			'shortcuts.closed' => 'The shortcut connection closed.',
			'shortcuts.cleanup' => 'Registration cleanup failed. Retry before changing settings.',
			_ => null,
		};
	}
}
