import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ru.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'gen/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
      : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('ru')
  ];

  /// No description provided for @settings.
  ///
  /// In ru, this message translates to:
  /// **'Настройки'**
  String get settings;

  /// No description provided for @submit.
  ///
  /// In ru, this message translates to:
  /// **'Войти'**
  String get submit;

  /// No description provided for @enter_wallet.
  ///
  /// In ru, this message translates to:
  /// **'Введите ваш Kr_wallet'**
  String get enter_wallet;

  /// No description provided for @total_paid.
  ///
  /// In ru, this message translates to:
  /// **'Выплачено'**
  String get total_paid;

  /// No description provided for @estimated_daily.
  ///
  /// In ru, this message translates to:
  /// **'Монет в день'**
  String get estimated_daily;

  /// No description provided for @workers.
  ///
  /// In ru, this message translates to:
  /// **'Аппараты'**
  String get workers;

  /// No description provided for @hashrate.
  ///
  /// In ru, this message translates to:
  /// **'Хешрейт'**
  String get hashrate;

  /// No description provided for @hashrate_24.
  ///
  /// In ru, this message translates to:
  /// **'24 часа'**
  String get hashrate_24;

  /// No description provided for @current_hashrate.
  ///
  /// In ru, this message translates to:
  /// **'Текущий'**
  String get current_hashrate;

  /// No description provided for @average_hashrate.
  ///
  /// In ru, this message translates to:
  /// **'Средний'**
  String get average_hashrate;

  /// No description provided for @net_difficulty.
  ///
  /// In ru, this message translates to:
  /// **'Сложность сети'**
  String get net_difficulty;

  /// No description provided for @miners_online.
  ///
  /// In ru, this message translates to:
  /// **'Майнеры онлайн'**
  String get miners_online;

  /// No description provided for @time.
  ///
  /// In ru, this message translates to:
  /// **'Время'**
  String get time;

  /// No description provided for @privacy_message_first.
  ///
  /// In ru, this message translates to:
  /// **'Нажимая кнопку «Войти», вы принимаете '**
  String get privacy_message_first;

  /// No description provided for @terms_conditions_privacy.
  ///
  /// In ru, this message translates to:
  /// **'Пользовательское соглашение и Политику конфиденциальности'**
  String get terms_conditions_privacy;

  /// No description provided for @pool_hashrate.
  ///
  /// In ru, this message translates to:
  /// **'Хешрейт пула'**
  String get pool_hashrate;

  /// No description provided for @documents.
  ///
  /// In ru, this message translates to:
  /// **'Документация'**
  String get documents;

  /// No description provided for @account_change.
  ///
  /// In ru, this message translates to:
  /// **'Сменить аккаунт'**
  String get account_change;

  /// No description provided for @join_the_community.
  ///
  /// In ru, this message translates to:
  /// **'Перейти в сообщество'**
  String get join_the_community;

  /// Settings → Support: opens the app page in the App Store / Google Play
  ///
  /// In ru, this message translates to:
  /// **'Оценить приложение'**
  String get rate_app;

  /// Settings: section header with a short note from the developer and an Instagram link
  ///
  /// In ru, this message translates to:
  /// **'О разработчике'**
  String get about_developer;

  /// No description provided for @about_developer_text.
  ///
  /// In ru, this message translates to:
  /// **'Доброго майнинга, друзья! ⛏ Кроме K1TOOL я пишу музыку, скоро будет новый контент. Если интересно — буду рад вам!'**
  String get about_developer_text;

  /// Settings footer, e.g. 2.0.1 (202)
  ///
  /// In ru, this message translates to:
  /// **'Версия приложения: {version}'**
  String app_version(String version);

  /// VoiceOver hint for the dot on the Settings tab
  ///
  /// In ru, this message translates to:
  /// **'новое'**
  String get new_badge;

  /// No description provided for @dont_have_account.
  ///
  /// In ru, this message translates to:
  /// **'Нет аккаунта? '**
  String get dont_have_account;

  /// No description provided for @sign_up_now.
  ///
  /// In ru, this message translates to:
  /// **'Зарегистрироваться'**
  String get sign_up_now;

  /// No description provided for @portfolio.
  ///
  /// In ru, this message translates to:
  /// **'Портфель'**
  String get portfolio;

  /// No description provided for @earned_24h.
  ///
  /// In ru, this message translates to:
  /// **'За 24 часа'**
  String get earned_24h;

  /// No description provided for @coins.
  ///
  /// In ru, this message translates to:
  /// **'Монеты'**
  String get coins;

  /// No description provided for @pending.
  ///
  /// In ru, this message translates to:
  /// **'К выплате'**
  String get pending;

  /// No description provided for @immature.
  ///
  /// In ru, this message translates to:
  /// **'В ожидании'**
  String get immature;

  /// No description provided for @period_1h.
  ///
  /// In ru, this message translates to:
  /// **'1 час'**
  String get period_1h;

  /// No description provided for @period_12h.
  ///
  /// In ru, this message translates to:
  /// **'12 часов'**
  String get period_12h;

  /// No description provided for @period_24h.
  ///
  /// In ru, this message translates to:
  /// **'24 часа'**
  String get period_24h;

  /// No description provided for @period_today.
  ///
  /// In ru, this message translates to:
  /// **'Сегодня'**
  String get period_today;

  /// No description provided for @period_yesterday.
  ///
  /// In ru, this message translates to:
  /// **'Вчера'**
  String get period_yesterday;

  /// No description provided for @period_7d.
  ///
  /// In ru, this message translates to:
  /// **'7 дней'**
  String get period_7d;

  /// No description provided for @period_30d.
  ///
  /// In ru, this message translates to:
  /// **'30 дней'**
  String get period_30d;

  /// No description provided for @daily_earnings.
  ///
  /// In ru, this message translates to:
  /// **'Доход по дням'**
  String get daily_earnings;

  /// No description provided for @block.
  ///
  /// In ru, this message translates to:
  /// **'Блок'**
  String get block;

  /// No description provided for @luck.
  ///
  /// In ru, this message translates to:
  /// **'Удача'**
  String get luck;

  /// No description provided for @show_more.
  ///
  /// In ru, this message translates to:
  /// **'Показать ещё'**
  String get show_more;

  /// No description provided for @pool.
  ///
  /// In ru, this message translates to:
  /// **'Пул'**
  String get pool;

  /// No description provided for @pool_fee.
  ///
  /// In ru, this message translates to:
  /// **'Комиссия'**
  String get pool_fee;

  /// No description provided for @reward_type.
  ///
  /// In ru, this message translates to:
  /// **'Тип выплат'**
  String get reward_type;

  /// No description provided for @offline.
  ///
  /// In ru, this message translates to:
  /// **'не в сети'**
  String get offline;

  /// No description provided for @currency.
  ///
  /// In ru, this message translates to:
  /// **'Валюта'**
  String get currency;

  /// No description provided for @theme.
  ///
  /// In ru, this message translates to:
  /// **'Тема'**
  String get theme;

  /// No description provided for @theme_dark.
  ///
  /// In ru, this message translates to:
  /// **'Тёмная'**
  String get theme_dark;

  /// No description provided for @theme_light.
  ///
  /// In ru, this message translates to:
  /// **'Светлая'**
  String get theme_light;

  /// No description provided for @theme_system.
  ///
  /// In ru, this message translates to:
  /// **'Системная'**
  String get theme_system;

  /// No description provided for @search.
  ///
  /// In ru, this message translates to:
  /// **'Поиск'**
  String get search;

  /// No description provided for @logout.
  ///
  /// In ru, this message translates to:
  /// **'Выйти'**
  String get logout;

  /// No description provided for @no_activity.
  ///
  /// In ru, this message translates to:
  /// **'По этому адресу нет активности в пулах k1pool.'**
  String get no_activity;

  /// No description provided for @load_error.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось загрузить данные. Проверьте соединение.'**
  String get load_error;

  /// No description provided for @retry.
  ///
  /// In ru, this message translates to:
  /// **'Повторить'**
  String get retry;

  /// No description provided for @test_accounts.
  ///
  /// In ru, this message translates to:
  /// **'Тестовые аккаунты'**
  String get test_accounts;

  /// No description provided for @wallet_address.
  ///
  /// In ru, this message translates to:
  /// **'Адрес кошелька'**
  String get wallet_address;

  /// No description provided for @login_title.
  ///
  /// In ru, this message translates to:
  /// **'Статистика майнинга k1pool'**
  String get login_title;

  /// No description provided for @workers_online_count.
  ///
  /// In ru, this message translates to:
  /// **'{count} онлайн'**
  String workers_online_count(int count);

  /// No description provided for @updated_at.
  ///
  /// In ru, this message translates to:
  /// **'Обновлено в {time}'**
  String updated_at(String time);

  /// No description provided for @network.
  ///
  /// In ru, this message translates to:
  /// **'Сеть'**
  String get network;

  /// No description provided for @network_hashrate.
  ///
  /// In ru, this message translates to:
  /// **'Хешрейт сети'**
  String get network_hashrate;

  /// No description provided for @block_height.
  ///
  /// In ru, this message translates to:
  /// **'Высота блока'**
  String get block_height;

  /// No description provided for @block_time.
  ///
  /// In ru, this message translates to:
  /// **'Время блока'**
  String get block_time;

  /// No description provided for @last_block.
  ///
  /// In ru, this message translates to:
  /// **'Последний блок'**
  String get last_block;

  /// No description provided for @blocks_found.
  ///
  /// In ru, this message translates to:
  /// **'Найдено блоков'**
  String get blocks_found;

  /// No description provided for @pool_luck.
  ///
  /// In ru, this message translates to:
  /// **'Удача пула'**
  String get pool_luck;

  /// No description provided for @effort.
  ///
  /// In ru, this message translates to:
  /// **'Усилие'**
  String get effort;

  /// No description provided for @last_blocks.
  ///
  /// In ru, this message translates to:
  /// **'Последние блоки'**
  String get last_blocks;

  /// No description provided for @status_confirmed.
  ///
  /// In ru, this message translates to:
  /// **'Подтверждён'**
  String get status_confirmed;

  /// No description provided for @status_immature.
  ///
  /// In ru, this message translates to:
  /// **'Не подтверждён'**
  String get status_immature;

  /// No description provided for @status_orphan.
  ///
  /// In ru, this message translates to:
  /// **'Сирота'**
  String get status_orphan;

  /// No description provided for @tab_earnings.
  ///
  /// In ru, this message translates to:
  /// **'Доход'**
  String get tab_earnings;

  /// No description provided for @tab_workers.
  ///
  /// In ru, this message translates to:
  /// **'Аппараты'**
  String get tab_workers;

  /// No description provided for @tab_rewards.
  ///
  /// In ru, this message translates to:
  /// **'Награды'**
  String get tab_rewards;

  /// No description provided for @pool_hashrate_5d.
  ///
  /// In ru, this message translates to:
  /// **'Хешрейт пула, 5 дней'**
  String get pool_hashrate_5d;

  /// No description provided for @ago_just_now.
  ///
  /// In ru, this message translates to:
  /// **'только что'**
  String get ago_just_now;

  /// No description provided for @last_blocks_count.
  ///
  /// In ru, this message translates to:
  /// **'Последние {count} блоков'**
  String last_blocks_count(int count);

  /// No description provided for @ago_minutes.
  ///
  /// In ru, this message translates to:
  /// **'{count} мин назад'**
  String ago_minutes(int count);

  /// No description provided for @ago_hours.
  ///
  /// In ru, this message translates to:
  /// **'{count} ч назад'**
  String ago_hours(int count);

  /// No description provided for @ago_days.
  ///
  /// In ru, this message translates to:
  /// **'{count} дн назад'**
  String ago_days(int count);

  /// No description provided for @seconds_short.
  ///
  /// In ru, this message translates to:
  /// **'{value} с'**
  String seconds_short(String value);

  /// No description provided for @no_rewards.
  ///
  /// In ru, this message translates to:
  /// **'Наград за последнее время нет'**
  String get no_rewards;

  /// No description provided for @total_balance.
  ///
  /// In ru, this message translates to:
  /// **'Общий баланс'**
  String get total_balance;

  /// No description provided for @view_in_explorer.
  ///
  /// In ru, this message translates to:
  /// **'Открыть в эксплорере'**
  String get view_in_explorer;

  /// No description provided for @appearance.
  ///
  /// In ru, this message translates to:
  /// **'Оформление'**
  String get appearance;

  /// No description provided for @account.
  ///
  /// In ru, this message translates to:
  /// **'Аккаунт'**
  String get account;

  /// No description provided for @preferences.
  ///
  /// In ru, this message translates to:
  /// **'Приложение'**
  String get preferences;

  /// No description provided for @support.
  ///
  /// In ru, this message translates to:
  /// **'Поддержка'**
  String get support;

  /// No description provided for @copied.
  ///
  /// In ru, this message translates to:
  /// **'Адрес скопирован'**
  String get copied;

  /// No description provided for @no_active_workers.
  ///
  /// In ru, this message translates to:
  /// **'Нет активных аппаратов'**
  String get no_active_workers;

  /// No description provided for @no_active_workers_desc.
  ///
  /// In ru, this message translates to:
  /// **'Статистика по аппаратам появится, когда начнётся майнинг.'**
  String get no_active_workers_desc;

  /// No description provided for @no_rewards_desc.
  ///
  /// In ru, this message translates to:
  /// **'Награды появятся после того, как пул найдёт блоки с вашим участием.'**
  String get no_rewards_desc;

  /// No description provided for @couldnt_refresh.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось обновить данные'**
  String get couldnt_refresh;

  /// No description provided for @unable_to_load.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось загрузить статистику'**
  String get unable_to_load;

  /// No description provided for @unable_to_load_desc.
  ///
  /// In ru, this message translates to:
  /// **'Проверьте соединение и попробуйте ещё раз.'**
  String get unable_to_load_desc;

  /// No description provided for @last_updated.
  ///
  /// In ru, this message translates to:
  /// **'Обновлено в {time}'**
  String last_updated(String time);

  /// No description provided for @trend_30d.
  ///
  /// In ru, this message translates to:
  /// **'Тренд 30 дн.'**
  String get trend_30d;

  /// No description provided for @try_demo.
  ///
  /// In ru, this message translates to:
  /// **'Попробовать демо-режим'**
  String get try_demo;

  /// No description provided for @demo_badge.
  ///
  /// In ru, this message translates to:
  /// **'ДЕМО'**
  String get demo_badge;

  /// No description provided for @demo_wallet.
  ///
  /// In ru, this message translates to:
  /// **'Демо-кошелёк'**
  String get demo_wallet;

  /// No description provided for @demo_hint.
  ///
  /// In ru, this message translates to:
  /// **'Пример данных, чтобы познакомиться с приложением'**
  String get demo_hint;

  /// No description provided for @exit_demo.
  ///
  /// In ru, this message translates to:
  /// **'Выйти из демо-режима'**
  String get exit_demo;

  /// No description provided for @demo_login_hint.
  ///
  /// In ru, this message translates to:
  /// **'Ещё не майните? Посмотрите, как всё выглядит, на примере данных.'**
  String get demo_login_hint;

  /// No description provided for @update_required_title.
  ///
  /// In ru, this message translates to:
  /// **'Нужно обновить приложение'**
  String get update_required_title;

  /// No description provided for @update_required_text.
  ///
  /// In ru, this message translates to:
  /// **'Эта версия больше не поддерживается. Установите последнюю версию, чтобы продолжить.'**
  String get update_required_text;

  /// No description provided for @update_button.
  ///
  /// In ru, this message translates to:
  /// **'Обновить'**
  String get update_button;

  /// No description provided for @update_available.
  ///
  /// In ru, this message translates to:
  /// **'Доступна новая версия'**
  String get update_available;

  /// No description provided for @maintenance_title.
  ///
  /// In ru, this message translates to:
  /// **'Технические работы'**
  String get maintenance_title;

  /// No description provided for @maintenance_text.
  ///
  /// In ru, this message translates to:
  /// **'Данные пула временно недоступны. Попробуйте чуть позже.'**
  String get maintenance_text;

  /// No description provided for @promo_default_label.
  ///
  /// In ru, this message translates to:
  /// **'Реклама'**
  String get promo_default_label;

  /// No description provided for @promo_default_cta.
  ///
  /// In ru, this message translates to:
  /// **'Подробнее'**
  String get promo_default_cta;

  /// No description provided for @partial_refresh.
  ///
  /// In ru, this message translates to:
  /// **'Часть монет не обновилась'**
  String get partial_refresh;

  /// No description provided for @workers_online_of.
  ///
  /// In ru, this message translates to:
  /// **'{online}/{total} в сети'**
  String workers_online_of(int online, int total);

  /// No description provided for @next_payout.
  ///
  /// In ru, this message translates to:
  /// **'До выплаты'**
  String get next_payout;

  /// No description provided for @payout_with_next_run.
  ///
  /// In ru, this message translates to:
  /// **'В ближайшую выплату'**
  String get payout_with_next_run;

  /// No description provided for @payout_in_hours.
  ///
  /// In ru, this message translates to:
  /// **'≈ {count} ч'**
  String payout_in_hours(int count);

  /// No description provided for @payout_in_days.
  ///
  /// In ru, this message translates to:
  /// **'≈ {count} дн.'**
  String payout_in_days(int count);

  /// No description provided for @payout_progress.
  ///
  /// In ru, this message translates to:
  /// **'{amount} из {threshold}'**
  String payout_progress(String amount, String threshold);

  /// No description provided for @payout_no_earnings.
  ///
  /// In ru, this message translates to:
  /// **'Нет дохода за 24 ч'**
  String get payout_no_earnings;

  /// No description provided for @payout_over_year.
  ///
  /// In ru, this message translates to:
  /// **'больше года'**
  String get payout_over_year;

  /// No description provided for @widget_sign_in.
  ///
  /// In ru, this message translates to:
  /// **'Войдите в K1TOOL, чтобы видеть баланс'**
  String get widget_sign_in;

  /// No description provided for @logout_confirm_title.
  ///
  /// In ru, this message translates to:
  /// **'Выйти из аккаунта?'**
  String get logout_confirm_title;

  /// No description provided for @logout_confirm_message.
  ///
  /// In ru, this message translates to:
  /// **'Чтобы снова увидеть статистику, нужно будет ввести адрес кошелька.'**
  String get logout_confirm_message;

  /// No description provided for @cancel.
  ///
  /// In ru, this message translates to:
  /// **'Отмена'**
  String get cancel;

  /// No description provided for @copy_address.
  ///
  /// In ru, this message translates to:
  /// **'Скопировать адрес'**
  String get copy_address;

  /// No description provided for @chart_average.
  ///
  /// In ru, this message translates to:
  /// **'сред. {value}'**
  String chart_average(String value);

  /// No description provided for @chart_period_days.
  ///
  /// In ru, this message translates to:
  /// **'{count}Д'**
  String chart_period_days(int count);

  /// No description provided for @chart_summary.
  ///
  /// In ru, this message translates to:
  /// **'{period}: минимум {min}, максимум {max}, изменение {change}'**
  String chart_summary(String period, String min, String max, String change);

  /// No description provided for @chart_summary_change.
  ///
  /// In ru, this message translates to:
  /// **'{period}: изменение {change}'**
  String chart_summary_change(String period, String change);

  /// No description provided for @pool_your_hashrate.
  ///
  /// In ru, this message translates to:
  /// **'Ваш хешрейт'**
  String get pool_your_hashrate;

  /// No description provided for @pool_share.
  ///
  /// In ru, this message translates to:
  /// **'доля {value}'**
  String pool_share(String value);

  /// No description provided for @pool_share_semantics.
  ///
  /// In ru, this message translates to:
  /// **'{value} хешрейта пула'**
  String pool_share_semantics(String value);

  /// No description provided for @pool_luck_pill.
  ///
  /// In ru, this message translates to:
  /// **'Удача {percent}%'**
  String pool_luck_pill(int percent);

  /// No description provided for @pool_luck_hint.
  ///
  /// In ru, this message translates to:
  /// **'Ниже 100% — пулу везёт'**
  String get pool_luck_hint;

  /// No description provided for @pool_luck_lucky.
  ///
  /// In ru, this message translates to:
  /// **'пулу везёт'**
  String get pool_luck_lucky;

  /// No description provided for @pool_luck_unlucky.
  ///
  /// In ru, this message translates to:
  /// **'пулу не везёт'**
  String get pool_luck_unlucky;

  /// No description provided for @pool_no_devices.
  ///
  /// In ru, this message translates to:
  /// **'У вас нет аппаратов на {symbol}'**
  String pool_no_devices(String symbol);

  /// No description provided for @pool_devices_offline.
  ///
  /// In ru, this message translates to:
  /// **'Ваши аппараты на {symbol} сейчас не в сети'**
  String pool_devices_offline(String symbol);

  /// No description provided for @pool_summary_hashrate.
  ///
  /// In ru, this message translates to:
  /// **'Пул {value}'**
  String pool_summary_hashrate(String value);

  /// No description provided for @pool_miners_count.
  ///
  /// In ru, this message translates to:
  /// **'{count, plural, one{{count} майнер} few{{count} майнера} many{{count} майнеров} other{{count} майнера}}'**
  String pool_miners_count(int count);

  /// No description provided for @pool_last_block_short.
  ///
  /// In ru, this message translates to:
  /// **'блок {ago}'**
  String pool_last_block_short(String ago);

  /// No description provided for @pool_fee_short.
  ///
  /// In ru, this message translates to:
  /// **'комиссия {value}'**
  String pool_fee_short(String value);

  /// No description provided for @pool_about.
  ///
  /// In ru, this message translates to:
  /// **'О пуле'**
  String get pool_about;

  /// No description provided for @devices_summary.
  ///
  /// In ru, this message translates to:
  /// **'{online} из {total} в сети'**
  String devices_summary(int online, int total);

  /// No description provided for @devices_offline_pill.
  ///
  /// In ru, this message translates to:
  /// **'{count} не в сети'**
  String devices_offline_pill(int count);

  /// No description provided for @devices_degraded_pill.
  ///
  /// In ru, this message translates to:
  /// **'{count} с просадкой'**
  String devices_degraded_pill(int count);

  /// No description provided for @devices_all_online.
  ///
  /// In ru, this message translates to:
  /// **'Все в сети'**
  String get devices_all_online;

  /// No description provided for @devices_last_share.
  ///
  /// In ru, this message translates to:
  /// **'последняя шара {ago}'**
  String devices_last_share(String ago);

  /// No description provided for @devices_hashrate_drop.
  ///
  /// In ru, this message translates to:
  /// **'хешрейт {percent}% к среднему за 24 ч'**
  String devices_hashrate_drop(String percent);

  /// No description provided for @devices_status_online.
  ///
  /// In ru, this message translates to:
  /// **'в сети'**
  String get devices_status_online;

  /// No description provided for @devices_status_degraded.
  ///
  /// In ru, this message translates to:
  /// **'хешрейт просел'**
  String get devices_status_degraded;

  /// No description provided for @devices_updated_ago.
  ///
  /// In ru, this message translates to:
  /// **'Обновлено {ago}'**
  String devices_updated_ago(String ago);

  /// No description provided for @devices_empty_title.
  ///
  /// In ru, this message translates to:
  /// **'Аппаратов пока нет'**
  String get devices_empty_title;

  /// No description provided for @devices_empty_desc.
  ///
  /// In ru, this message translates to:
  /// **'Аппараты появятся здесь, когда начнут отправлять шары на k1pool.'**
  String get devices_empty_desc;

  /// No description provided for @devices_bar_semantics.
  ///
  /// In ru, this message translates to:
  /// **'{online} в сети, {offline} не в сети'**
  String devices_bar_semantics(int online, int offline);

  /// No description provided for @coin_price.
  ///
  /// In ru, this message translates to:
  /// **'Цена'**
  String get coin_price;

  /// No description provided for @reward_details.
  ///
  /// In ru, this message translates to:
  /// **'Награда'**
  String get reward_details;

  /// No description provided for @block_in_explorer.
  ///
  /// In ru, this message translates to:
  /// **'Открыть блок в эксплорере'**
  String get block_in_explorer;

  /// No description provided for @hud_no_devices.
  ///
  /// In ru, this message translates to:
  /// **'Нет аппаратов'**
  String get hud_no_devices;

  /// No description provided for @hud_devices_online.
  ///
  /// In ru, this message translates to:
  /// **'{online} из {total} аппаратов онлайн'**
  String hud_devices_online(int online, int total);

  /// No description provided for @ago_seconds.
  ///
  /// In ru, this message translates to:
  /// **'{count} с назад'**
  String ago_seconds(int count);

  /// No description provided for @data_stale.
  ///
  /// In ru, this message translates to:
  /// **'Данные устарели · {ago}'**
  String data_stale(String ago);

  /// No description provided for @updated_ago.
  ///
  /// In ru, this message translates to:
  /// **'Обновлено {ago}'**
  String updated_ago(String ago);

  /// No description provided for @worker_offline_for.
  ///
  /// In ru, this message translates to:
  /// **'{name} не на связи {duration}'**
  String worker_offline_for(String name, String duration);

  /// No description provided for @worker_offline.
  ///
  /// In ru, this message translates to:
  /// **'{name} не на связи'**
  String worker_offline(String name);

  /// No description provided for @workers_offline_count.
  ///
  /// In ru, this message translates to:
  /// **'{count, plural, one{{count} аппарат не на связи} few{{count} аппарата не на связи} other{{count} аппаратов не на связи}}'**
  String workers_offline_count(int count);

  /// No description provided for @duration_minutes.
  ///
  /// In ru, this message translates to:
  /// **'{count} мин'**
  String duration_minutes(int count);

  /// No description provided for @duration_hours.
  ///
  /// In ru, this message translates to:
  /// **'{count} ч'**
  String duration_hours(int count);

  /// No description provided for @duration_days.
  ///
  /// In ru, this message translates to:
  /// **'{count} дн.'**
  String duration_days(int count);

  /// No description provided for @vs_yesterday.
  ///
  /// In ru, this message translates to:
  /// **'{percent} к вчера'**
  String vs_yesterday(String percent);

  /// No description provided for @income_trend_30d.
  ///
  /// In ru, this message translates to:
  /// **'Доход · 30 дн.'**
  String get income_trend_30d;

  /// No description provided for @avg_daily_income.
  ///
  /// In ru, this message translates to:
  /// **'Доход в день · по 7 дням'**
  String get avg_daily_income;

  /// No description provided for @per_month_estimate.
  ///
  /// In ru, this message translates to:
  /// **'≈ {amount} в месяц'**
  String per_month_estimate(String amount);

  /// No description provided for @balance_inline.
  ///
  /// In ru, this message translates to:
  /// **'Баланс {amount}'**
  String balance_inline(String amount);

  /// No description provided for @upcoming_payouts.
  ///
  /// In ru, this message translates to:
  /// **'Ближайшие выплаты'**
  String get upcoming_payouts;

  /// No description provided for @pool_threshold.
  ///
  /// In ru, this message translates to:
  /// **'порог пула'**
  String get pool_threshold;

  /// No description provided for @hud_updated.
  ///
  /// In ru, this message translates to:
  /// **'обновлено {ago}'**
  String hud_updated(String ago);

  /// No description provided for @hud_stale.
  ///
  /// In ru, this message translates to:
  /// **'данные устарели · {ago}'**
  String hud_stale(String ago);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'ru'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'ru':
      return AppLocalizationsRu();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
