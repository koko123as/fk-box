// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'l10n.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get rule => 'Правило';

  @override
  String get rules => 'Правила';

  @override
  String get global => 'Глобальный';

  @override
  String get direct => 'Прямой';

  @override
  String get dashboard => 'Панель';

  @override
  String get proxies => 'Прокси';

  @override
  String get profile => 'Профиль';

  @override
  String get profiles => 'Профили';

  @override
  String get tools => 'Инструменты';

  @override
  String get logs => 'Логи';

  @override
  String get resources => 'Ресурсы';

  @override
  String get usageDay => 'День';

  @override
  String get usageWeek => 'Неделя';

  @override
  String get usageMonth => 'Месяц';

  @override
  String get usageToday => 'Сегодня';

  @override
  String get usageYesterday => 'Вчера';

  @override
  String get usageThisWeek => 'Эта неделя';

  @override
  String get usageLastWeek => 'Прошлая неделя';

  @override
  String get usageThisMonth => 'Этот месяц';

  @override
  String get usageLastMonth => 'Прошлый месяц';

  @override
  String get usagePrevious => 'Назад';

  @override
  String get usageNext => 'Вперёд';

  @override
  String get usageProxy => 'Прокси';

  @override
  String get usageApps => 'Приложения';

  @override
  String get usageDomains => 'Домены';

  @override
  String get usageNodes => 'Узлы';

  @override
  String usageAllDay(Object period) {
    return '$period, весь день';
  }

  @override
  String usageProxyShare(Object percent) {
    return 'Через прокси: $percent%';
  }

  @override
  String usageLargestShown(Object count) {
    return 'Показаны только $count с наибольшим расходом';
  }

  @override
  String get usageAllApps => 'Все приложения';

  @override
  String get usageAllDomains => 'Все домены';

  @override
  String get usageAllNodes => 'Все узлы';

  @override
  String get usageAppDetail => 'О приложении';

  @override
  String get usageDomainDetail => 'О домене';

  @override
  String get usageNodeDetail => 'Об узле';

  @override
  String get usageHosts => 'Имена хостов';

  @override
  String usageShare(Object percent) {
    return '$percent% от общего';
  }

  @override
  String get usageOff => 'Статистика трафика выключена';

  @override
  String get usageOffNotice => 'Новый трафик не записывается';

  @override
  String get usageOffDesc =>
      'Включите, чтобы учитывать трафик по приложениям, доменам и узлам. Данные хранятся только на этом устройстве.';

  @override
  String get usageNotRecording => 'Не записывается';

  @override
  String get usageNoTraffic => 'Трафика пока нет';

  @override
  String get usageTodayNarrow => 'Сег.';

  @override
  String get trafficUsage => 'Статистика трафика';

  @override
  String get networkSpeed => 'Скорость сети';

  @override
  String get outboundMode => 'Режим исходящего трафика';

  @override
  String get noProfileDirect => 'Без профиля, весь трафик напрямую';

  @override
  String get serviceStatus => 'Состояние сервисов';

  @override
  String get serviceRestricted => 'Доступ ограничен';

  @override
  String get serviceAvailable => 'Доступен';

  @override
  String get serviceUnavailable => 'Недоступен';

  @override
  String get serviceFailed => 'Ошибка проверки';

  @override
  String get serviceDisallowedIsp => 'Недопустимый провайдер';

  @override
  String get serviceBlocked => 'Заблокировано';

  @override
  String get serviceUnsupportedRegion => 'Регион не поддерживается';

  @override
  String get serviceOriginalsOnly => 'Только оригиналы';

  @override
  String get serviceComingSoon => 'Скоро появится';

  @override
  String get servicePending => 'Не проверено';

  @override
  String get serviceManage => 'Управление сервисами';

  @override
  String get serviceCheckAll => 'Проверить все';

  @override
  String get upload => 'Отдача';

  @override
  String get download => 'Загрузка';

  @override
  String get usedTraffic => 'Использованный трафик';

  @override
  String get totalTraffic => 'Общий трафик';

  @override
  String get expireTime => 'Срок действия';

  @override
  String get nullProfileDesc => 'Добавьте профиль, чтобы начать';

  @override
  String get settings => 'Настройки';

  @override
  String get language => 'Язык';

  @override
  String get defaultText => 'По умолчанию';

  @override
  String get more => 'Ещё';

  @override
  String get other => 'Другое';

  @override
  String get about => 'О программе';

  @override
  String get en => 'Английский';

  @override
  String get es => 'Испанский';

  @override
  String get fr => 'Французский';

  @override
  String get ja => 'Японский';

  @override
  String get ko => 'Корейский';

  @override
  String get ru => 'Русский';

  @override
  String get zhCN => 'Упрощённый китайский';

  @override
  String get theme => 'Тема';

  @override
  String get runtimeConfig => 'Конфигурация выполнения';

  @override
  String get tun => 'TUN';

  @override
  String get tailscale => 'Tailscale';

  @override
  String get tunDesc => 'TUN работает только в режиме администратора.';

  @override
  String get minimizeOnExit => 'Сворачивать при выходе';

  @override
  String get autoLaunch => 'Автозапуск';

  @override
  String get silentLaunch => 'Тихий запуск';

  @override
  String get autoRun => 'Автовключение';

  @override
  String get autoRunDesc =>
      'Автовключение запускает прокси при открытии приложения.';

  @override
  String get logcat => 'Захват логов';

  @override
  String get logcatDesc =>
      'При отключении захвата логов раздел логов скрывается.';

  @override
  String get autoCheckUpdate => 'Автопроверка обновлений';

  @override
  String get updateChannel => 'Канал обновлений';

  @override
  String get updateChannelStable => 'Стабильный';

  @override
  String get updateChannelPre => 'Предварительный';

  @override
  String get checkCertificate => 'Проверять TLS-сертификаты';

  @override
  String get checkCertificateDesc =>
      'Без проверки TLS-сертификатов подписки и резервные копии уязвимы для атаки «человек посередине».';

  @override
  String get accessControl => 'Контроль доступа';

  @override
  String get edit => 'Редактировать';

  @override
  String get confirm => 'Подтвердить';

  @override
  String get update => 'Обновить';

  @override
  String get add => 'Добавить';

  @override
  String get save => 'Сохранить';

  @override
  String get delete => 'Удалить';

  @override
  String get qrcode => 'QR-код';

  @override
  String get qrcodeDesc => 'Сканируйте QR-код, чтобы получить профиль';

  @override
  String get url => 'URL';

  @override
  String get link => 'Ссылка';

  @override
  String get file => 'Файл';

  @override
  String get name => 'Название';

  @override
  String get profileNameNullValidationDesc => 'Введите название профиля';

  @override
  String get profileUrlNullValidationDesc => 'Введите URL профиля';

  @override
  String get profileUrlInvalidValidationDesc =>
      'Введите корректный URL профиля';

  @override
  String get autoUpdate => 'Автообновление';

  @override
  String get autoUpdateInterval => 'Интервал автообновления';

  @override
  String get profileAutoUpdateIntervalNullValidationDesc =>
      'Введите интервал автообновления';

  @override
  String get profileAutoUpdateIntervalInvalidValidationDesc =>
      'Введите корректный интервал';

  @override
  String get themeMode => 'Режим темы';

  @override
  String get themeColor => 'Цвет темы';

  @override
  String get preview => 'Предпросмотр';

  @override
  String get auto => 'Авто';

  @override
  String get light => 'Светлая';

  @override
  String get dark => 'Тёмная';

  @override
  String get importFromLink => 'Импорт по ссылке';

  @override
  String get sendFromPhone => 'Отправить с телефона';

  @override
  String get sendFromPhoneTip =>
      'Отсканируйте код камерой телефона и вставьте ссылку на открывшейся странице. Оба устройства должны быть в одной сети.';

  @override
  String get sendFromPhoneNoNetwork =>
      'Это устройство не подключено к локальной сети';

  @override
  String get sendFromPhonePermissionDenied =>
      'Чтобы получить ссылку с телефона, MewBox нужно разрешение «Устройства поблизости» для доступа к локальной сети. Включите его в настройках приложения.';

  @override
  String get sendFromPhonePageTitle => 'Отправить ссылку в MewBox';

  @override
  String get sendFromPhonePageHint => 'Ссылка на подписку';

  @override
  String get send => 'Отправить';

  @override
  String get sendFromPhonePageSent =>
      'Отправлено. Подтвердите импорт на другом устройстве.';

  @override
  String get sendFromPhoneConfirmTitle => 'Импортировать ссылку с телефона?';

  @override
  String get shareQrcodeTip =>
      'Отсканируйте в MewBox на другом устройстве, чтобы импортировать этот профиль.';

  @override
  String get qrcodeTooLongTip =>
      'Ссылка слишком длинная для QR-кода. Используйте «Копировать ссылку».';

  @override
  String get submit => 'Отправить';

  @override
  String createProfileFromUrlTip(Object url) {
    return 'Создать профиль по ссылке $url?';
  }

  @override
  String get create => 'Создать';

  @override
  String get pleaseUploadValidQrcode => 'Загрузите корректный QR-код';

  @override
  String get blacklistMode => 'Режим чёрного списка';

  @override
  String get whitelistMode => 'Режим белого списка';

  @override
  String get selectAll => 'Выбрать всё';

  @override
  String get cancelSelectAll => 'Снять выделение';

  @override
  String get appAccessControl => 'Контроль доступа приложений';

  @override
  String get accessControlAllowDesc =>
      'Через VPN проходят только выбранные приложения';

  @override
  String get accessControlNotAllowDesc =>
      'Выбранные приложения исключаются из VPN';

  @override
  String get accessControlDisabledDesc =>
      'Контроль доступа приложений отключён';

  @override
  String accessControlSelectedCount(num count) {
    return 'Выбрано: $count';
  }

  @override
  String get port => 'Порт';

  @override
  String get logLevel => 'Уровень логов';

  @override
  String get show => 'Показать';

  @override
  String get exit => 'Выход';

  @override
  String get systemProxy => 'Системный прокси';

  @override
  String get safeMode => 'Безопасный режим';

  @override
  String safeModeAppTitle(Object appName) {
    return '$appName (Безопасный режим)';
  }

  @override
  String get project => 'Проект';

  @override
  String get core => 'Ядро';

  @override
  String get ui => 'UI';

  @override
  String get tabAnimation => 'Анимация вкладок';

  @override
  String get desc =>
      'Многоплатформенный прокси-клиент на основе ядра sing-box: простой и удобный, с открытым исходным кодом и без рекламы.';

  @override
  String get startVpn => 'Запуск VPN…';

  @override
  String get stopVpn => 'Остановка VPN…';

  @override
  String get compatible => 'Режим совместимости';

  @override
  String get notSelectedTip => 'Текущую группу прокси нельзя выбрать';

  @override
  String get changeProxyFailedTip =>
      'Не удалось переключить прокси; восстановлен предыдущий выбор';

  @override
  String get databaseWriteFailedTip =>
      'Не удалось сохранить изменение; оно отменено';

  @override
  String get tip => 'Подсказка';

  @override
  String get account => 'Аккаунт';

  @override
  String get backup => 'Резервное копирование';

  @override
  String get backupSuccess => 'Резервная копия создана';

  @override
  String get noInfo => 'Нет информации';

  @override
  String get pleaseBindWebDAV => 'Привяжите WebDAV';

  @override
  String get bind => 'Привязать';

  @override
  String get connectivity => 'Подключение: ';

  @override
  String get webDAVConfiguration => 'Настройка WebDAV';

  @override
  String get address => 'Адрес';

  @override
  String get addressTip => 'Введите корректный адрес WebDAV';

  @override
  String get password => 'Пароль';

  @override
  String get checkUpdate => 'Проверить обновления';

  @override
  String get discoverNewVersion => 'Доступна новая версия';

  @override
  String get checkUpdateError => 'У вас уже последняя версия';

  @override
  String get goDownload => 'Скачать';

  @override
  String get unknown => 'Неизвестно';

  @override
  String get country => 'Регион';

  @override
  String get search => 'Поиск';

  @override
  String get app => 'Приложение';

  @override
  String get general => 'Общие';

  @override
  String get startupAndBackground => 'Запуск и фоновая работа';

  @override
  String get logsAndDiagnostics => 'Логи и диагностика';

  @override
  String get userAgent => 'User-Agent';

  @override
  String get requests => 'Запросы';

  @override
  String get captureOverview => 'Обзор захвата';

  @override
  String get captureLive => 'Активные';

  @override
  String get captureFailures => 'Ошибки связи';

  @override
  String get captureRetained => 'В журнале';

  @override
  String get captureThroughput => 'Скорость';

  @override
  String get captureQuality => 'Маршруты и качество';

  @override
  String captureRecent(Object count) {
    return 'Подключений: $count';
  }

  @override
  String get captureHosts => 'Топ хостов';

  @override
  String get captureCount => 'Число';

  @override
  String get captureByCount => 'По числу';

  @override
  String get captureByTraffic => 'По трафику';

  @override
  String get captureBlocked => 'Блок';

  @override
  String get captureMixed => 'Несколько';

  @override
  String get recentRequests => 'Последние запросы';

  @override
  String get init => 'Инициализация';

  @override
  String get infiniteTime => 'Бессрочно';

  @override
  String get connections => 'Соединения';

  @override
  String get liveConnections => 'Активные соединения';

  @override
  String get speed => 'Скорость';

  @override
  String get closeActiveConnections => 'Закрыть все активные соединения';

  @override
  String closeActiveConnectionsTip(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Закрыть $count активного соединения?',
      many: 'Закрыть $count активных соединений?',
      few: 'Закрыть $count активных соединения?',
      one: 'Закрыть $count активное соединение?',
    );
    return '$_temp0 Приложения переподключатся сами, но текущие загрузки и звонки могут прерваться.';
  }

  @override
  String get connectionsAll => 'Все';

  @override
  String get connectionsActive => 'Активные';

  @override
  String get connectionsFailed => 'Сбои';

  @override
  String get connectionRuleGlobal => 'Глобальный режим';

  @override
  String get connectionRuleNone => 'Без правила';

  @override
  String get failureRefused => 'Отклонено';

  @override
  String get failureUnreachable => 'Недоступно';

  @override
  String get failureDns => 'Ошибка DNS';

  @override
  String get failureHandshake => 'Ошибка рукопожатия';

  @override
  String get failureOther => 'Другая ошибка';

  @override
  String get connectionClosed => 'Закрыто';

  @override
  String get timeline => 'Хронология';

  @override
  String get connectionInfo => 'Сведения';

  @override
  String connectionRuleIndex(Object number) {
    return '№ $number';
  }

  @override
  String get handshake => 'Рукопожатие';

  @override
  String get now => 'Сейчас';

  @override
  String get connectionEndLocal => 'Закрыто локально';

  @override
  String get connectionEndRemote => 'Закрыто удалённой стороной';

  @override
  String get connectionEndFinished => 'Завершено';

  @override
  String get connectionEndReset => 'Сброшено';

  @override
  String get connectionEndCore => 'Закрыто ядром';

  @override
  String get fakeIpMapping => 'Сопоставление fake-ip';

  @override
  String get dnsFromHosts => 'Из hosts';

  @override
  String get condition => 'Условие';

  @override
  String get addCondition => 'Добавить условие';

  @override
  String get conditionField => 'Поле';

  @override
  String get conditionContains => 'Содержит';

  @override
  String get conditionEquals => 'Равно';

  @override
  String get conditionTip =>
      'Условия по одному полю объединяются через «или», по разным полям — через «и». Поиск понимает ту же запись, например host:github.com -app:chrome.';

  @override
  String get conditionNotContains => 'Не содержит';

  @override
  String get conditionNotEquals => 'Не равно';

  @override
  String get editCondition => 'Изменить условие';

  @override
  String conditionValuesIn(String field) {
    return '$field в списке';
  }

  @override
  String conditionShows(String count) {
    return 'Останется соединений: $count';
  }

  @override
  String get conditionRows => 'В строке — любое, строки — все';

  @override
  String get clearAll => 'Очистить всё';

  @override
  String get conditionOr => 'или';

  @override
  String get connectionPath => 'Маршрут';

  @override
  String get processPath => 'Путь процесса';

  @override
  String get proxyNode => 'Узел';

  @override
  String get closingTime => 'Время закрытия';

  @override
  String processUid(int uid) {
    return 'UID $uid';
  }

  @override
  String get onlyThisApp => 'Только это приложение';

  @override
  String get hideThisHost => 'Скрыть этот хост';

  @override
  String get copySummary => 'Копировать сводку';

  @override
  String get inbound => 'Входящие';

  @override
  String get intranetIP => 'Внутренний IP';

  @override
  String get allowLan => 'Разрешить LAN';

  @override
  String get view => 'Просмотр';

  @override
  String get cut => 'Вырезать';

  @override
  String get copy => 'Копировать';

  @override
  String get clipboardWriteFailed =>
      'Не удалось скопировать в буфер обмена. Возможно, выделение слишком велико';

  @override
  String get paste => 'Вставить';

  @override
  String get testUrl => 'URL для теста';

  @override
  String get delayTestTimeout => 'Тайм-аут теста задержки';

  @override
  String get sync => 'Синхронизация';

  @override
  String get exclude => 'Скрыть из недавних задач';

  @override
  String get compact => 'Компактный';

  @override
  String get tab => 'Вкладки';

  @override
  String get list => 'Список';

  @override
  String get delay => 'Задержка';

  @override
  String get style => 'Стиль';

  @override
  String get size => 'Размер';

  @override
  String get sort => 'Сортировка';

  @override
  String get columns => 'Столбцы';

  @override
  String get proxyGroup => 'Группа прокси';

  @override
  String get go => 'Перейти';

  @override
  String get externalLink => 'Внешняя ссылка';

  @override
  String get autoCloseConnections => 'Автозакрытие соединений';

  @override
  String get showNotificationStopAction => 'Кнопка остановки в уведомлении';

  @override
  String get pureBlackMode => 'Чисто чёрный режим';

  @override
  String get sidebar => 'Боковая панель';

  @override
  String get backgroundBlur => 'Размытие фона';

  @override
  String get listIcons => 'Значки списков';

  @override
  String get filledIcons => 'Заполненные значки';

  @override
  String get entries => ' записей';

  @override
  String get local => 'Локально';

  @override
  String get remote => 'Удалённо';

  @override
  String get mode => 'Режим';

  @override
  String get time => 'Время';

  @override
  String get source => 'Источник';

  @override
  String get action => 'Действие';

  @override
  String get intelligentSelected => 'Умный выбор';

  @override
  String get clipboardImport => 'Импорт из буфера обмена';

  @override
  String get clipboardNoPackageNames =>
      'В буфере обмена нет допустимых имён пакетов';

  @override
  String get clipboardExport => 'Экспорт в буфер обмена';

  @override
  String get layout => 'Макет';

  @override
  String get tight => 'Плотный';

  @override
  String get standard => 'Стандартный';

  @override
  String get loose => 'Свободный';

  @override
  String get profilesSort => 'Сортировка профилей';

  @override
  String get start => 'Старт';

  @override
  String get runTime => 'Время работы';

  @override
  String get stop => 'Стоп';

  @override
  String get key => 'Ключ';

  @override
  String get value => 'Значение';

  @override
  String get options => 'Опции';

  @override
  String get enabled => 'Включено';

  @override
  String get disabled => 'Выключено';

  @override
  String get loopback => 'Снятие ограничения loopback для UWP';

  @override
  String get ruleSets => 'Наборы правил';

  @override
  String get subscriptionInfo => 'Информация о подписке';

  @override
  String get discardChanges => 'Отменить изменения?';

  @override
  String get quickEdit => 'Быстрое редактирование';

  @override
  String get status => 'Статус';

  @override
  String get dnsMode => 'Режим DNS';

  @override
  String get domain => 'Домен';

  @override
  String get reset => 'Сброс';

  @override
  String get actionView => 'Показать/Скрыть';

  @override
  String get actionStart => 'Старт/Стоп';

  @override
  String get actionMode => 'Переключить режим';

  @override
  String get actionProxy => 'Системный прокси';

  @override
  String get actionTun => 'TUN';

  @override
  String get actionRuleMode => 'Режим правил';

  @override
  String get actionGlobalMode => 'Глобальный режим';

  @override
  String get actionDirectMode => 'Прямой режим';

  @override
  String get actionDelayTest => 'Проверить все задержки';

  @override
  String get actionUpdateProfiles => 'Обновить профили';

  @override
  String get hotkeyManagement => 'Горячие клавиши';

  @override
  String get hotkeyDesc =>
      'Глобальные горячие клавиши работают, даже когда окно скрыто. Нажмите на действие, чтобы записать сочетание клавиш.';

  @override
  String get hotkeyNotSet => 'Не задано';

  @override
  String get pressKeyboard => 'Нажмите сочетание клавиш';

  @override
  String hotkeyNeedsModifier(Object modifiers) {
    return 'Добавьте хотя бы одну из клавиш: $modifiers';
  }

  @override
  String hotkeyConflictWith(Object action) {
    return 'Уже используется для «$action». При сохранении будет перенесено сюда.';
  }

  @override
  String get hotkeyUnavailable =>
      'Не зарегистрировано: сочетание может быть занято другим приложением';

  @override
  String get remove => 'Убрать';

  @override
  String get noNetwork => 'Нет сети';

  @override
  String get exportLogs => 'Экспорт логов';

  @override
  String get exportSuccess => 'Экспорт выполнен';

  @override
  String get iconStyle => 'Стиль значков';

  @override
  String get iconStyleFilled => 'С подложкой';

  @override
  String get iconStylePlain => 'Без подложки';

  @override
  String get iconStyleHidden => 'Скрыто';

  @override
  String get filter => 'Фильтр';

  @override
  String get hideTimeoutProxies => 'Скрывать прокси с таймаутом';

  @override
  String get network => 'Сеть';

  @override
  String get bypassDomain => 'Исключённые домены';

  @override
  String get pacMode => 'Режим PAC';

  @override
  String get pacScript => 'Скрипт PAC';

  @override
  String get bypassLocalWindowsOnly => 'Только Windows: имена хостов без точки';

  @override
  String get resetTip => 'Вы уверены, что хотите выполнить сброс?';

  @override
  String get icon => 'Значок';

  @override
  String get noData => 'Нет данных';

  @override
  String get fontFamily => 'Шрифт';

  @override
  String get installedFonts => 'Установленные шрифты';

  @override
  String get toggle => 'Переключить';

  @override
  String get system => 'Система';

  @override
  String get copyEnvVar => 'Копировать переменные окружения';

  @override
  String get memoryCardSettings => 'Настройки карточки памяти';

  @override
  String get memoryDistribution => 'Распределение';

  @override
  String get memoryTrend => 'Динамика';

  @override
  String secondsAgoShort(Object count) {
    return '$count с назад';
  }

  @override
  String get memoryInfo => 'Память';

  @override
  String get total => 'Всего';

  @override
  String get memoryCoreNotRunning => 'Ядро не запущено';

  @override
  String get memoryStale =>
      'Не удалось обновить данные. Показаны предыдущие значения.';

  @override
  String get memoryEstimateDesc =>
      'Оценка по резидентной памяти процессов; может отличаться от данных системы.';

  @override
  String get dialog => 'Диалог';

  @override
  String get cancel => 'Отмена';

  @override
  String get fileIsUpdate => 'Файл изменён. Сохранить изменения?';

  @override
  String get profileHasUpdate => 'Профиль изменён. Отключить автообновление?';

  @override
  String get hasCacheChange => 'Кэшировать изменения?';

  @override
  String get copySuccess => 'Скопировано';

  @override
  String get copyLink => 'Копировать ссылку';

  @override
  String get exportFile => 'Экспорт файла';

  @override
  String get cacheCorrupt => 'Кэш повреждён. Очистить его?';

  @override
  String get detectionTip => 'Использует сторонний API; только для справки';

  @override
  String get listen => 'Прослушивание';

  @override
  String get undo => 'Отменить';

  @override
  String get redo => 'Повторить';

  @override
  String get lineWrap => 'Перенос строк';

  @override
  String get none => 'Нет';

  @override
  String get advancedConfig => 'Расширенная конфигурация';

  @override
  String get content => 'Содержимое';

  @override
  String get saveChanges => 'Сохранить изменения?';

  @override
  String get applied => 'Применено';

  @override
  String get navigationBarStyle => 'Нижняя панель';

  @override
  String get floating => 'Плавающая';

  @override
  String get docked => 'Закреплённая';

  @override
  String get slide => 'Сдвиг';

  @override
  String get fade => 'Растворение';

  @override
  String get pureBlack => 'Чисто чёрный';

  @override
  String get customColor => 'Свой цвет';

  @override
  String get colorStyle => 'Стиль палитры';

  @override
  String get grid => 'Сетка';

  @override
  String get spectrum => 'Спектр';

  @override
  String get sliders => 'Ползунки';

  @override
  String get hue => 'Оттенок';

  @override
  String get saturation => 'Насыщенность';

  @override
  String get brightness => 'Яркость';

  @override
  String get hex => 'Hex';

  @override
  String get monochromeScheme => 'Монохром';

  @override
  String get vividStyle => 'Яркий';

  @override
  String get tintedStyle => 'Тонированный';

  @override
  String get softStyle => 'Мягкий';

  @override
  String get developerMode => 'Режим разработчика';

  @override
  String get developerModeEnableTip => 'Режим разработчика включён.';

  @override
  String get messageTest => 'Тест сообщения';

  @override
  String get messageTestTip => 'Это сообщение.';

  @override
  String get crashDetected => 'Обнаружен сбой';

  @override
  String crashDetectedTip(Object name) {
    return 'Приложение два раза подряд не смогло завершить запуск. Чтобы разорвать цикл, профиль $name снят с выбора, а автоматическая настройка пропущена. Вы можете выбрать его снова в любой момент.';
  }

  @override
  String get launchInterrupted => 'Запуск не завершён';

  @override
  String get launchInterruptedTip =>
      'В прошлый раз приложение неожиданно завершилось во время запуска. Автоматическая настройка для этого запуска пропущена; вы можете запустить её вручную.';

  @override
  String get clearData => 'Очистить данные';

  @override
  String get textScale => 'Масштаб текста';

  @override
  String get textScalePreview => 'Так будет выглядеть текст в приложении';

  @override
  String get followSystem => 'Как в системе';

  @override
  String get internet => 'Интернет';

  @override
  String get systemApp => 'Системные приложения';

  @override
  String get noNetworkApp => 'Приложения без сети';

  @override
  String get restoreStrategy => 'Стратегия восстановления';

  @override
  String get restoreStrategyOverride => 'Перезапись';

  @override
  String get restoreStrategyCompatible => 'Совместимость';

  @override
  String get logsTest => 'Тест логов';

  @override
  String emptyTip(Object label) {
    return 'Поле «$label» не может быть пустым';
  }

  @override
  String urlTip(Object label) {
    return 'Значение «$label» должно быть URL';
  }

  @override
  String get invalidLinkTip => 'Это не ссылка на подписку';

  @override
  String numberTip(Object label) {
    return 'Значение «$label» должно быть числом';
  }

  @override
  String get interval => 'Интервал';

  @override
  String existsTip(Object label) {
    return '«$label» уже существует';
  }

  @override
  String maxLengthTip(Object label, Object max) {
    return '«$label» — не более $max символов';
  }

  @override
  String get singleImport => 'По одному';

  @override
  String get batchImport => 'Массовый импорт';

  @override
  String get batchUrlInputTip => 'По одному URL на строку';

  @override
  String get batchLinkInputTip => 'По одной ссылке на строку';

  @override
  String batchPreviewTip(Object count, Object skipped) {
    return 'Будет добавлено: $count, пропущено (уже есть): $skipped';
  }

  @override
  String lineIssueTip(Object line, Object message) {
    return 'Строка $line: $message';
  }

  @override
  String singleValueTip(Object label) {
    return '«$label» — только одно значение';
  }

  @override
  String deleteTip(Object label) {
    return 'Вы уверены, что хотите удалить «$label»?';
  }

  @override
  String deleteMultipTip(Object label) {
    return 'Вы уверены, что хотите удалить выбранные элементы ($label)?';
  }

  @override
  String nullTip(Object label) {
    return 'Пока нет: $label';
  }

  @override
  String get script => 'Скрипт';

  @override
  String get color => 'Цвет';

  @override
  String get unnamed => 'Без названия';

  @override
  String get pleaseEnterScriptName => 'Введите название скрипта';

  @override
  String get mixedPort => 'Смешанный порт';

  @override
  String get socksPort => 'Порт SOCKS';

  @override
  String get redirPort => 'Порт Redir';

  @override
  String get tproxyPort => 'Порт TProxy';

  @override
  String portTip(Object label) {
    return 'Значение «$label» должно быть от 1024 до 49151';
  }

  @override
  String get import => 'Импорт';

  @override
  String get importFile => 'Импорт из файла';

  @override
  String get importUrl => 'Импорт по URL';

  @override
  String get startFromScratch => 'С нуля';

  @override
  String details(Object label) {
    return 'Сведения: $label';
  }

  @override
  String get creationTime => 'Время создания';

  @override
  String get process => 'Процесс';

  @override
  String get host => 'Хост';

  @override
  String get destination => 'Назначение';

  @override
  String get destinationGeoIP => 'GeoIP назначения';

  @override
  String get destinationIPASN => 'ASN IP назначения';

  @override
  String get specialProxy => 'Специальный прокси';

  @override
  String get specialRules => 'Специальные правила';

  @override
  String get remoteDestination => 'Удалённое назначение';

  @override
  String get networkType => 'Тип сети';

  @override
  String get log => 'Лог';

  @override
  String get connection => 'Соединение';

  @override
  String get request => 'Запрос';

  @override
  String get connected => 'Подключено';

  @override
  String get disconnected => 'Отключено';

  @override
  String get connecting => 'Подключение…';

  @override
  String get coreStatus => 'Статус ядра';

  @override
  String get extendScript => 'Скрипт расширения';

  @override
  String get extendScriptDesc =>
      'Выполняется после JSON-переопределения: main(config) получает конфигурацию sing-box как объект и возвращает объект, который её заменит.';

  @override
  String get confirmClearAllData =>
      'Вы уверены, что хотите удалить все данные?';

  @override
  String get loading => 'Загрузка…';

  @override
  String yearsAgo(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count года назад',
      many: '$count лет назад',
      few: '$count года назад',
      one: '$count год назад',
    );
    return '$_temp0';
  }

  @override
  String monthsAgo(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count месяца назад',
      many: '$count месяцев назад',
      few: '$count месяца назад',
      one: '$count месяц назад',
    );
    return '$_temp0';
  }

  @override
  String weeksAgo(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count недели назад',
      many: '$count недель назад',
      few: '$count недели назад',
      one: '$count неделю назад',
    );
    return '$_temp0';
  }

  @override
  String daysAgo(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count дня назад',
      many: '$count дней назад',
      few: '$count дня назад',
      one: '$count день назад',
    );
    return '$_temp0';
  }

  @override
  String hoursAgo(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count часа назад',
      many: '$count часов назад',
      few: '$count часа назад',
      one: '$count час назад',
    );
    return '$_temp0';
  }

  @override
  String minutesAgo(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count минуты назад',
      many: '$count минут назад',
      few: '$count минуты назад',
      one: '$count минуту назад',
    );
    return '$_temp0';
  }

  @override
  String get justNow => 'Только что';

  @override
  String yearsAgoShort(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count г. назад',
      many: '$count л. назад',
      few: '$count г. назад',
      one: '$count г. назад',
    );
    return '$_temp0';
  }

  @override
  String monthsAgoShort(num count) {
    return '$count мес. назад';
  }

  @override
  String daysAgoShort(num count) {
    return '$count дн. назад';
  }

  @override
  String hoursAgoShort(num count) {
    return '$count ч назад';
  }

  @override
  String minutesAgoShort(num count) {
    return '$count мин назад';
  }

  @override
  String get noLongerRemind => 'Больше не напоминать';

  @override
  String get turnOn => 'Включить';

  @override
  String get turnOff => 'Выключить';

  @override
  String get vpnConfigChangeDetected =>
      'Настройки VPN изменены. Нажмите, чтобы перезапустить';

  @override
  String get restart => 'Перезапустить';

  @override
  String get speedStatistics => 'Статистика скорости';

  @override
  String get resetPageChangesTip =>
      'На этой странице есть изменения. Вы уверены, что хотите выполнить сброс?';

  @override
  String get customResources => 'Пользовательские';

  @override
  String get unknownNetworkError => 'Неизвестная сетевая ошибка';

  @override
  String get backupFromNewerVersion =>
      'Резервная копия создана более новой версией приложения. Обновите приложение перед восстановлением';

  @override
  String get networkTimeoutError =>
      'Время ожидания запроса истекло. Проверьте сеть или прокси и повторите попытку';

  @override
  String get networkHostLookupError =>
      'Не удалось определить адрес сервера. Проверьте правильность URL и работу DNS';

  @override
  String get monochromeIcon => 'Монохромный значок';

  @override
  String get networkConnectionError =>
      'Не удалось подключиться к серверу. Проверьте подключение к сети или настройки прокси';

  @override
  String get networkTlsError =>
      'Не удалось установить защищённое соединение. Сертификат сервера может быть недействителен, или соединение перехватывается';

  @override
  String get networkCancelledError => 'Запрос отменён';

  @override
  String networkAccessDeniedError(Object code) {
    return 'Сервер запретил доступ (HTTP $code). Возможно, ссылка устарела или учётные данные неверны';
  }

  @override
  String networkNotFoundError(Object code) {
    return 'По этому адресу ничего не найдено (HTTP $code). Проверьте правильность URL';
  }

  @override
  String get networkRateLimitedError =>
      'Слишком много запросов (HTTP 429). Подождите немного и повторите попытку';

  @override
  String networkServerError(Object code) {
    return 'На сервере произошла ошибка (HTTP $code). Повторите попытку позже';
  }

  @override
  String networkBadResponseError(Object code) {
    return 'Сервер отклонил запрос (HTTP $code)';
  }

  @override
  String networkRequestFailed(Object detail) {
    return 'Сетевой запрос не выполнен: $detail';
  }

  @override
  String get invalidBackupFile => 'Недопустимый файл резервной копии';

  @override
  String backupTooManyFiles(Object count) {
    return 'Резервная копия превышает лимит в $count файлов';
  }

  @override
  String backupTooLarge(Object size) {
    return 'Размер распакованной резервной копии превышает лимит $size МБ';
  }

  @override
  String get pruneCache => 'Очистить кэш';

  @override
  String get backupAndRestore => 'Резервное копирование и восстановление';

  @override
  String get restore => 'Восстановить';

  @override
  String get restoreSuccess => 'Восстановление выполнено';

  @override
  String get restoreOnlyConfig => 'Восстановить только профили';

  @override
  String get restoreAllData => 'Восстановить все данные';

  @override
  String get addProfile => 'Добавить профиль';

  @override
  String get delayTest => 'Тест задержки';

  @override
  String get confirmExitWindow =>
      'Вы уверены, что хотите закрыть текущее окно?';

  @override
  String get optional => 'Необязательно';

  @override
  String get expectedStatus => 'Ожидаемый статус';

  @override
  String get strategy => 'Стратегия';

  @override
  String get helperCorruptTip =>
      'Служба Helper недоступна, поэтому TUN-режим включить нельзя. Переустановите MewBox.';

  @override
  String get helperInsecureDirTip =>
      'Каталог, в который копируется Helper (MewBoxHelperService в Program Files), доступен для изменения другим учётным записям, поэтому службу Helper нельзя зарегистрировать. Проверьте права доступа к этому каталогу и повторите попытку.';

  @override
  String get tunAuthorizationFailed =>
      'Не удалось авторизовать TUN, в этом запуске он не используется.';

  @override
  String get sudoPasswordTitle => 'Введите пароль для sudo';

  @override
  String coreBlockedByPolicyTip(Object code) {
    return 'Windows отказалась запускать sing-box.exe (ошибка $code). Политики контроля приложений, такие как Smart App Control или AppLocker, блокируют неподписанные программы; разрешите MewBox в этой политике или отключите её и повторите попытку.';
  }

  @override
  String get coreBlockedBySmartAppControlTip =>
      'Smart App Control в Windows заблокировал неподписанный sing-box.exe. Откройте Безопасность Windows → Управление приложениями и браузером → Параметры Smart App Control, выберите «Выкл.» и снова запустите MewBox. Повторно включить Smart App Control без переустановки Windows нельзя.';

  @override
  String get basicInfo => 'Основная информация';

  @override
  String get iconUrl => 'URL значка';

  @override
  String get iconRecords => 'История значков';

  @override
  String get custom => 'Вручную';

  @override
  String get timeout => 'Тайм-аут';

  @override
  String get delayFailed => 'Сбой';

  @override
  String get invalidHostContent => 'Введите домен или IP-адрес';

  @override
  String get locationPermissionRequired => 'Требуется разрешение на геолокацию';

  @override
  String locationPermissionGuide(Object appName) {
    return '1. Откройте Системные настройки > Конфиденциальность и безопасность\n2. Выберите Службы геолокации\n3. Найдите и отметьте $appName в списке\n\nПосле настройки вернитесь в приложение и продолжайте работу. Спасибо за сотрудничество.';
  }

  @override
  String get prerequisites => 'Предварительные условия';

  @override
  String get ignoreBatteryOptimization => 'Игнорировать оптимизацию батареи';

  @override
  String get locationPermission => 'Разрешение на геолокацию';

  @override
  String get locationPermissionDesc =>
      'По требованию системы для получения имени сети Wi-Fi необходимо разрешение на геолокацию. На Android выберите «Разрешить всегда», иначе имя сети Wi-Fi нельзя получить, пока приложение в фоне.';

  @override
  String get excludeSsids => 'Исключённые SSID';

  @override
  String get excludeSsidsDesc =>
      'При подключении к Wi-Fi с исключённым SSID состояние работы приложения переключается автоматически.';

  @override
  String get ssidsEmpty => 'Список SSID пуст';

  @override
  String get onDemand => 'По условию';

  @override
  String get locationPermissionDeniedMessage =>
      'Разрешение на геолокацию отклонено, поэтому невозможно получить имя текущей сети Wi-Fi. Включите разрешение на геолокацию вручную в системных настройках.';

  @override
  String get addSsid => 'Добавить SSID';

  @override
  String get editSsid => 'Изменить SSID';

  @override
  String get authorized => 'Разрешено';

  @override
  String get tapToAuthorize => 'Нажмите, чтобы разрешить';

  @override
  String get suspended => 'Приостановлено…';

  @override
  String get resourceUpdateInterval => 'Интервал автообновления';

  @override
  String get resourceUpdateIntervalTip =>
      'Интервал автообновления должен быть больше 0';

  @override
  String get hours => 'часов';

  @override
  String get minutes => 'минут';

  @override
  String get changelogBreaking => 'Важные изменения';

  @override
  String get changelogFeatures => 'Новые функции';

  @override
  String get changelogFixes => 'Исправления';

  @override
  String get changelogPerformance => 'Производительность';

  @override
  String get changelogReverts => 'Откаты';

  @override
  String get close => 'Закрыть';

  @override
  String get back => 'Назад';

  @override
  String get minimize => 'Свернуть';

  @override
  String get maximize => 'Развернуть';

  @override
  String get unmaximize => 'Свернуть в окно';

  @override
  String get pinWindow => 'Закрепить поверх всех окон';

  @override
  String get unpinWindow => 'Открепить окно';

  @override
  String get exitFullScreen => 'Выйти из полноэкранного режима';

  @override
  String get torch => 'Фонарик';

  @override
  String get pickFromAlbum => 'Выбрать из галереи';

  @override
  String get scrollToSelected => 'Прокрутить к выбранному';

  @override
  String viewAllInApp(Object count) {
    return 'Показать все в приложении (всего $count)';
  }

  @override
  String get showMore => 'Развернуть';

  @override
  String get showLess => 'Свернуть';

  @override
  String get previousMatch => 'Предыдущее совпадение';

  @override
  String get nextMatch => 'Следующее совпадение';

  @override
  String get clearSearch => 'Очистить поиск';

  @override
  String get noSearchResults => 'Ничего не найдено';

  @override
  String get noActiveConnections => 'Нет активных соединений';

  @override
  String get noFailedConnections => 'Нет соединений со сбоем';

  @override
  String get showPassword => 'Показать пароль';

  @override
  String get hidePassword => 'Скрыть пароль';

  @override
  String get authorize => 'Разрешить';

  @override
  String get installedAppsPermissionRequired =>
      'Требуется разрешение на список приложений';

  @override
  String get installedAppsPermissionDesc =>
      'Эта система не выдаёт список установленных приложений без разрешения. Предоставьте его, чтобы настроить прокси для отдельных приложений.';

  @override
  String get installedAppsPermissionDeniedMessage =>
      'Разрешение на список приложений отклонено, поэтому установленные приложения недоступны. Предоставьте его вручную в системных настройках.';

  @override
  String get outboundIp => 'Исходящий IP';

  @override
  String get ipAddress => 'IP-адрес';

  @override
  String get ipQualityGood => 'Хороший';

  @override
  String get ipQualityNormal => 'Обычный';

  @override
  String get ipQualityRisky => 'Рискованный';

  @override
  String get ipType => 'Тип';

  @override
  String get ipTypeResidential => 'Домашний';

  @override
  String get ipTypeMobile => 'Мобильная сеть';

  @override
  String get ipTypeBusiness => 'Бизнес';

  @override
  String get ipTypeHosting => 'Дата-центр';

  @override
  String get ipFlagProxy => 'Прокси';

  @override
  String get ipFlagVpn => 'VPN';

  @override
  String get ipFlagTor => 'Tor';

  @override
  String get ipFlagAbuser => 'Злоупотребления';

  @override
  String get ipOrganization => 'Организация';

  @override
  String get ipAsn => 'ASN';

  @override
  String get ipQualitySources => 'Источники';

  @override
  String get ipQualityFailed => 'Не удалось определить тип IP';

  @override
  String get ipQualityRetry => 'Проверить снова';

  @override
  String get ipSourceNoType => 'Тип не определён';

  @override
  String get ipSourceRateLimited => 'Лимит запросов';

  @override
  String get ipSourceIpMismatch => 'Другой исходящий IP';

  @override
  String get ipScore => 'Чистота';

  @override
  String get ipScoreBreakdown => 'Расчёт оценки';

  @override
  String get ipScoreClear => 'Нет записей';

  @override
  String ipScoreHits(Object hits, Object total) {
    return 'Источники: $hits/$total';
  }

  @override
  String get ipScoreUnavailable => 'Нет оценки';

  @override
  String get ipScoreNoDeductions => 'Без вычетов';

  @override
  String get hideIp => 'Скрыть IP';

  @override
  String get editorUnavailable => 'Редактор недоступен';

  @override
  String get replace => 'Заменить';

  @override
  String get replaceAll => 'Заменить все';

  @override
  String get cameraPermissionRequired => 'Требуется доступ к камере';

  @override
  String get cameraPermissionDesc =>
      'Разрешите доступ к камере в системных настройках, чтобы сканировать QR-коды, или выберите изображение QR-кода из галереи.';

  @override
  String get cameraUnavailable => 'Камера недоступна';

  @override
  String get retry => 'Повторить';

  @override
  String get invalidProfileQrcode =>
      'Этот QR-код не содержит ссылку на профиль';

  @override
  String get answers => 'Ответы';

  @override
  String get error => 'Ошибка';

  @override
  String get cache => 'Кэш';

  @override
  String get no => 'Нет';

  @override
  String get emptyFallback => 'Резерв для пустой группы';

  @override
  String get nodes => 'Узлы';

  @override
  String get fontSize => 'Размер';

  @override
  String get large => 'Крупный';

  @override
  String get extraLarge => 'Очень крупный';

  @override
  String get switchProfile => 'Сменить профиль';

  @override
  String get lastUpdated => 'Последнее обновление';

  @override
  String get filters => 'Фильтры';

  @override
  String get label => 'Метка';

  @override
  String get regex => 'Регулярное выражение';

  @override
  String get matchCase => 'Учитывать регистр';

  @override
  String get iconSets => 'Наборы значков';

  @override
  String get invalidIconSet => 'Это не набор значков';

  @override
  String get recommendedIcons => 'Рекомендуемые';

  @override
  String get localImage => 'Локальное изображение';

  @override
  String get iconSetsEmptyTip =>
      'Наборов значков пока нет. Добавьте их в разделе «Ресурсы пользовательских профилей → Наборы значков»';

  @override
  String get outbound => 'Исходящие';

  @override
  String get initFailed => 'Не удалось запустить';

  @override
  String get initFailedTip =>
      'При запуске MewBox произошла ошибка, и работа не может быть продолжена. Скопируйте подробности, чтобы сообщить о проблеме. Если ошибка повторяется, очистка данных обычно позволяет снова запустить приложение.';

  @override
  String get errorDetails => 'Подробности ошибки';

  @override
  String get stackTrace => 'Трассировка стека';

  @override
  String get clearDataAndExitTip =>
      'Все профили, настройки и локальные данные будут удалены, после чего приложение закроется. Откройте его снова, чтобы начать заново.';

  @override
  String clearDataFailed(Object detail) {
    return 'Не удалось очистить данные: $detail';
  }

  @override
  String itemsCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count элемента',
      many: '$count элементов',
      few: '$count элемента',
      one: '$count элемент',
    );
    return '$_temp0';
  }

  @override
  String get skipCertVerify => 'Пропускать проверку сертификата';

  @override
  String failedItem(Object label, Object message) {
    return '$label: $message';
  }

  @override
  String failedCount(Object count) {
    return 'Ошибок: $count. Нажмите, чтобы посмотреть';
  }

  @override
  String get peers => 'Пиры';

  @override
  String get hostname => 'Имя хоста';

  @override
  String get protocol => 'Протокол';

  @override
  String get plugin => 'Плагин';

  @override
  String get privateKey => 'Закрытый ключ';

  @override
  String get token => 'Токен';

  @override
  String get padding => 'Заполнение';

  @override
  String get required => 'Обязательно';

  @override
  String get currentOutboundDesc => 'Содержит кнопку запуска, удалить нельзя';

  @override
  String get running => 'Работает';

  @override
  String get notRunning => 'Не запущено';

  @override
  String trafficPeak(Object value) {
    return 'Пик $value';
  }

  @override
  String trafficTotal(Object value) {
    return 'Всего $value';
  }

  @override
  String get ipQuality => 'Качество';

  @override
  String get ipTypeResidentialShort => 'Дом';

  @override
  String get ipTypeMobileShort => 'Моб.';

  @override
  String get ipTypeBusinessShort => 'Офис';

  @override
  String get ipTypeHostingShort => 'ЦОД';

  @override
  String get ipQualityGoodShort => 'Хорошо';

  @override
  String get ipQualityNormalShort => 'Норма';

  @override
  String get ipQualityRiskyShort => 'Риск';

  @override
  String get ipTypeUnknown => 'Тип неизвестен';

  @override
  String get tapIconToRetry => 'Нажмите на значок, чтобы повторить';

  @override
  String get networkTakeover => 'Перехват трафика';

  @override
  String portValue(Object port) {
    return 'Порт $port';
  }

  @override
  String serviceAbnormalCount(num count) {
    return 'Проблем: $count';
  }

  @override
  String get serviceAllAvailable => 'Все доступны';

  @override
  String get serviceShownOnDashboard => 'Показан на панели';

  @override
  String groupTimeoutCount(Object count) {
    return 'Тайм-аут: $count';
  }

  @override
  String get groupCountUnit => 'групп';

  @override
  String groupCount(num count) {
    return 'Групп: $count';
  }

  @override
  String get proxyGroupsAfterStart =>
      'Группы появятся здесь после запуска ядра';

  @override
  String get usedShort => 'использовано';

  @override
  String profileUpdatedAt(Object time) {
    return 'Обновлено $time';
  }

  @override
  String profileExpiresIn(Object date, num days) {
    return 'Истекает $date, осталось дней: $days';
  }

  @override
  String profileDaysLeft(num days) {
    return 'Осталось дней: $days';
  }

  @override
  String get target => 'Цель';

  @override
  String get outboundExit => 'Выход';

  @override
  String get duration => 'Длительность';

  @override
  String get traffic => 'Трафик';

  @override
  String get result => 'Результат';

  @override
  String get elapsed => 'Время';

  @override
  String get connectionStats => 'Статистика подключений';

  @override
  String get connectionStatsDesc => 'Подключения, запросы и DNS-запросы';

  @override
  String get memoryInfoDesc => 'Память приложения и ядра';

  @override
  String get done => 'Готово';

  @override
  String get dashboardAddableSection => 'Можно добавить';

  @override
  String get statusCardSettings => 'Настройки карточки статуса';

  @override
  String get statusExitAddress => 'Проверка выходного IP';

  @override
  String get statusExitAddressDesc =>
      'Если выключено, карточка показывает время работы, профиль и режим исходящего трафика';

  @override
  String get statusStyleClassic => 'Классический';

  @override
  String get statusStyleBloom => 'Цветение';

  @override
  String dashboardReplaceCard(Object name) {
    return 'Заменить «$name»';
  }

  @override
  String get clearDnsCache => 'Очистить кэш DNS';

  @override
  String get dnsCacheCleared => 'Кэш DNS очищен';

  @override
  String get clearDnsCacheFailed => 'Не удалось очистить кэш DNS';

  @override
  String get select => 'Выбрать';

  @override
  String get method => 'Метод';

  @override
  String get response => 'Ответ';

  @override
  String get overview => 'Обзор';

  @override
  String get viewAll => 'Показать всё';

  @override
  String get closeConnection => 'Закрыть соединение';

  @override
  String get copyHost => 'Копировать хост';

  @override
  String get copyDestination => 'Копировать адрес назначения';

  @override
  String get openSettings => 'Открыть настройки';

  @override
  String get arguments => 'Аргументы';

  @override
  String get downloadingUpdate => 'Загрузка обновления';

  @override
  String get updateFailed => 'Не удалось обновить';

  @override
  String get updateDownloadTest => 'Тест загрузки обновления';

  @override
  String get liveStatusTest => 'Тест карточек текущего состояния';

  @override
  String get updateDownloadStarted =>
      'Загрузка обновления началась. Следите за ходом на главной странице.';

  @override
  String get updateReady => 'Обновление готово';

  @override
  String get updateReadyTip =>
      'Обновление загружено. Нажмите, чтобы установить.';

  @override
  String get stopUpdateDownloadTip => 'Остановить загрузку обновления?';

  @override
  String get forceRestartCoreAsk => 'Принудительно перезапустить ядро?';

  @override
  String get forceRestartCoreAskDesc => 'Текущие соединения будут разорваны';

  @override
  String get stopUpdateDownloadDesc => 'Уже загруженная часть будет удалена';

  @override
  String get stopDownload => 'Стоп';

  @override
  String get updateInstallFailed =>
      'Не удалось установить обновление. Его можно скачать на странице релиза.';

  @override
  String get updateNotVerified =>
      'Не удалось проверить загруженное обновление.';

  @override
  String get updateRestartTip =>
      'MewBox закроется для установки обновления и снова откроется после завершения.';

  @override
  String get updateDownloadFailed => 'Не удалось загрузить обновление.';

  @override
  String get updateFileMissing =>
      'В релизе нет файла обновления. Скачайте его вручную со страницы релиза.';

  @override
  String get liveStatus => 'Текущее состояние';

  @override
  String get coreDisconnected => 'Соединение с ядром потеряно';

  @override
  String get serviceStillRunning =>
      'Служба продолжает работать. Можно снова подключиться к ядру.';

  @override
  String get coreStopped => 'Ядро остановлено';

  @override
  String get coreStoppedDesc => 'Приложение потеряло связь с ядром';

  @override
  String coreStoppedWithReason(Object reason) {
    return 'Приложение потеряло связь с ядром: $reason';
  }

  @override
  String get coreUnavailableTip =>
      'Ядро не запущено. Повторите попытку после его запуска.';

  @override
  String get coreUnsupportedTip =>
      'Ядро sing-box не поддерживает это действие.';

  @override
  String get modeUnavailableTip =>
      'В текущем профиле нет правил для этого режима.';

  @override
  String mixedPortReset(Object value, Object port) {
    return 'Смешанный порт не может быть $value, он возвращён к $port';
  }

  @override
  String get restartCore => 'Перезапустить ядро';

  @override
  String get installUpdate => 'Установить обновление';

  @override
  String liveStatusPosition(Object index, Object count) {
    return '$index из $count';
  }

  @override
  String get coreStarting => 'Запуск ядра';

  @override
  String get coreStartingDesc => 'Подключение к ядру';

  @override
  String get coreRunning => 'Ядро работает';

  @override
  String get coreRunningDesc => 'Приложение подключено к ядру';

  @override
  String get forceRestartCore => 'Принудительный перезапуск';

  @override
  String get configWarnings => 'Предупреждения конфигурации';

  @override
  String configWarningsCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count предупреждений при загрузке конфигурации',
      few: '$count предупреждения при загрузке конфигурации',
      one: '$count предупреждение при загрузке конфигурации',
    );
    return '$_temp0';
  }

  @override
  String configWarningNodes(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count узлов',
      few: '$count узла',
      one: '$count узел',
    );
    return '$_temp0';
  }

  @override
  String configWarningPlaces(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count мест',
      few: '$count места',
      one: '$count место',
    );
    return '$_temp0';
  }

  @override
  String get httpPort => 'HTTP-порт';

  @override
  String get dnsServer => 'DNS-сервер';

  @override
  String get serviceFaults => 'Службы не запущены';

  @override
  String serviceFaultsCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count служб не запустилось',
      few: '$count службы не запустились',
      one: '$count служба не запустилась',
    );
    return '$_temp0';
  }

  @override
  String get faultAddressInUse => 'Адрес уже используется.';

  @override
  String get faultAddressNotAvailable => 'Этого адреса нет на устройстве.';

  @override
  String get faultPermissionDenied => 'Нет разрешения.';

  @override
  String get tunStartFailed =>
      'Не удалось запустить TUN, в этом запуске попыток больше не будет.';

  @override
  String get vpnPermissionNotGranted =>
      'Разрешение на VPN не выдано, поэтому VPN не запущен. Постоянная VPN, заданная для другого приложения, тоже мешает запуску.';

  @override
  String get vpnServiceStartFailed => 'Не удалось запустить службу VPN.';

  @override
  String vpnServiceStartFailedReason(Object reason) {
    return 'Не удалось запустить службу VPN: $reason';
  }

  @override
  String get statusCode => 'Код ответа';

  @override
  String get meshNetworks => 'Mesh-сеть';

  @override
  String get tailnetSettings => 'Настройки Tailscale';

  @override
  String get tailnetViewStatus => 'Показать состояние Tailscale';

  @override
  String get tailnetThisDevice => 'Это устройство';

  @override
  String get tailnetEnableHint =>
      'Включите Tailscale для подключения к устройствам вашей сети.';

  @override
  String get tailnetWaiting => 'Ожидание запуска службы';

  @override
  String get tailnetLoginFailed => 'Не удалось войти';

  @override
  String get tailnetStartHint =>
      'Tailscale подключится автоматически после запуска службы MewBox.';

  @override
  String get tailnetRetryHint =>
      'При повторной попытке приложение проверит состояние Tailscale без переподключения.';

  @override
  String get tailnetFailureHint =>
      'Проверьте подключение к сети и адрес сервера управления.';

  @override
  String get tailnetWatchFailed => 'Не удалось получить состояние сети';

  @override
  String get tailnetEmpty => 'Других устройств нет';

  @override
  String get tailnetPeerGone => 'Устройство больше недоступно.';

  @override
  String get tailnetCurrentExit => 'Текущий выход';

  @override
  String get tailnetExitOption => 'Доступен для выхода';

  @override
  String tailnetRouteCount(Object count) {
    return 'Маршруты подсетей ($count)';
  }

  @override
  String get tailnetNoExit => 'Не использовать';

  @override
  String get tailnetUnavailable => 'Недоступен';

  @override
  String get tailnetNoCandidates => 'Нет доступных устройств';

  @override
  String tailnetSwitching(Object name) {
    return 'Переключение на $name…';
  }

  @override
  String get tailnetSend => 'Отправлено';

  @override
  String get tailnetReceive => 'Получено';

  @override
  String get tailnetOff => 'Выключено';

  @override
  String get tailnetIdle => 'Подключится после запуска';

  @override
  String get needsSignIn => 'Нужен вход';

  @override
  String get needsApproval => 'Ожидает одобрения';

  @override
  String get tailnetFailed => 'Ошибка';

  @override
  String get signIn => 'Войти';

  @override
  String get exitNode => 'Выходной узел';

  @override
  String get meshDevices => 'Устройства';

  @override
  String onlineOfTotal(Object online, Object total) {
    return '$online/$total в сети';
  }

  @override
  String get meshExitNodeNote =>
      'Выходной узел используется только для трафика, который правила или группы направляют в TAILSCALE.';

  @override
  String get deviceName => 'Имя устройства';

  @override
  String get controlServer => 'Сервер управления';

  @override
  String get signOut => 'Выйти';

  @override
  String get signOutTailscaleTip =>
      'Устройство покинет tailnet до следующего входа.';

  @override
  String onlineDevices(Object count) {
    return 'В сети $count';
  }

  @override
  String offlineDevices(Object count) {
    return 'Не в сети $count';
  }

  @override
  String lastSeenAt(Object time) {
    return 'Был в сети $time';
  }

  @override
  String get subnetRoutes => 'Маршруты подсетей';

  @override
  String get keyExpiry => 'Срок действия ключа';

  @override
  String get ping => 'Ping';

  @override
  String pingRelayed(Object via) {
    return 'Через ретранслятор $via';
  }

  @override
  String pingViaPeer(Object via) {
    return 'Через узел $via';
  }

  @override
  String get tailnetConnectedTitle => 'Tailscale подключён';

  @override
  String get tailnetConnectingTitle => 'Подключение к Tailscale';

  @override
  String get tailnetConnectingDesc =>
      'Получение сведений о сети от сервера управления.';

  @override
  String get tailnetSignInTitle => 'Нужен вход в Tailscale';

  @override
  String get tailnetSignInDesc =>
      'Подключение начнётся после входа в браузере.';

  @override
  String get tailnetSignInPending => 'Получение ссылки для входа…';

  @override
  String get tailnetApprovalTitle => 'Ожидается одобрение администратора';

  @override
  String get tailnetApprovalDesc =>
      'Вход выполнен. Подключение после одобрения устройства.';

  @override
  String get tailnetFailedTitle => 'Не удалось подключить Tailscale';

  @override
  String get notSignedIn => 'Вход не выполнен';

  @override
  String thisDeviceAddress(Object address) {
    return 'Это устройство $address';
  }

  @override
  String exitNodeNamed(Object name) {
    return 'Выходной узел: $name';
  }

  @override
  String get shareLinkUnsupportedTip =>
      'Ссылки для обмена не поддерживаются. Используйте нативную конфигурацию sing-box в формате JSON.';

  @override
  String profileNotJsonTip(Object detail) {
    return 'Профиль не является корректным JSON sing-box: $detail';
  }

  @override
  String get profileNotObjectTip =>
      'Верхний уровень конфигурации sing-box должен быть объектом JSON.';

  @override
  String get clashProfileUnsupportedTip =>
      'Конфигурации Clash не поддерживаются. Используйте нативную конфигурацию sing-box в формате JSON.';

  @override
  String get profileNotUtf8Tip => 'Профиль не является текстом в UTF-8.';

  @override
  String overrideNotJsonTip(Object detail) {
    return 'Перезапись не является корректным JSON: $detail';
  }

  @override
  String get overrideNotObjectTip =>
      'Верхний уровень перезаписи должен быть объектом JSON.';

  @override
  String get inboundsNotListTip => 'inbounds должен быть массивом.';

  @override
  String get configCheckFailed => 'Проверка конфигурации не пройдена.';

  @override
  String configCheckFailedTip(Object detail) {
    return 'Проверка конфигурации не пройдена: $detail';
  }

  @override
  String scriptFailedTip(Object detail) {
    return 'Ошибка выполнения скрипта: $detail';
  }

  @override
  String get scriptNotObjectTip =>
      'main(config) скрипта должна возвращать объект JSON.';

  @override
  String scriptNotJsonTip(Object detail) {
    return 'Скрипт вернул некорректный JSON: $detail';
  }

  @override
  String get scriptMissingTip =>
      'Скрипт, выбранный для этого профиля, больше не существует. Выберите другой.';

  @override
  String get coreStartTimeoutTip =>
      'sing-box не запустился вовремя: Clash API не отвечает.';

  @override
  String singBoxExitedTip(Object code) {
    return 'sing-box неожиданно завершился (код выхода $code)';
  }

  @override
  String get singBoxStopFailedTip => 'Не удалось остановить sing-box';

  @override
  String get singBoxHelperExitedTip =>
      'sing-box, запущенный через Helper, неожиданно завершился';

  @override
  String get singBoxNoReleaseTip =>
      'Для этой платформы нет официального выпуска sing-box';

  @override
  String get singBoxChecksumTip =>
      'Загруженный sing-box не прошёл проверку SHA-256';

  @override
  String singBoxWrongVersionTip(Object installed, Object version) {
    return 'Установлен sing-box $installed, но ожидался $version';
  }

  @override
  String get singBoxNoBinaryTip =>
      'В архиве выпуска sing-box нет исполняемого файла sing-box';

  @override
  String singBoxDownloadFailedTip(Object detail) {
    return 'Не удалось загрузить sing-box: $detail';
  }

  @override
  String get singBoxMissingTip => 'Эта сборка не содержит ядро sing-box';

  @override
  String get tailscalePingTimeoutTip => 'Время ожидания Tailscale ping истекло';

  @override
  String get tailscalePingFailedTip => 'Tailscale ping не удался';

  @override
  String get vpnService => 'Служба VPN';

  @override
  String get allowBypass => 'Разрешить обход VPN';

  @override
  String get vpnHttpProxy => 'Системный HTTP-прокси';

  @override
  String get dynamicNotification => 'Динамическое уведомление';

  @override
  String get managedPerAppProxy => 'Исключить китайские приложения';

  @override
  String managedPerAppProxyCount(Object count) {
    return 'Исключить китайские приложения (исключено: $count)';
  }

  @override
  String get addToggleShortcut => 'Добавить ярлык на главный экран';

  @override
  String get shortcutUnsupported => 'Этот лаунчер не может закреплять ярлыки';

  @override
  String get memoryProtection => 'Защита памяти';

  @override
  String get oomKillerEnabled => 'Включить защиту памяти';

  @override
  String get oomKillerDisabled => 'Отключить OOM killer ядра';

  @override
  String get memoryLimit => 'Предел памяти';

  @override
  String get memoryLimitRangeTip =>
      'Предел памяти должен быть от 10 до 4096 МиБ';

  @override
  String get restartVpnToApply =>
      'Перезапустите VPN, чтобы применить изменение';

  @override
  String importProfileFileTip(Object name) {
    return 'Добавить профиль из $name?';
  }

  @override
  String get unsupportedProfileFile =>
      'В этом файле нет профиля sing-box, который MewBox может импортировать';
  String get extend => 'Расширение';

  @override
  String get extendAdditions => 'Добавления';

  @override
  String get extendAdditionsDesc =>
      'Добавляются после скрипта. Правила маршрутизации и DNS идут перед правилами профиля; остальные записи добавляются после записей профиля и заменяют запись с тем же тегом.';

  @override
  String get extendOutbounds => 'Исходящие';

  @override
  String get extendEndpoints => 'Конечные точки';

  @override
  String get extendRouteRules => 'Правила маршрутизации';

  @override
  String get extendDnsServers => 'DNS-серверы';

  @override
  String get extendDnsRules => 'Правила DNS';

  @override
  String get jsonOverride => 'Перезапись JSON';

  @override
  String get jsonOverrideDesc =>
      'Накладывается на профиль до скрипта: объекты объединяются по ключам, остальные значения, включая массивы, заменяются, а null удаляет ключ.';

  @override
  String get goToConfigureScript => 'Перейти к настройке скриптов';

  @override
  String extendNotJsonTip(Object detail) {
    return 'Расширение не является корректным JSON: $detail';
  }

  @override
  String get extendNotObjectTip =>
      'Верхний уровень расширения должен быть объектом JSON.';

  @override
  String extendNotListTip(Object section) {
    return '$section должен быть массивом объектов JSON.';
  }

  @override
  String get tailnetStopTip =>
      'Активное подключение Tailscale завершится. Устройство не будет подключаться автоматически.';

  @override
  String get tailnetJoinAgain =>
      'Tailscale начнёт подключение заново. Может потребоваться повторный вход или одобрение.';

  @override
  String get tailnetReconnectTip =>
      'Tailscale отключится и подключится заново.';

  @override
  String get tailnetMayInterrupt =>
      'Текущее подключение Tailscale может прерваться.';

  @override
  String get tailnetSignInAgain => 'Может потребоваться повторный вход.';

  @override
  String get tailnetTurnOff => 'Выключить Tailscale?';

  @override
  String get tailnetChange => 'Изменить настройки Tailscale?';

  @override
  String get tailnetReconnect => 'Изменить и переподключиться';

  @override
  String get enableTailscale => 'Включить Tailscale';

  @override
  String get meshTunOffNote =>
      'Без TUN эта сеть доступна только приложениям, использующим прокси.';

  @override
  String get ephemeralDevice => 'Временное устройство';

  @override
  String get tailnetRouting => 'Маршрутизация';

  @override
  String get acceptSubnetRoutes => 'Принимать маршруты подсетей';

  @override
  String get exitNodeLanAccess => 'Доступ к локальной сети при выходном узле';

  @override
  String get tailnetProxy => 'Вышестоящий прокси';

  @override
  String get tailnetProxyNoProfile => 'Выберите профиль для настройки прокси.';

  @override
  String tailnetProxyNote(Object name) {
    return 'Tailscale использует этот прокси для собственных подключений. Настройка действует только для профиля «$name». У каждого профиля своя настройка.';
  }

  @override
  String get optionalUsesOfficialControl => 'Необязательно: иначе Tailscale';

  @override
  String optionalUsesNamed(Object name) {
    return 'Необязательно: иначе $name';
  }

  @override
  String get tailnetOfficial => 'Tailscale';

  @override
  String get signOutAuthKeyTip =>
      'Текущий узел на этом устройстве больше не будет автоматически использовать этот ключ авторизации.';

  @override
  String get authKey => 'Ключ авторизации';

  @override
  String get tailnetBrowser => 'Вход через браузер';

  @override
  String tailnetSavedExit(Object name) {
    return 'Сохранённый выход — $name';
  }

  @override
  String get clearText => 'Очистить';

  @override
  String get tailnetProfileOwned =>
      'В текущем профиле есть своя конечная точка Tailscale, и она работает по настройкам профиля. Эти настройки действуют только для профилей без неё.';

  @override
  String get advertiseRoutes => 'Анонсируемые маршруты';

  @override
  String get advertiseRoutesNote =>
      'Анонсируемые подсети становятся доступны в tailnet через это устройство после одобрения в консоли администратора.';

  @override
  String get invalidCidr => 'Введите CIDR, например 192.168.1.0/24';

  @override
  String get tailnetQrTip =>
      'Отсканируйте на устройстве, где вы уже вошли, чтобы войти на этом.';
  String get addedRules => 'Добавленные правила';

  @override
  String get globalAdvancedSwitch => 'Применять ко всем профилям';

  @override
  String get globalAdvancedDesc =>
      'Добавляется ко всем профилям после их скрипта и перед собственным расширением профиля, которое важнее при совпадении тега. Пока выключено, ничего не добавляется.';

  @override
  String get dnsNameservers => 'DNS-серверы';

  @override
  String get dnsNameserversDesc =>
      'Через запятую: 223.5.5.5, tcp://, tls://, quic://, https://…/dns-query, h3://, dhcp://auto или local. Первый становится итоговым сервером; заданный доменом разрешается через загрузочный сервер.';

  @override
  String get dnsBootstrap => 'Загрузочный сервер';

  @override
  String get dnsBootstrapIpTip =>
      'Загрузочный сервер должен быть IP-адресом или local';

  @override
  String get dnsStrategy => 'Стратегия доменов';

  @override
  String get dnsDisableCache => 'Отключить кэш';

  @override
  String get dnsDisableExpire => 'Отключить истечение кэша';

  @override
  String get dnsIndependentCache => 'Независимый кэш';

  @override
  String get dnsOptimistic => 'Оптимистичный кэш';

  @override
  String get dnsReverseMapping => 'Обратное сопоставление';

  @override
  String get dnsCacheCapacity => 'Ёмкость кэша';

  @override
  String get dnsClientSubnet => 'Подсеть клиента';

  @override
  String get dnsOptionsDesc =>
      'По умолчанию сохраняется значение профиля. Независимый кэш устарел в sing-box 1.14, а оптимистичный кэш несовместим с отключением кэша или его истечения.';

  @override
  String get fakeIpInet4Range => 'Диапазон IPv4';

  @override
  String get fakeIpInet6Range => 'Диапазон IPv6';

  @override
  String get fakeIpFilter => 'Исключённые домены';

  @override
  String get fakeIpDesc =>
      'Запросы A и AAAA получают поддельный адрес из диапазона, кроме доменов с исключённым суффиксом. Профилю по-прежнему нужны анализ входящих и перехват DNS.';

  @override
  String get editAsJson => 'Изменить как JSON';

  @override
  String get addedRulesDesc =>
      'Идут перед собственными правилами маршрутизации профиля. Правило, указывающее исходящий или набор правил, которого нет в профиле, для него пропускается.';

  @override
  String get matchType => 'Тип совпадения';

  @override
  String get joinSelectors => 'Добавлять в группы выбора';

  @override
  String get customProxiesDesc =>
      'Исходящие и конечные точки sing-box, добавляемые ко всем профилям вместо одноимённых по тегу. Добавленные в группы выбора, их можно выбрать в каждой группе.';

  @override
  String get ruleSetFormat => 'Формат';

  @override
  String get ruleSetPath => 'Путь к файлу';

  @override
  String get downloadDetour => 'Загружать через';

  @override
  String get tag => 'Тег';

  @override
  String get entryType => 'Тип';

  @override
  String get ruleSetsDesc =>
      'Добавляется ко всем профилям вместо одноимённого по тегу. Указывайте тег в добавленных правилах или правилах DNS; удалённый набор sing-box загружает сам.';

  @override
  String get tunDnsHijack => 'Перехват DNS в TUN';

  @override
  String get tunDnsHijackDesc =>
      'При включённом TUN DNS-запросы на порт 53 обрабатывает DNS sing-box. Профиль со своим правилом hijack-dns не изменяется.';

  @override
  String get ruleSetImportDesc =>
      'Импорт копирует файл в каталог данных приложения и ссылается на него по пути внутри каталога, который может прочитать TUN с повышенными правами.';

  @override
  String get ruleSetOutsideTip =>
      'Локальный набор правил вне каталога данных приложения может быть недоступен для TUN с повышенными правами, особенно под защитой конфиденциальности macOS. Импортируйте его снова, чтобы скопировать.';

  @override
  String elevatedInsecureFeatureTip(Object feature) {
    return '$feature считается небезопасным, когда sing-box работает с повышенными правами, поэтому он не запущен.';
  }

  @override
  String elevatedExternalPathTip(Object path) {
    return 'Доступ к $path (за пределами рабочего каталога sing-box) считается небезопасным, когда sing-box работает с повышенными правами, поэтому он не запущен. Переместите файл в рабочий каталог.';
  }
}
