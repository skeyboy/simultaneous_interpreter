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
class TranslationsKo extends Translations with BaseTranslations<AppLocale, Translations> {
	/// You can call this constructor and build your own translation instance of this locale.
	/// Constructing via the enum [AppLocale.build] is preferred.
	TranslationsKo({Map<String, Node>? overrides, PluralResolver? cardinalResolver, PluralResolver? ordinalResolver, TranslationMetadata<AppLocale, Translations>? meta})
		: assert(overrides == null, 'Set "translation_overrides: true" in order to enable this feature.'),
		  _meta = meta ?? TranslationMetadata(
		    locale: AppLocale.ko,
		    overrides: overrides ?? {},
		    cardinalResolver: cardinalResolver,
		    ordinalResolver: ordinalResolver,
		  ),
		  super(cardinalResolver: cardinalResolver, ordinalResolver: ordinalResolver) {
		_meta.setFlatMapFunction(_flatMapFunction);
	}

	/// Metadata for the translations of <ko>.
	final TranslationMetadata<AppLocale, Translations> _meta;
	@override TranslationMetadata<AppLocale, Translations> get $meta => _meta;

	/// Access flat map
	@override dynamic operator[](String key) => _meta.getTranslation(key) ?? super[key];

	late final TranslationsKo _root = this; // ignore: unused_field

	@override 
	TranslationsKo $copyWith({TranslationMetadata<AppLocale, Translations>? meta}) => TranslationsKo(meta: meta ?? this.$meta);

	// Translations
	@override String get appTitle => '동시통역';
	@override String get workspaceTitle => '통역 작업 공간';
	@override String get sendEvent => 'Flutter 이벤트 보내기';
	@override String get retry => '다시 시도';
	@override String get webError => '웹 페이지를 불러오지 못했습니다';
	@override String get unsupported => '이 버전은 Windows만 지원합니다';
	@override String get startupError => 'WebView2 초기화에 실패했습니다. Microsoft Edge WebView2 Runtime이 설치되어 있는지 확인하세요.';
	@override late final _Translations$closeConfirmation$ko closeConfirmation = _Translations$closeConfirmation$ko._(_root);
	@override late final _Translations$common$ko common = _Translations$common$ko._(_root);
	@override late final _Translations$developer$ko developer = _Translations$developer$ko._(_root);
	@override late final _Translations$workspace$ko workspace = _Translations$workspace$ko._(_root);
	@override late final _Translations$logs$ko logs = _Translations$logs$ko._(_root);
	@override late final _Translations$web$ko web = _Translations$web$ko._(_root);
	@override late final _Translations$native$ko native = _Translations$native$ko._(_root);
	@override late final _Translations$microphonePermission$ko microphonePermission = _Translations$microphonePermission$ko._(_root);
	@override late final _Translations$shortcuts$ko shortcuts = _Translations$shortcuts$ko._(_root);
}

// Path: closeConfirmation
class _Translations$closeConfirmation$ko extends Translations$closeConfirmation$en {
	_Translations$closeConfirmation$ko._(TranslationsKo root) : this._root = root, super.internal(root);

	final TranslationsKo _root; // ignore: unused_field

	// Translations
	@override String get title => '동시통역 창을 닫으시겠습니까?';
	@override String get description => '시스템 트레이로 최소화하면 기본 창의 페이지와 로컬 서비스가 계속 실행됩니다. 다른 창에는 영향을 주지 않습니다. 앱을 종료하면 모든 창이 닫히고 로컬 서비스가 중지됩니다.';
	@override String get skipForSession => '이번 실행 중에는 다시 묻지 않기';
	@override String get skipForSessionHint => '기본 창을 닫을 때 시스템 트레이로 최소화';
	@override String get cancel => '취소';
	@override String get exit => '앱 종료';
	@override String get minimizeToTray => '트레이로 최소화';
}

// Path: common
class _Translations$common$ko extends Translations$common$en {
	_Translations$common$ko._(TranslationsKo root) : this._root = root, super.internal(root);

	final TranslationsKo _root; // ignore: unused_field

	// Translations
	@override String get openLogs => '로그 보기';
	@override String get languageToggle => '中文 / English';
	@override String get refreshPage => '새로고침';
	@override String get goBack => '뒤로';
}

// Path: developer
class _Translations$developer$ko extends Translations$developer$en {
	_Translations$developer$ko._(TranslationsKo root) : this._root = root, super.internal(root);

	final TranslationsKo _root; // ignore: unused_field

	// Translations
	@override String get title => '동시통역 · 개발 시작 페이지';
	@override String get heading => '개발 모드';
	@override String get description => '로컬 HTML 디렉터리를 선택하거나 웹 URL을 입력하여 앱을 여세요.';
	@override String get directory => 'HTML 디렉터리';
	@override String get directoryHint => '비워 두면 내장 데모를 사용합니다. 디렉터리의 절대 경로를 입력할 수도 있습니다';
	@override String get starting => '시작 중…';
	@override String get start => '서비스를 시작하고 앱 열기';
	@override String get url => '웹 URL';
	@override String get urlHint => '예: http://localhost:5173 또는 https://example.com';
	@override String get invalidUrl => '유효한 HTTP/HTTPS 웹 URL을 입력하세요. 예: http://localhost:5173';
	@override String get loadUrl => '웹 페이지 불러오기';
}

// Path: workspace
class _Translations$workspace$ko extends Translations$workspace$en {
	_Translations$workspace$ko._(TranslationsKo root) : this._root = root, super.internal(root);

	final TranslationsKo _root; // ignore: unused_field

	// Translations
	@override String get registerRuntime => 'runtimeBridge 등록';
	@override String get removeRuntime => 'runtimeBridge 제거';
	@override String get noJsCall => '아직 JS를 호출하지 않았습니다';
	@override String logsFailed({required Object error}) => '로그를 열지 못했습니다: ${error}';
	@override String sendFailed({required Object error}) => '메시지를 보내지 못했습니다: ${error}';
	@override String get messageSent => '웹 페이지로 메시지를 보냈습니다';
	@override String get sendMessage => 'Flutter → JS 메시지';
}

// Path: logs
class _Translations$logs$ko extends Translations$logs$en {
	_Translations$logs$ko._(TranslationsKo root) : this._root = root, super.internal(root);

	final TranslationsKo _root; // ignore: unused_field

	// Translations
	@override String get title => '동시통역 · 로그';
	@override String readFailed({required Object error}) => '로그를 읽지 못했습니다: ${error}';
	@override String get resume => '계속';
	@override String get pause => '일시 중지';
	@override String get clear => '표시 내용 지우기';
	@override String get search => '메시지, 출처 또는 창 ID 검색';
	@override String get allLevels => '모든 수준';
	@override String summary({required Object count}) => '${count}개 표시 · 최대 1000개 캐시 · 최신순';
	@override String get empty => '일치하는 로그가 없습니다';
	@override String get window => '창';
}

// Path: web
class _Translations$web$ko extends Translations$web$en {
	_Translations$web$ko._(TranslationsKo root) : this._root = root, super.internal(root);

	final TranslationsKo _root; // ignore: unused_field

	// Translations
	@override String get pageTitle => '동시통역 · 브리지 데모';
	@override String get heading => 'Flutter ↔ Web 브리지 데모';
	@override String get bridgeWaiting => '브리지가 준비되기를 기다리는 중…';
	@override String get microphoneHeading => '마이크 하드웨어 확인';
	@override String get microphoneDescription => '로컬에서 마이크 오디오 트랙과 입력 레벨을 확인합니다. 오디오를 저장하거나 업로드하거나 재생하지 않습니다. 말하면서 레벨을 확인하세요. 수동 확인은 30초 후 자동으로 중지됩니다.';
	@override String get microphoneStart => '확인 시작';
	@override String get microphoneStop => '중지 및 해제';
	@override String get microphoneVerify => '자동 검증(2초 후 해제)';
	@override String get microphoneIdle => '아직 확인하지 않음';
	@override String get inputLevel => '입력 레벨';
	@override String get microphonePrompt => '확인을 시작하여 마이크 접근 권한을 요청하세요';
	@override String get promiseHeading => 'JS → Flutter: 네이티브 Promise와 SDK';
	@override String get promiseDescription => '먼저 interpreter.ready()를 기다리세요. 네이티브 callHandler는 {ok, result/error}를 반환합니다. SDK call은 result를 반환하고, 실패하면 code가 있는 Error를 던집니다.';
	@override String get rawCall => '네이티브 callHandler: 창 상태';
	@override String get rawError => '네이티브 오류: INVALID_REQUEST';
	@override String get sdkError => 'SDK 오류: METHOD_NOT_FOUND';
	@override String get appInfo => '앱 정보 가져오기';
	@override String get ping => 'Ping 테스트';
	@override String get complex => '중국어 텍스트와 중첩 객체';
	@override String get array => '배열';
	@override String get empty => 'data 생략(기본값 {})';
	@override String get nullData => '명시적 null(null 반환)';
	@override String get handlersHeading => '이름이 있는 handler와 동적 등록';
	@override String get handlersDescription => '다중 handler 검증은 windowBridge, logBridge, echoBridge(key: invoke)를 호출하고 logBridge에서 창 메서드를 호출할 수 없는지 확인합니다. Flutter 도구 모음의 확장 버튼으로 동적 handler를 먼저 등록하세요. 제거한 후 다시 호출하면 실패를 확인할 수 있습니다.';
	@override String get multiHandler => '여러 handler 검증';
	@override String get runtimeHandler => 'runtimeBridge 호출';
	@override String get openLogs => '로그 보기';
	@override String get writeLog => 'JS 로그 보내기(null 반환)';
	@override String get windowsHeading => '네이티브 창';
	@override String get newWindow => '네이티브 창 만들기';
	@override String get customWindow => '매개변수가 있는 창 만들기';
	@override String get windowContext => '현재 창의 생성 매개변수 읽기';
	@override String get pinWindow => '현재 창을 항상 위에 표시';
	@override String get unpinWindow => '항상 위에 표시 해제';
	@override String get restoreNormal => '일반 창 복원(캐시된 위치 및 크기 사용)';
	@override String get pinDescription => '고정 버튼은 interpreterSetPinned를 직접 호출합니다. 유일한 인수는 불리언으로, true는 고정하고 false는 해제합니다.';
	@override String get width => '너비';
	@override String get height => '높이';
	@override String get keep => '유지';
	@override String get automatic => '자동/캐시';
	@override String get windowMode => '창 모드';
	@override String get keepMode => '현재 모드 유지';
	@override String get floating => 'floating(플로팅 창)';
	@override String get normal => 'normal(일반 창)';
	@override String get resizePolicy => '플로팅 창 크기 조정 설정';
	@override String get keepResize => '현재 설정 유지(플로팅 진입 시 기본적으로 비활성화)';
	@override String get allowResize => '크기 조정 허용';
	@override String get disableResize => '크기 조정 금지';
	@override String get resize => '창 크기 조정';
	@override String get sizeDescription => 'interpreterSetWindowSize의 모든 필드는 선택 사항입니다. 너비와 높이는 웹 뷰포트의 논리 픽셀(innerWidth/innerHeight)이며 Flutter 도구 모음과 상태 영역은 제외됩니다. X/Y는 창 바깥 테두리 왼쪽 위의 물리적 화면 좌표입니다. 처음 플로팅 모드로 전환하면 오른쪽 위에서 논리 픽셀 24만큼 여백을 둡니다. 일반 모드로 돌아갈 때는 캐시된 위치와 크기를 복원한 후 지정한 위치를 적용합니다.';
	@override String get modeDescription => '빈 필드는 보내지 않습니다. normal로 전환하면 위치, 크기 및 조작 기능을 복원한 후 입력한 너비와 높이를 적용합니다. floating은 기본적으로 항상 위에 표시되고 드래그할 수 있으며 크기 조정은 불가능합니다. 크기 조정 허용은 고정 상태와 별개로 가장자리 크기 조정을 활성화합니다.';
	@override String get normalDescription => 'normal은 항상 크기 조정을 허용하고 제목 표시줄, 시스템 메뉴, 최대화/최소화/닫기 기능을 복원합니다. resizable: false는 floating 모드에만 적용됩니다.';
	@override String get windowState => 'SDK: 창 상태';
	@override String get windowTest => '창 기능 검증';
	@override String get windowTestDescription => '검증은 현재 고정 상태를 전환한 뒤 복원하고, 중국어 매개변수가 있는 자식 창을 만듭니다. 자식 창에서 생성 매개변수를 읽고 완료 후 수동으로 닫으세요.';
	@override String get languageHeading => '앱 언어';
	@override String get languageDescription => 'changeLang은 언어 배열의 첫 항목(예: [\'en\'])으로 앱 언어를 전환합니다. 기본적으로 기기 언어를 따르며 system으로 이 설정을 복원합니다. 중국어와 영어를 지원하고, 대체 언어는 영어입니다.';
	@override String get chinese => '中文';
	@override String get systemLanguage => '기기 언어 따르기';
	@override String get results => '호출 결과';
	@override String get waiting => '호출 대기 중…';
	@override String get messagesHeading => 'Flutter → JS: receiveFlutter';
	@override String get messagesDescription => 'Flutter 도구 모음의 메시지 또는 카운터 버튼을 클릭하면 {key, data}를 볼 수 있습니다. key에 따라 native.message / native.counter를 처리하세요. 전송은 스크립트 실행만 확인하며 웹 측 비즈니스 응답을 기다리지 않습니다.';
	@override String get listen => '수신 시작';
	@override String get unlisten => '수신 중지';
	@override String get counter => '네이티브 카운트:';
	@override String get noMessages => '아직 받은 Flutter 메시지가 없습니다';
	@override String get listening => 'receiveFlutter 수신 중';
	@override String get notListening => '수신이 중지되었습니다. 수신 시작을 클릭하면 다시 시작합니다';
	@override String get parameterWindow => '동시통역 · 매개변수 창';
	@override String get testWindow => '동시통역 · 창 검증';
	@override String get runtimeHint => '먼저 Flutter 도구 모음의 확장 버튼으로 runtimeBridge를 등록하세요. 제거한 후 다시 호출하면 실패를 확인할 수 있습니다.';
	@override String get bridgeReady => '브리지 준비 완료';
	@override String get bridgeUnavailable => '브리지를 사용할 수 없습니다. Flutter 작업 공간에서 이 페이지를 여세요.';
	@override String get userStopped => '사용자가 중지함';
	@override String get microphonePassed => '확인에 성공하여 마이크를 해제했습니다';
	@override String get microphoneStopped => '확인이 중지되었습니다';
	@override String get microphoneRequesting => '마이크 접근 권한 요청 중…';
	@override String get insecureContext => '앱의 로컬 데모 또는 유효한 HTTPS 페이지를 여세요';
	@override String get permissionTimeout => '권한 요청 시간이 초과되었습니다. 중지한 후 다시 시도하세요.';
	@override String get deviceDisconnected => '기기 연결이 끊어졌습니다';
	@override String get microphoneActive => '마이크가 열렸습니다. 말하면서 레벨을 확인하세요';
	@override String get verificationComplete => '자동 검증 완료';
	@override String get checkComplete => '30초 확인 완료';
	@override String get levelUnavailable => '오디오 트랙이 열렸습니다. 이 환경에서는 레벨을 표시할 수 없습니다';
	@override String get permissionDenied => 'Windows 마이크 및 데스크톱 앱 접근 설정, 사이트 권한, iframe 정책을 확인하세요';
	@override String get deviceMissing => '마이크를 찾을 수 없습니다. 기기를 연결한 후 다시 시도하세요.';
	@override String get deviceUnreadable => '기기를 읽을 수 없습니다. 드라이버나 다른 앱의 사용 여부를 확인하세요.';
	@override String get microphoneFailed => '확인 실패';
	@override String get pageHidden => '페이지가 숨겨졌습니다';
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
class _Translations$native$ko extends Translations$native$en {
	_Translations$native$ko._(TranslationsKo root) : this._root = root, super.internal(root);

	final TranslationsKo _root; // ignore: unused_field

	// Translations
	@override String get showMain => '기본 창 표시';
	@override String get exit => '앱 종료';
	@override String get secondaryTitle => '동시통역 · 보조 창';
}

// Path: microphonePermission
class _Translations$microphonePermission$ko extends Translations$microphonePermission$en {
	_Translations$microphonePermission$ko._(TranslationsKo root) : this._root = root, super.internal(root);

	final TranslationsKo _root; // ignore: unused_field

	// Translations
	@override String get title => '마이크 권한';
	@override String get blockedTitle => '마이크 접근 제한';
	@override String request({required Object origin}) => '${origin}\n음성 수집을 위해 마이크 사용을 요청합니다.';
	@override String get blockedDescription => 'Windows 개인 정보 설정에서 마이크 및 데스크톱 앱 접근을 켠 후 다시 시도하세요.';
	@override String get description => '앱을 다시 시작해도 권한이 유지됩니다. Windows 마이크 접근도 켜져 있어야 합니다.';
	@override String get unknownStatus => '시스템 상태를 알 수 없습니다. 실제 수집 결과를 확인하세요.';
	@override String get deny => '거부';
	@override String get close => '닫기';
	@override String get openSettings => '마이크 설정';
	@override String get allow => '허용';
}

// Path: shortcuts
class _Translations$shortcuts$ko extends Translations$shortcuts$en {
	_Translations$shortcuts$ko._(TranslationsKo root) : this._root = root, super.internal(root);

	final TranslationsKo _root; // ignore: unused_field

	// Translations
	@override String get conflict => '이미 할당된 키입니다. 기존 설정을 변경하거나 삭제하세요.';
	@override String get unavailable => '시스템에 등록할 수 없습니다. 다른 키를 선택하거나 다시 시도하세요.';
	@override String get unsupportedKey => 'Control 또는 Alt와 F1–F24를 사용하세요(F12 제외).';
	@override String get unsupportedScope => '지원하지 않는 단축키 범위입니다.';
	@override String get revision => '다른 창에서 설정이 변경되었습니다. 새로 고치세요.';
	@override String get persistence => '저장하지 못했습니다. 이전 설정은 유지됩니다.';
	@override String get forbidden => '이 페이지에는 관리 권한이 없습니다.';
	@override String get stale => '페이지가 변경되었습니다. 다시 연결하세요.';
	@override String get notReady => '웹 페이지가 준비되지 않았습니다.';
	@override String get actionMissing => '앱에서 허용하지 않은 동작입니다.';
	@override String get backend => '단축키 서비스를 사용할 수 없습니다.';
	@override String get invalid => '잘못된 단축키 요청입니다.';
	@override String get timeout => '시간이 초과되었습니다. 재시도 전에 저장된 설정을 확인하세요.';
	@override String get closed => '단축키 연결이 닫혔습니다.';
	@override String get cleanup => '등록 정리에 실패했습니다. 설정 변경 전에 다시 시도하세요.';
}

/// The flat map containing all translations for locale <ko>.
/// Only for edge cases! For simple maps, use the map function of this library.
///
/// The Dart AOT compiler has issues with very large switch statements,
/// so the map is split into smaller functions (512 entries each).
extension on TranslationsKo {
	dynamic _flatMapFunction(String path) {
		return switch (path) {
			'appTitle' => '동시통역',
			'workspaceTitle' => '통역 작업 공간',
			'sendEvent' => 'Flutter 이벤트 보내기',
			'retry' => '다시 시도',
			'webError' => '웹 페이지를 불러오지 못했습니다',
			'unsupported' => '이 버전은 Windows만 지원합니다',
			'startupError' => 'WebView2 초기화에 실패했습니다. Microsoft Edge WebView2 Runtime이 설치되어 있는지 확인하세요.',
			'closeConfirmation.title' => '동시통역 창을 닫으시겠습니까?',
			'closeConfirmation.description' => '시스템 트레이로 최소화하면 기본 창의 페이지와 로컬 서비스가 계속 실행됩니다. 다른 창에는 영향을 주지 않습니다. 앱을 종료하면 모든 창이 닫히고 로컬 서비스가 중지됩니다.',
			'closeConfirmation.skipForSession' => '이번 실행 중에는 다시 묻지 않기',
			'closeConfirmation.skipForSessionHint' => '기본 창을 닫을 때 시스템 트레이로 최소화',
			'closeConfirmation.cancel' => '취소',
			'closeConfirmation.exit' => '앱 종료',
			'closeConfirmation.minimizeToTray' => '트레이로 최소화',
			'common.openLogs' => '로그 보기',
			'common.languageToggle' => '中文 / English',
			'common.refreshPage' => '새로고침',
			'common.goBack' => '뒤로',
			'developer.title' => '동시통역 · 개발 시작 페이지',
			'developer.heading' => '개발 모드',
			'developer.description' => '로컬 HTML 디렉터리를 선택하거나 웹 URL을 입력하여 앱을 여세요.',
			'developer.directory' => 'HTML 디렉터리',
			'developer.directoryHint' => '비워 두면 내장 데모를 사용합니다. 디렉터리의 절대 경로를 입력할 수도 있습니다',
			'developer.starting' => '시작 중…',
			'developer.start' => '서비스를 시작하고 앱 열기',
			'developer.url' => '웹 URL',
			'developer.urlHint' => '예: http://localhost:5173 또는 https://example.com',
			'developer.invalidUrl' => '유효한 HTTP/HTTPS 웹 URL을 입력하세요. 예: http://localhost:5173',
			'developer.loadUrl' => '웹 페이지 불러오기',
			'workspace.registerRuntime' => 'runtimeBridge 등록',
			'workspace.removeRuntime' => 'runtimeBridge 제거',
			'workspace.noJsCall' => '아직 JS를 호출하지 않았습니다',
			'workspace.logsFailed' => ({required Object error}) => '로그를 열지 못했습니다: ${error}',
			'workspace.sendFailed' => ({required Object error}) => '메시지를 보내지 못했습니다: ${error}',
			'workspace.messageSent' => '웹 페이지로 메시지를 보냈습니다',
			'workspace.sendMessage' => 'Flutter → JS 메시지',
			'logs.title' => '동시통역 · 로그',
			'logs.readFailed' => ({required Object error}) => '로그를 읽지 못했습니다: ${error}',
			'logs.resume' => '계속',
			'logs.pause' => '일시 중지',
			'logs.clear' => '표시 내용 지우기',
			'logs.search' => '메시지, 출처 또는 창 ID 검색',
			'logs.allLevels' => '모든 수준',
			'logs.summary' => ({required Object count}) => '${count}개 표시 · 최대 1000개 캐시 · 최신순',
			'logs.empty' => '일치하는 로그가 없습니다',
			'logs.window' => '창',
			'web.pageTitle' => '동시통역 · 브리지 데모',
			'web.heading' => 'Flutter ↔ Web 브리지 데모',
			'web.bridgeWaiting' => '브리지가 준비되기를 기다리는 중…',
			'web.microphoneHeading' => '마이크 하드웨어 확인',
			'web.microphoneDescription' => '로컬에서 마이크 오디오 트랙과 입력 레벨을 확인합니다. 오디오를 저장하거나 업로드하거나 재생하지 않습니다. 말하면서 레벨을 확인하세요. 수동 확인은 30초 후 자동으로 중지됩니다.',
			'web.microphoneStart' => '확인 시작',
			'web.microphoneStop' => '중지 및 해제',
			'web.microphoneVerify' => '자동 검증(2초 후 해제)',
			'web.microphoneIdle' => '아직 확인하지 않음',
			'web.inputLevel' => '입력 레벨',
			'web.microphonePrompt' => '확인을 시작하여 마이크 접근 권한을 요청하세요',
			'web.promiseHeading' => 'JS → Flutter: 네이티브 Promise와 SDK',
			'web.promiseDescription' => '먼저 interpreter.ready()를 기다리세요. 네이티브 callHandler는 {ok, result/error}를 반환합니다. SDK call은 result를 반환하고, 실패하면 code가 있는 Error를 던집니다.',
			'web.rawCall' => '네이티브 callHandler: 창 상태',
			'web.rawError' => '네이티브 오류: INVALID_REQUEST',
			'web.sdkError' => 'SDK 오류: METHOD_NOT_FOUND',
			'web.appInfo' => '앱 정보 가져오기',
			'web.ping' => 'Ping 테스트',
			'web.complex' => '중국어 텍스트와 중첩 객체',
			'web.array' => '배열',
			'web.empty' => 'data 생략(기본값 {})',
			'web.nullData' => '명시적 null(null 반환)',
			'web.handlersHeading' => '이름이 있는 handler와 동적 등록',
			'web.handlersDescription' => '다중 handler 검증은 windowBridge, logBridge, echoBridge(key: invoke)를 호출하고 logBridge에서 창 메서드를 호출할 수 없는지 확인합니다. Flutter 도구 모음의 확장 버튼으로 동적 handler를 먼저 등록하세요. 제거한 후 다시 호출하면 실패를 확인할 수 있습니다.',
			'web.multiHandler' => '여러 handler 검증',
			'web.runtimeHandler' => 'runtimeBridge 호출',
			'web.openLogs' => '로그 보기',
			'web.writeLog' => 'JS 로그 보내기(null 반환)',
			'web.windowsHeading' => '네이티브 창',
			'web.newWindow' => '네이티브 창 만들기',
			'web.customWindow' => '매개변수가 있는 창 만들기',
			'web.windowContext' => '현재 창의 생성 매개변수 읽기',
			'web.pinWindow' => '현재 창을 항상 위에 표시',
			'web.unpinWindow' => '항상 위에 표시 해제',
			'web.restoreNormal' => '일반 창 복원(캐시된 위치 및 크기 사용)',
			'web.pinDescription' => '고정 버튼은 interpreterSetPinned를 직접 호출합니다. 유일한 인수는 불리언으로, true는 고정하고 false는 해제합니다.',
			'web.width' => '너비',
			'web.height' => '높이',
			'web.keep' => '유지',
			'web.automatic' => '자동/캐시',
			'web.windowMode' => '창 모드',
			'web.keepMode' => '현재 모드 유지',
			'web.floating' => 'floating(플로팅 창)',
			'web.normal' => 'normal(일반 창)',
			'web.resizePolicy' => '플로팅 창 크기 조정 설정',
			'web.keepResize' => '현재 설정 유지(플로팅 진입 시 기본적으로 비활성화)',
			'web.allowResize' => '크기 조정 허용',
			'web.disableResize' => '크기 조정 금지',
			'web.resize' => '창 크기 조정',
			'web.sizeDescription' => 'interpreterSetWindowSize의 모든 필드는 선택 사항입니다. 너비와 높이는 웹 뷰포트의 논리 픽셀(innerWidth/innerHeight)이며 Flutter 도구 모음과 상태 영역은 제외됩니다. X/Y는 창 바깥 테두리 왼쪽 위의 물리적 화면 좌표입니다. 처음 플로팅 모드로 전환하면 오른쪽 위에서 논리 픽셀 24만큼 여백을 둡니다. 일반 모드로 돌아갈 때는 캐시된 위치와 크기를 복원한 후 지정한 위치를 적용합니다.',
			'web.modeDescription' => '빈 필드는 보내지 않습니다. normal로 전환하면 위치, 크기 및 조작 기능을 복원한 후 입력한 너비와 높이를 적용합니다. floating은 기본적으로 항상 위에 표시되고 드래그할 수 있으며 크기 조정은 불가능합니다. 크기 조정 허용은 고정 상태와 별개로 가장자리 크기 조정을 활성화합니다.',
			'web.normalDescription' => 'normal은 항상 크기 조정을 허용하고 제목 표시줄, 시스템 메뉴, 최대화/최소화/닫기 기능을 복원합니다. resizable: false는 floating 모드에만 적용됩니다.',
			'web.windowState' => 'SDK: 창 상태',
			'web.windowTest' => '창 기능 검증',
			'web.windowTestDescription' => '검증은 현재 고정 상태를 전환한 뒤 복원하고, 중국어 매개변수가 있는 자식 창을 만듭니다. 자식 창에서 생성 매개변수를 읽고 완료 후 수동으로 닫으세요.',
			'web.languageHeading' => '앱 언어',
			'web.languageDescription' => 'changeLang은 언어 배열의 첫 항목(예: [\'en\'])으로 앱 언어를 전환합니다. 기본적으로 기기 언어를 따르며 system으로 이 설정을 복원합니다. 중국어와 영어를 지원하고, 대체 언어는 영어입니다.',
			'web.chinese' => '中文',
			'web.systemLanguage' => '기기 언어 따르기',
			'web.results' => '호출 결과',
			'web.waiting' => '호출 대기 중…',
			'web.messagesHeading' => 'Flutter → JS: receiveFlutter',
			'web.messagesDescription' => 'Flutter 도구 모음의 메시지 또는 카운터 버튼을 클릭하면 {key, data}를 볼 수 있습니다. key에 따라 native.message / native.counter를 처리하세요. 전송은 스크립트 실행만 확인하며 웹 측 비즈니스 응답을 기다리지 않습니다.',
			'web.listen' => '수신 시작',
			'web.unlisten' => '수신 중지',
			'web.counter' => '네이티브 카운트:',
			'web.noMessages' => '아직 받은 Flutter 메시지가 없습니다',
			'web.listening' => 'receiveFlutter 수신 중',
			'web.notListening' => '수신이 중지되었습니다. 수신 시작을 클릭하면 다시 시작합니다',
			'web.parameterWindow' => '동시통역 · 매개변수 창',
			'web.testWindow' => '동시통역 · 창 검증',
			'web.runtimeHint' => '먼저 Flutter 도구 모음의 확장 버튼으로 runtimeBridge를 등록하세요. 제거한 후 다시 호출하면 실패를 확인할 수 있습니다.',
			'web.bridgeReady' => '브리지 준비 완료',
			'web.bridgeUnavailable' => '브리지를 사용할 수 없습니다. Flutter 작업 공간에서 이 페이지를 여세요.',
			'web.userStopped' => '사용자가 중지함',
			'web.microphonePassed' => '확인에 성공하여 마이크를 해제했습니다',
			'web.microphoneStopped' => '확인이 중지되었습니다',
			'web.microphoneRequesting' => '마이크 접근 권한 요청 중…',
			'web.insecureContext' => '앱의 로컬 데모 또는 유효한 HTTPS 페이지를 여세요',
			'web.permissionTimeout' => '권한 요청 시간이 초과되었습니다. 중지한 후 다시 시도하세요.',
			'web.deviceDisconnected' => '기기 연결이 끊어졌습니다',
			'web.microphoneActive' => '마이크가 열렸습니다. 말하면서 레벨을 확인하세요',
			'web.verificationComplete' => '자동 검증 완료',
			'web.checkComplete' => '30초 확인 완료',
			'web.levelUnavailable' => '오디오 트랙이 열렸습니다. 이 환경에서는 레벨을 표시할 수 없습니다',
			'web.permissionDenied' => 'Windows 마이크 및 데스크톱 앱 접근 설정, 사이트 권한, iframe 정책을 확인하세요',
			'web.deviceMissing' => '마이크를 찾을 수 없습니다. 기기를 연결한 후 다시 시도하세요.',
			'web.deviceUnreadable' => '기기를 읽을 수 없습니다. 드라이버나 다른 앱의 사용 여부를 확인하세요.',
			'web.microphoneFailed' => '확인 실패',
			'web.pageHidden' => '페이지가 숨겨졌습니다',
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
			'native.showMain' => '기본 창 표시',
			'native.exit' => '앱 종료',
			'native.secondaryTitle' => '동시통역 · 보조 창',
			'microphonePermission.title' => '마이크 권한',
			'microphonePermission.blockedTitle' => '마이크 접근 제한',
			'microphonePermission.request' => ({required Object origin}) => '${origin}\n음성 수집을 위해 마이크 사용을 요청합니다.',
			'microphonePermission.blockedDescription' => 'Windows 개인 정보 설정에서 마이크 및 데스크톱 앱 접근을 켠 후 다시 시도하세요.',
			'microphonePermission.description' => '앱을 다시 시작해도 권한이 유지됩니다. Windows 마이크 접근도 켜져 있어야 합니다.',
			'microphonePermission.unknownStatus' => '시스템 상태를 알 수 없습니다. 실제 수집 결과를 확인하세요.',
			'microphonePermission.deny' => '거부',
			'microphonePermission.close' => '닫기',
			'microphonePermission.openSettings' => '마이크 설정',
			'microphonePermission.allow' => '허용',
			'shortcuts.conflict' => '이미 할당된 키입니다. 기존 설정을 변경하거나 삭제하세요.',
			'shortcuts.unavailable' => '시스템에 등록할 수 없습니다. 다른 키를 선택하거나 다시 시도하세요.',
			'shortcuts.unsupportedKey' => 'Control 또는 Alt와 F1–F24를 사용하세요(F12 제외).',
			'shortcuts.unsupportedScope' => '지원하지 않는 단축키 범위입니다.',
			'shortcuts.revision' => '다른 창에서 설정이 변경되었습니다. 새로 고치세요.',
			'shortcuts.persistence' => '저장하지 못했습니다. 이전 설정은 유지됩니다.',
			'shortcuts.forbidden' => '이 페이지에는 관리 권한이 없습니다.',
			'shortcuts.stale' => '페이지가 변경되었습니다. 다시 연결하세요.',
			'shortcuts.notReady' => '웹 페이지가 준비되지 않았습니다.',
			'shortcuts.actionMissing' => '앱에서 허용하지 않은 동작입니다.',
			'shortcuts.backend' => '단축키 서비스를 사용할 수 없습니다.',
			'shortcuts.invalid' => '잘못된 단축키 요청입니다.',
			'shortcuts.timeout' => '시간이 초과되었습니다. 재시도 전에 저장된 설정을 확인하세요.',
			'shortcuts.closed' => '단축키 연결이 닫혔습니다.',
			'shortcuts.cleanup' => '등록 정리에 실패했습니다. 설정 변경 전에 다시 시도하세요.',
			_ => null,
		};
	}
}
