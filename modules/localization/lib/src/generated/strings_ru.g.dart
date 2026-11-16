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
class TranslationsRu extends Translations with BaseTranslations<AppLocale, Translations> {
	/// You can call this constructor and build your own translation instance of this locale.
	/// Constructing via the enum [AppLocale.build] is preferred.
	TranslationsRu({Map<String, Node>? overrides, PluralResolver? cardinalResolver, PluralResolver? ordinalResolver, TranslationMetadata<AppLocale, Translations>? meta})
		: assert(overrides == null, 'Set "translation_overrides: true" in order to enable this feature.'),
		  _meta = meta ?? TranslationMetadata(
		    locale: AppLocale.ru,
		    overrides: overrides ?? {},
		    cardinalResolver: cardinalResolver,
		    ordinalResolver: ordinalResolver,
		  ),
		  super(cardinalResolver: cardinalResolver, ordinalResolver: ordinalResolver) {
		_meta.setFlatMapFunction(_flatMapFunction);
	}

	/// Metadata for the translations of <ru>.
	final TranslationMetadata<AppLocale, Translations> _meta;
	@override TranslationMetadata<AppLocale, Translations> get $meta => _meta;

	/// Access flat map
	@override dynamic operator[](String key) => _meta.getTranslation(key) ?? super[key];

	late final TranslationsRu _root = this; // ignore: unused_field

	@override 
	TranslationsRu $copyWith({TranslationMetadata<AppLocale, Translations>? meta}) => TranslationsRu(meta: meta ?? this.$meta);

	// Translations
	@override String get appTitle => 'Синхронный переводчик';
	@override String get workspaceTitle => 'Рабочая область перевода';
	@override String get sendEvent => 'Отправить событие Flutter';
	@override String get retry => 'Повторить';
	@override String get webError => 'Не удалось загрузить веб-страницу';
	@override String get unsupported => 'Эта версия поддерживает только Windows';
	@override String get startupError => 'Не удалось инициализировать WebView2. Проверьте, установлен ли Microsoft Edge WebView2 Runtime.';
	@override late final _Translations$closeConfirmation$ru closeConfirmation = _Translations$closeConfirmation$ru._(_root);
	@override late final _Translations$common$ru common = _Translations$common$ru._(_root);
	@override late final _Translations$developer$ru developer = _Translations$developer$ru._(_root);
	@override late final _Translations$workspace$ru workspace = _Translations$workspace$ru._(_root);
	@override late final _Translations$logs$ru logs = _Translations$logs$ru._(_root);
	@override late final _Translations$web$ru web = _Translations$web$ru._(_root);
	@override late final _Translations$native$ru native = _Translations$native$ru._(_root);
	@override late final _Translations$microphonePermission$ru microphonePermission = _Translations$microphonePermission$ru._(_root);
	@override late final _Translations$shortcuts$ru shortcuts = _Translations$shortcuts$ru._(_root);
}

// Path: closeConfirmation
class _Translations$closeConfirmation$ru extends Translations$closeConfirmation$en {
	_Translations$closeConfirmation$ru._(TranslationsRu root) : this._root = root, super.internal(root);

	final TranslationsRu _root; // ignore: unused_field

	// Translations
	@override String get title => 'Закрыть окно синхронного переводчика?';
	@override String get description => 'При сворачивании в системный трей страница главного окна и локальные службы продолжают работать. Другие окна не затрагиваются. При выходе из приложения все окна закрываются, а локальные службы останавливаются.';
	@override String get skipForSession => 'Больше не спрашивать в этом сеансе';
	@override String get skipForSessionHint => 'Сворачивать в системный трей при закрытии главного окна';
	@override String get cancel => 'Отмена';
	@override String get exit => 'Выйти из приложения';
	@override String get minimizeToTray => 'Свернуть в трей';
}

// Path: common
class _Translations$common$ru extends Translations$common$en {
	_Translations$common$ru._(TranslationsRu root) : this._root = root, super.internal(root);

	final TranslationsRu _root; // ignore: unused_field

	// Translations
	@override String get openLogs => 'Открыть журнал';
	@override String get languageToggle => '中文 / English';
	@override String get refreshPage => 'Обновить';
	@override String get goBack => 'Назад';
}

// Path: developer
class _Translations$developer$ru extends Translations$developer$en {
	_Translations$developer$ru._(TranslationsRu root) : this._root = root, super.internal(root);

	final TranslationsRu _root; // ignore: unused_field

	// Translations
	@override String get title => 'Синхронный переводчик · Запуск для разработки';
	@override String get heading => 'Режим разработки';
	@override String get description => 'Выберите локальную папку HTML или введите веб-адрес, чтобы открыть приложение.';
	@override String get directory => 'Папка HTML';
	@override String get directoryHint => 'Оставьте пустым для встроенной демонстрации или введите абсолютный путь к папке';
	@override String get starting => 'Запуск…';
	@override String get start => 'Запустить службы и открыть приложение';
	@override String get url => 'Веб-адрес';
	@override String get urlHint => 'Например, http://localhost:5173 или https://example.com';
	@override String get invalidUrl => 'Введите корректный веб-адрес HTTP/HTTPS, например http://localhost:5173';
	@override String get loadUrl => 'Загрузить веб-страницу';
}

// Path: workspace
class _Translations$workspace$ru extends Translations$workspace$en {
	_Translations$workspace$ru._(TranslationsRu root) : this._root = root, super.internal(root);

	final TranslationsRu _root; // ignore: unused_field

	// Translations
	@override String get registerRuntime => 'Зарегистрировать runtimeBridge';
	@override String get removeRuntime => 'Удалить runtimeBridge';
	@override String get noJsCall => 'JS ещё не вызывался';
	@override String logsFailed({required Object error}) => 'Не удалось открыть журнал: ${error}';
	@override String sendFailed({required Object error}) => 'Не удалось отправить сообщение: ${error}';
	@override String get messageSent => 'Сообщение отправлено на веб-страницу';
	@override String get sendMessage => 'Сообщение Flutter → JS';
}

// Path: logs
class _Translations$logs$ru extends Translations$logs$en {
	_Translations$logs$ru._(TranslationsRu root) : this._root = root, super.internal(root);

	final TranslationsRu _root; // ignore: unused_field

	// Translations
	@override String get title => 'Синхронный переводчик · Журнал';
	@override String readFailed({required Object error}) => 'Не удалось прочитать журнал: ${error}';
	@override String get resume => 'Продолжить';
	@override String get pause => 'Приостановить';
	@override String get clear => 'Очистить отображение';
	@override String get search => 'Поиск по сообщениям, источникам или ID окна';
	@override String get allLevels => 'Все уровни';
	@override String summary({required Object count}) => 'Показано записей: ${count} · В кэше до 1000 · Сначала новые';
	@override String get empty => 'Подходящих записей нет';
	@override String get window => 'Окно';
}

// Path: web
class _Translations$web$ru extends Translations$web$en {
	_Translations$web$ru._(TranslationsRu root) : this._root = root, super.internal(root);

	final TranslationsRu _root; // ignore: unused_field

	// Translations
	@override String get pageTitle => 'Синхронный переводчик · Демонстрация моста';
	@override String get heading => 'Демонстрация моста Flutter ↔ Web';
	@override String get bridgeWaiting => 'Ожидание готовности моста…';
	@override String get microphoneHeading => 'Проверка оборудования микрофона';
	@override String get microphoneDescription => 'Локальная проверка звуковых дорожек микрофона и уровня входного сигнала. Звук не сохраняется, не отправляется и не воспроизводится. Говорите, чтобы увидеть уровень сигнала. Ручная проверка автоматически останавливается через 30 секунд.';
	@override String get microphoneStart => 'Начать проверку';
	@override String get microphoneStop => 'Остановить и освободить';
	@override String get microphoneVerify => 'Автопроверка (освобождение через 2 секунды)';
	@override String get microphoneIdle => 'Ещё не проверено';
	@override String get inputLevel => 'Уровень входного сигнала';
	@override String get microphonePrompt => 'Начните проверку, чтобы запросить доступ к микрофону';
	@override String get promiseHeading => 'JS → Flutter: нативный Promise и SDK';
	@override String get promiseDescription => 'Сначала дождитесь interpreter.ready(). Нативный callHandler возвращает {ok, result/error}; call из SDK возвращает result или выбрасывает Error с полем code.';
	@override String get rawCall => 'Нативный callHandler: состояние окна';
	@override String get rawError => 'Нативная ошибка: INVALID_REQUEST';
	@override String get sdkError => 'Ошибка SDK: METHOD_NOT_FOUND';
	@override String get appInfo => 'Получить сведения о приложении';
	@override String get ping => 'Проверить Ping';
	@override String get complex => 'Китайский текст и вложенные объекты';
	@override String get array => 'Массив';
	@override String get empty => 'Не передавать data (по умолчанию {})';
	@override String get nullData => 'Явный null (возвращает null)';
	@override String get handlersHeading => 'Именованные обработчики и динамическая регистрация';
	@override String get handlersDescription => 'Проверка нескольких обработчиков вызывает windowBridge, logBridge и echoBridge (key: invoke) и проверяет, что logBridge не может вызывать методы окна. Зарегистрируйте динамический обработчик кнопкой расширения на панели Flutter. Удалите его и вызовите снова, чтобы увидеть ошибку.';
	@override String get multiHandler => 'Проверить несколько обработчиков';
	@override String get runtimeHandler => 'Вызвать runtimeBridge';
	@override String get openLogs => 'Открыть журнал';
	@override String get writeLog => 'Отправить запись JS (возвращает null)';
	@override String get windowsHeading => 'Нативные окна';
	@override String get newWindow => 'Создать нативное окно';
	@override String get customWindow => 'Создать окно с параметрами';
	@override String get windowContext => 'Прочитать параметры создания текущего окна';
	@override String get pinWindow => 'Показывать текущее окно поверх остальных';
	@override String get unpinWindow => 'Отключить показ поверх остальных';
	@override String get restoreNormal => 'Восстановить обычное окно (позиция и размер из кэша)';
	@override String get pinDescription => 'Кнопки закрепления напрямую вызывают interpreterSetPinned с одним логическим аргументом: true включает закрепление, false отключает.';
	@override String get width => 'Ширина';
	@override String get height => 'Высота';
	@override String get keep => 'Сохранить';
	@override String get automatic => 'Автоматически/из кэша';
	@override String get windowMode => 'Режим окна';
	@override String get keepMode => 'Сохранить текущий режим';
	@override String get floating => 'floating (плавающее окно)';
	@override String get normal => 'normal (обычное окно)';
	@override String get resizePolicy => 'Изменение размера плавающего окна';
	@override String get keepResize => 'Сохранить настройку (при переходе в плавающий режим по умолчанию запрещено)';
	@override String get allowResize => 'Разрешить изменение размера';
	@override String get disableResize => 'Запретить изменение размера';
	@override String get resize => 'Изменить размер окна';
	@override String get sizeDescription => 'Все поля interpreterSetWindowSize необязательны. Ширина и высота задаются в логических пикселях области просмотра веб-страницы (innerWidth/innerHeight), без панели Flutter и области состояния. X/Y — физические экранные координаты левого верхнего угла внешней рамки окна. При первом переходе в плавающий режим отступ сверху и справа составляет 24 логических пикселя. При возврате в обычный режим сначала восстанавливаются позиция и размер из кэша, затем применяются явно заданные координаты.';
	@override String get modeDescription => 'Пустые поля не отправляются. При переходе в normal сначала восстанавливаются позиция, размер и элементы управления, затем применяются заданные размеры. По умолчанию floating закреплено поверх остальных окон, допускает перетаскивание, но не изменение размера. Разрешение изменения размера включает перетаскивание границ независимо от закрепления.';
	@override String get normalDescription => 'normal всегда разрешает изменение размера и восстанавливает заголовок, системное меню и команды разворачивания, сворачивания и закрытия. resizable: false действует только в режиме floating.';
	@override String get windowState => 'SDK: состояние окна';
	@override String get windowTest => 'Проверить функции окна';
	@override String get windowTestDescription => 'Проверка переключает и восстанавливает текущее закрепление, затем создаёт дочернее окно с китайскими параметрами. Прочитайте параметры создания в дочернем окне и закройте его вручную после завершения.';
	@override String get languageHeading => 'Язык приложения';
	@override String get languageDescription => 'changeLang использует первый элемент массива языков (например, [\'en\']) для смены языка приложения. По умолчанию используется язык устройства; system восстанавливает эту настройку. Поддерживаются китайский и английский, резервный язык — английский.';
	@override String get chinese => '中文';
	@override String get systemLanguage => 'Использовать язык устройства';
	@override String get results => 'Результаты вызовов';
	@override String get waiting => 'Ожидание вызова…';
	@override String get messagesHeading => 'Flutter → JS: receiveFlutter';
	@override String get messagesDescription => 'Нажмите кнопку сообщения или счётчика на панели Flutter, чтобы увидеть {key, data}. Обрабатывайте native.message / native.counter по ключу. Отправка подтверждает только выполнение скрипта и не ожидает ответа веб-логики.';
	@override String get listen => 'Начать приём';
	@override String get unlisten => 'Остановить приём';
	@override String get counter => 'Нативный счётчик:';
	@override String get noMessages => 'Сообщения Flutter ещё не получены';
	@override String get listening => 'Приём receiveFlutter';
	@override String get notListening => 'Приём остановлен; нажмите «Начать приём» для продолжения';
	@override String get parameterWindow => 'Синхронный переводчик · Окно параметров';
	@override String get testWindow => 'Синхронный переводчик · Проверка окон';
	@override String get runtimeHint => 'Сначала зарегистрируйте runtimeBridge кнопкой расширения на панели Flutter. Удалите его и вызовите снова, чтобы увидеть ошибку.';
	@override String get bridgeReady => 'Мост готов';
	@override String get bridgeUnavailable => 'Мост недоступен. Откройте эту страницу в рабочей области Flutter.';
	@override String get userStopped => 'Остановлено пользователем';
	@override String get microphonePassed => 'Проверка пройдена; микрофон освобождён';
	@override String get microphoneStopped => 'Проверка остановлена';
	@override String get microphoneRequesting => 'Запрос доступа к микрофону…';
	@override String get insecureContext => 'Откройте локальную демонстрацию приложения или корректную HTTPS-страницу';
	@override String get permissionTimeout => 'Время ожидания разрешения истекло. Остановите проверку и повторите попытку.';
	@override String get deviceDisconnected => 'Устройство отключено';
	@override String get microphoneActive => 'Микрофон открыт; говорите, чтобы увидеть уровень сигнала';
	@override String get verificationComplete => 'Автоматическая проверка завершена';
	@override String get checkComplete => 'Проверка длительностью 30 секунд завершена';
	@override String get levelUnavailable => 'Звуковая дорожка открыта; отображение уровня сигнала недоступно в этой среде';
	@override String get permissionDenied => 'Проверьте доступ к микрофону и настольным приложениям в Windows, разрешения сайта и политику iframe';
	@override String get deviceMissing => 'Микрофон не найден. Подключите устройство и повторите попытку.';
	@override String get deviceUnreadable => 'Не удалось прочитать данные устройства. Проверьте драйвер и не используется ли устройство другим приложением.';
	@override String get microphoneFailed => 'Проверка не пройдена';
	@override String get pageHidden => 'Страница скрыта';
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
class _Translations$native$ru extends Translations$native$en {
	_Translations$native$ru._(TranslationsRu root) : this._root = root, super.internal(root);

	final TranslationsRu _root; // ignore: unused_field

	// Translations
	@override String get showMain => 'Показать главное окно';
	@override String get exit => 'Выйти из приложения';
	@override String get secondaryTitle => 'Синхронный переводчик · Дополнительное окно';
}

// Path: microphonePermission
class _Translations$microphonePermission$ru extends Translations$microphonePermission$en {
	_Translations$microphonePermission$ru._(TranslationsRu root) : this._root = root, super.internal(root);

	final TranslationsRu _root; // ignore: unused_field

	// Translations
	@override String get title => 'Доступ к микрофону';
	@override String get blockedTitle => 'Доступ к микрофону закрыт';
	@override String request({required Object origin}) => '${origin}\nЗапрашивает микрофон для захвата речи.';
	@override String get blockedDescription => 'В параметрах конфиденциальности Windows включите доступ к микрофону и классическим приложениям, затем повторите попытку.';
	@override String get description => 'Разрешение сохраняется после перезапуска. Доступ к микрофону в Windows должен быть включён.';
	@override String get unknownStatus => 'Состояние системы неизвестно. Проверьте результат захвата.';
	@override String get deny => 'Запретить';
	@override String get close => 'Закрыть';
	@override String get openSettings => 'Параметры микрофона';
	@override String get allow => 'Разрешить';
}

// Path: shortcuts
class _Translations$shortcuts$ru extends Translations$shortcuts$en {
	_Translations$shortcuts$ru._(TranslationsRu root) : this._root = root, super.internal(root);

	final TranslationsRu _root; // ignore: unused_field

	// Translations
	@override String get conflict => 'Это сочетание уже назначено. Измените или удалите существующую привязку.';
	@override String get unavailable => 'Не удалось зарегистрировать сочетание в системе. Выберите другое или повторите попытку.';
	@override String get unsupportedKey => 'Используйте Control или Alt с F1–F24, кроме F12.';
	@override String get unsupportedScope => 'Эта область действия не поддерживается.';
	@override String get revision => 'Настройки изменены в другом окне. Обновите страницу.';
	@override String get persistence => 'Не удалось сохранить настройки. Предыдущие настройки сохранены.';
	@override String get forbidden => 'У этой страницы нет прав на управление сочетаниями.';
	@override String get stale => 'Страница изменилась. Подключитесь заново.';
	@override String get notReady => 'Веб-страница ещё не готова.';
	@override String get actionMissing => 'Это действие не разрешено приложением.';
	@override String get backend => 'Служба сочетаний клавиш недоступна.';
	@override String get invalid => 'Недопустимый запрос сочетания клавиш.';
	@override String get timeout => 'Время ожидания истекло. Проверьте сохранённые настройки перед повтором.';
	@override String get closed => 'Соединение закрыто.';
	@override String get cleanup => 'Не удалось освободить регистрации. Повторите попытку перед изменением настроек.';
}

/// The flat map containing all translations for locale <ru>.
/// Only for edge cases! For simple maps, use the map function of this library.
///
/// The Dart AOT compiler has issues with very large switch statements,
/// so the map is split into smaller functions (512 entries each).
extension on TranslationsRu {
	dynamic _flatMapFunction(String path) {
		return switch (path) {
			'appTitle' => 'Синхронный переводчик',
			'workspaceTitle' => 'Рабочая область перевода',
			'sendEvent' => 'Отправить событие Flutter',
			'retry' => 'Повторить',
			'webError' => 'Не удалось загрузить веб-страницу',
			'unsupported' => 'Эта версия поддерживает только Windows',
			'startupError' => 'Не удалось инициализировать WebView2. Проверьте, установлен ли Microsoft Edge WebView2 Runtime.',
			'closeConfirmation.title' => 'Закрыть окно синхронного переводчика?',
			'closeConfirmation.description' => 'При сворачивании в системный трей страница главного окна и локальные службы продолжают работать. Другие окна не затрагиваются. При выходе из приложения все окна закрываются, а локальные службы останавливаются.',
			'closeConfirmation.skipForSession' => 'Больше не спрашивать в этом сеансе',
			'closeConfirmation.skipForSessionHint' => 'Сворачивать в системный трей при закрытии главного окна',
			'closeConfirmation.cancel' => 'Отмена',
			'closeConfirmation.exit' => 'Выйти из приложения',
			'closeConfirmation.minimizeToTray' => 'Свернуть в трей',
			'common.openLogs' => 'Открыть журнал',
			'common.languageToggle' => '中文 / English',
			'common.refreshPage' => 'Обновить',
			'common.goBack' => 'Назад',
			'developer.title' => 'Синхронный переводчик · Запуск для разработки',
			'developer.heading' => 'Режим разработки',
			'developer.description' => 'Выберите локальную папку HTML или введите веб-адрес, чтобы открыть приложение.',
			'developer.directory' => 'Папка HTML',
			'developer.directoryHint' => 'Оставьте пустым для встроенной демонстрации или введите абсолютный путь к папке',
			'developer.starting' => 'Запуск…',
			'developer.start' => 'Запустить службы и открыть приложение',
			'developer.url' => 'Веб-адрес',
			'developer.urlHint' => 'Например, http://localhost:5173 или https://example.com',
			'developer.invalidUrl' => 'Введите корректный веб-адрес HTTP/HTTPS, например http://localhost:5173',
			'developer.loadUrl' => 'Загрузить веб-страницу',
			'workspace.registerRuntime' => 'Зарегистрировать runtimeBridge',
			'workspace.removeRuntime' => 'Удалить runtimeBridge',
			'workspace.noJsCall' => 'JS ещё не вызывался',
			'workspace.logsFailed' => ({required Object error}) => 'Не удалось открыть журнал: ${error}',
			'workspace.sendFailed' => ({required Object error}) => 'Не удалось отправить сообщение: ${error}',
			'workspace.messageSent' => 'Сообщение отправлено на веб-страницу',
			'workspace.sendMessage' => 'Сообщение Flutter → JS',
			'logs.title' => 'Синхронный переводчик · Журнал',
			'logs.readFailed' => ({required Object error}) => 'Не удалось прочитать журнал: ${error}',
			'logs.resume' => 'Продолжить',
			'logs.pause' => 'Приостановить',
			'logs.clear' => 'Очистить отображение',
			'logs.search' => 'Поиск по сообщениям, источникам или ID окна',
			'logs.allLevels' => 'Все уровни',
			'logs.summary' => ({required Object count}) => 'Показано записей: ${count} · В кэше до 1000 · Сначала новые',
			'logs.empty' => 'Подходящих записей нет',
			'logs.window' => 'Окно',
			'web.pageTitle' => 'Синхронный переводчик · Демонстрация моста',
			'web.heading' => 'Демонстрация моста Flutter ↔ Web',
			'web.bridgeWaiting' => 'Ожидание готовности моста…',
			'web.microphoneHeading' => 'Проверка оборудования микрофона',
			'web.microphoneDescription' => 'Локальная проверка звуковых дорожек микрофона и уровня входного сигнала. Звук не сохраняется, не отправляется и не воспроизводится. Говорите, чтобы увидеть уровень сигнала. Ручная проверка автоматически останавливается через 30 секунд.',
			'web.microphoneStart' => 'Начать проверку',
			'web.microphoneStop' => 'Остановить и освободить',
			'web.microphoneVerify' => 'Автопроверка (освобождение через 2 секунды)',
			'web.microphoneIdle' => 'Ещё не проверено',
			'web.inputLevel' => 'Уровень входного сигнала',
			'web.microphonePrompt' => 'Начните проверку, чтобы запросить доступ к микрофону',
			'web.promiseHeading' => 'JS → Flutter: нативный Promise и SDK',
			'web.promiseDescription' => 'Сначала дождитесь interpreter.ready(). Нативный callHandler возвращает {ok, result/error}; call из SDK возвращает result или выбрасывает Error с полем code.',
			'web.rawCall' => 'Нативный callHandler: состояние окна',
			'web.rawError' => 'Нативная ошибка: INVALID_REQUEST',
			'web.sdkError' => 'Ошибка SDK: METHOD_NOT_FOUND',
			'web.appInfo' => 'Получить сведения о приложении',
			'web.ping' => 'Проверить Ping',
			'web.complex' => 'Китайский текст и вложенные объекты',
			'web.array' => 'Массив',
			'web.empty' => 'Не передавать data (по умолчанию {})',
			'web.nullData' => 'Явный null (возвращает null)',
			'web.handlersHeading' => 'Именованные обработчики и динамическая регистрация',
			'web.handlersDescription' => 'Проверка нескольких обработчиков вызывает windowBridge, logBridge и echoBridge (key: invoke) и проверяет, что logBridge не может вызывать методы окна. Зарегистрируйте динамический обработчик кнопкой расширения на панели Flutter. Удалите его и вызовите снова, чтобы увидеть ошибку.',
			'web.multiHandler' => 'Проверить несколько обработчиков',
			'web.runtimeHandler' => 'Вызвать runtimeBridge',
			'web.openLogs' => 'Открыть журнал',
			'web.writeLog' => 'Отправить запись JS (возвращает null)',
			'web.windowsHeading' => 'Нативные окна',
			'web.newWindow' => 'Создать нативное окно',
			'web.customWindow' => 'Создать окно с параметрами',
			'web.windowContext' => 'Прочитать параметры создания текущего окна',
			'web.pinWindow' => 'Показывать текущее окно поверх остальных',
			'web.unpinWindow' => 'Отключить показ поверх остальных',
			'web.restoreNormal' => 'Восстановить обычное окно (позиция и размер из кэша)',
			'web.pinDescription' => 'Кнопки закрепления напрямую вызывают interpreterSetPinned с одним логическим аргументом: true включает закрепление, false отключает.',
			'web.width' => 'Ширина',
			'web.height' => 'Высота',
			'web.keep' => 'Сохранить',
			'web.automatic' => 'Автоматически/из кэша',
			'web.windowMode' => 'Режим окна',
			'web.keepMode' => 'Сохранить текущий режим',
			'web.floating' => 'floating (плавающее окно)',
			'web.normal' => 'normal (обычное окно)',
			'web.resizePolicy' => 'Изменение размера плавающего окна',
			'web.keepResize' => 'Сохранить настройку (при переходе в плавающий режим по умолчанию запрещено)',
			'web.allowResize' => 'Разрешить изменение размера',
			'web.disableResize' => 'Запретить изменение размера',
			'web.resize' => 'Изменить размер окна',
			'web.sizeDescription' => 'Все поля interpreterSetWindowSize необязательны. Ширина и высота задаются в логических пикселях области просмотра веб-страницы (innerWidth/innerHeight), без панели Flutter и области состояния. X/Y — физические экранные координаты левого верхнего угла внешней рамки окна. При первом переходе в плавающий режим отступ сверху и справа составляет 24 логических пикселя. При возврате в обычный режим сначала восстанавливаются позиция и размер из кэша, затем применяются явно заданные координаты.',
			'web.modeDescription' => 'Пустые поля не отправляются. При переходе в normal сначала восстанавливаются позиция, размер и элементы управления, затем применяются заданные размеры. По умолчанию floating закреплено поверх остальных окон, допускает перетаскивание, но не изменение размера. Разрешение изменения размера включает перетаскивание границ независимо от закрепления.',
			'web.normalDescription' => 'normal всегда разрешает изменение размера и восстанавливает заголовок, системное меню и команды разворачивания, сворачивания и закрытия. resizable: false действует только в режиме floating.',
			'web.windowState' => 'SDK: состояние окна',
			'web.windowTest' => 'Проверить функции окна',
			'web.windowTestDescription' => 'Проверка переключает и восстанавливает текущее закрепление, затем создаёт дочернее окно с китайскими параметрами. Прочитайте параметры создания в дочернем окне и закройте его вручную после завершения.',
			'web.languageHeading' => 'Язык приложения',
			'web.languageDescription' => 'changeLang использует первый элемент массива языков (например, [\'en\']) для смены языка приложения. По умолчанию используется язык устройства; system восстанавливает эту настройку. Поддерживаются китайский и английский, резервный язык — английский.',
			'web.chinese' => '中文',
			'web.systemLanguage' => 'Использовать язык устройства',
			'web.results' => 'Результаты вызовов',
			'web.waiting' => 'Ожидание вызова…',
			'web.messagesHeading' => 'Flutter → JS: receiveFlutter',
			'web.messagesDescription' => 'Нажмите кнопку сообщения или счётчика на панели Flutter, чтобы увидеть {key, data}. Обрабатывайте native.message / native.counter по ключу. Отправка подтверждает только выполнение скрипта и не ожидает ответа веб-логики.',
			'web.listen' => 'Начать приём',
			'web.unlisten' => 'Остановить приём',
			'web.counter' => 'Нативный счётчик:',
			'web.noMessages' => 'Сообщения Flutter ещё не получены',
			'web.listening' => 'Приём receiveFlutter',
			'web.notListening' => 'Приём остановлен; нажмите «Начать приём» для продолжения',
			'web.parameterWindow' => 'Синхронный переводчик · Окно параметров',
			'web.testWindow' => 'Синхронный переводчик · Проверка окон',
			'web.runtimeHint' => 'Сначала зарегистрируйте runtimeBridge кнопкой расширения на панели Flutter. Удалите его и вызовите снова, чтобы увидеть ошибку.',
			'web.bridgeReady' => 'Мост готов',
			'web.bridgeUnavailable' => 'Мост недоступен. Откройте эту страницу в рабочей области Flutter.',
			'web.userStopped' => 'Остановлено пользователем',
			'web.microphonePassed' => 'Проверка пройдена; микрофон освобождён',
			'web.microphoneStopped' => 'Проверка остановлена',
			'web.microphoneRequesting' => 'Запрос доступа к микрофону…',
			'web.insecureContext' => 'Откройте локальную демонстрацию приложения или корректную HTTPS-страницу',
			'web.permissionTimeout' => 'Время ожидания разрешения истекло. Остановите проверку и повторите попытку.',
			'web.deviceDisconnected' => 'Устройство отключено',
			'web.microphoneActive' => 'Микрофон открыт; говорите, чтобы увидеть уровень сигнала',
			'web.verificationComplete' => 'Автоматическая проверка завершена',
			'web.checkComplete' => 'Проверка длительностью 30 секунд завершена',
			'web.levelUnavailable' => 'Звуковая дорожка открыта; отображение уровня сигнала недоступно в этой среде',
			'web.permissionDenied' => 'Проверьте доступ к микрофону и настольным приложениям в Windows, разрешения сайта и политику iframe',
			'web.deviceMissing' => 'Микрофон не найден. Подключите устройство и повторите попытку.',
			'web.deviceUnreadable' => 'Не удалось прочитать данные устройства. Проверьте драйвер и не используется ли устройство другим приложением.',
			'web.microphoneFailed' => 'Проверка не пройдена',
			'web.pageHidden' => 'Страница скрыта',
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
			'native.showMain' => 'Показать главное окно',
			'native.exit' => 'Выйти из приложения',
			'native.secondaryTitle' => 'Синхронный переводчик · Дополнительное окно',
			'microphonePermission.title' => 'Доступ к микрофону',
			'microphonePermission.blockedTitle' => 'Доступ к микрофону закрыт',
			'microphonePermission.request' => ({required Object origin}) => '${origin}\nЗапрашивает микрофон для захвата речи.',
			'microphonePermission.blockedDescription' => 'В параметрах конфиденциальности Windows включите доступ к микрофону и классическим приложениям, затем повторите попытку.',
			'microphonePermission.description' => 'Разрешение сохраняется после перезапуска. Доступ к микрофону в Windows должен быть включён.',
			'microphonePermission.unknownStatus' => 'Состояние системы неизвестно. Проверьте результат захвата.',
			'microphonePermission.deny' => 'Запретить',
			'microphonePermission.close' => 'Закрыть',
			'microphonePermission.openSettings' => 'Параметры микрофона',
			'microphonePermission.allow' => 'Разрешить',
			'shortcuts.conflict' => 'Это сочетание уже назначено. Измените или удалите существующую привязку.',
			'shortcuts.unavailable' => 'Не удалось зарегистрировать сочетание в системе. Выберите другое или повторите попытку.',
			'shortcuts.unsupportedKey' => 'Используйте Control или Alt с F1–F24, кроме F12.',
			'shortcuts.unsupportedScope' => 'Эта область действия не поддерживается.',
			'shortcuts.revision' => 'Настройки изменены в другом окне. Обновите страницу.',
			'shortcuts.persistence' => 'Не удалось сохранить настройки. Предыдущие настройки сохранены.',
			'shortcuts.forbidden' => 'У этой страницы нет прав на управление сочетаниями.',
			'shortcuts.stale' => 'Страница изменилась. Подключитесь заново.',
			'shortcuts.notReady' => 'Веб-страница ещё не готова.',
			'shortcuts.actionMissing' => 'Это действие не разрешено приложением.',
			'shortcuts.backend' => 'Служба сочетаний клавиш недоступна.',
			'shortcuts.invalid' => 'Недопустимый запрос сочетания клавиш.',
			'shortcuts.timeout' => 'Время ожидания истекло. Проверьте сохранённые настройки перед повтором.',
			'shortcuts.closed' => 'Соединение закрыто.',
			'shortcuts.cleanup' => 'Не удалось освободить регистрации. Повторите попытку перед изменением настроек.',
			_ => null,
		};
	}
}
