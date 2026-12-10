// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get settings => 'Настройки';

  @override
  String get submit => 'Войти';

  @override
  String get enter_wallet => 'Введите ваш Kr_wallet';

  @override
  String get total_paid => 'Выплачено';

  @override
  String get estimated_daily => 'Монет в день';

  @override
  String get workers => 'Аппараты';

  @override
  String get hashrate => 'Хешрейт';

  @override
  String get hashrate_24 => '24 часа';

  @override
  String get current_hashrate => 'Текущий';

  @override
  String get average_hashrate => 'Средний';

  @override
  String get net_difficulty => 'Сложность сети';

  @override
  String get miners_online => 'Майнеры онлайн';

  @override
  String get time => 'Время';

  @override
  String get privacy_message_first => 'Нажимая кнопку «Войти», вы принимаете ';

  @override
  String get terms_conditions_privacy =>
      'Пользовательское соглашение и Политику конфиденциальности';

  @override
  String get pool_hashrate => 'Хешрейт пула';

  @override
  String get documents => 'Документация';

  @override
  String get account_change => 'Сменить аккаунт';

  @override
  String get join_the_community => 'Перейти в сообщество';

  @override
  String get rate_app => 'Оценить приложение';

  @override
  String get about_developer => 'О разработчике';

  @override
  String get about_developer_text =>
      'Доброго майнинга, друзья! ⛏ Кроме K1TOOL я пишу музыку, скоро будет новый контент. Если интересно — буду рад вам!';

  @override
  String app_version(String version) {
    return 'Версия приложения: $version';
  }

  @override
  String get new_badge => 'новое';

  @override
  String get dont_have_account => 'Нет аккаунта? ';

  @override
  String get sign_up_now => 'Зарегистрироваться';

  @override
  String get portfolio => 'Портфель';

  @override
  String get earned_24h => 'За 24 часа';

  @override
  String get coins => 'Монеты';

  @override
  String get pending => 'К выплате';

  @override
  String get immature => 'В ожидании';

  @override
  String get period_1h => '1 час';

  @override
  String get period_12h => '12 часов';

  @override
  String get period_24h => '24 часа';

  @override
  String get period_today => 'Сегодня';

  @override
  String get period_yesterday => 'Вчера';

  @override
  String get period_7d => '7 дней';

  @override
  String get period_30d => '30 дней';

  @override
  String get daily_earnings => 'Доход по дням';

  @override
  String get block => 'Блок';

  @override
  String get luck => 'Удача';

  @override
  String get show_more => 'Показать ещё';

  @override
  String get pool => 'Пул';

  @override
  String get pool_fee => 'Комиссия';

  @override
  String get reward_type => 'Тип выплат';

  @override
  String get offline => 'не в сети';

  @override
  String get currency => 'Валюта';

  @override
  String get theme => 'Тема';

  @override
  String get theme_dark => 'Тёмная';

  @override
  String get theme_light => 'Светлая';

  @override
  String get theme_system => 'Системная';

  @override
  String get search => 'Поиск';

  @override
  String get logout => 'Выйти';

  @override
  String get no_activity => 'По этому адресу нет активности в пулах k1pool.';

  @override
  String get load_error => 'Не удалось загрузить данные. Проверьте соединение.';

  @override
  String get retry => 'Повторить';

  @override
  String get test_accounts => 'Тестовые аккаунты';

  @override
  String get wallet_address => 'Адрес кошелька';

  @override
  String get login_title => 'Статистика майнинга k1pool';

  @override
  String workers_online_count(int count) {
    return '$count онлайн';
  }

  @override
  String updated_at(String time) {
    return 'Обновлено в $time';
  }

  @override
  String get network => 'Сеть';

  @override
  String get network_hashrate => 'Хешрейт сети';

  @override
  String get block_height => 'Высота блока';

  @override
  String get block_time => 'Время блока';

  @override
  String get last_block => 'Последний блок';

  @override
  String get blocks_found => 'Найдено блоков';

  @override
  String get pool_luck => 'Удача пула';

  @override
  String get effort => 'Усилие';

  @override
  String get last_blocks => 'Последние блоки';

  @override
  String get status_confirmed => 'Подтверждён';

  @override
  String get status_immature => 'Не подтверждён';

  @override
  String get status_orphan => 'Сирота';

  @override
  String get tab_earnings => 'Доход';

  @override
  String get tab_workers => 'Аппараты';

  @override
  String get tab_rewards => 'Награды';

  @override
  String get pool_hashrate_5d => 'Хешрейт пула, 5 дней';

  @override
  String get ago_just_now => 'только что';

  @override
  String last_blocks_count(int count) {
    return 'Последние $count блоков';
  }

  @override
  String ago_minutes(int count) {
    return '$count мин назад';
  }

  @override
  String ago_hours(int count) {
    return '$count ч назад';
  }

  @override
  String ago_days(int count) {
    return '$count дн назад';
  }

  @override
  String seconds_short(String value) {
    return '$value с';
  }

  @override
  String get no_rewards => 'Наград за последнее время нет';

  @override
  String get total_balance => 'Общий баланс';

  @override
  String get view_in_explorer => 'Открыть в эксплорере';

  @override
  String get appearance => 'Оформление';

  @override
  String get account => 'Аккаунт';

  @override
  String get preferences => 'Приложение';

  @override
  String get support => 'Поддержка';

  @override
  String get copied => 'Адрес скопирован';

  @override
  String get no_active_workers => 'Нет активных аппаратов';

  @override
  String get no_active_workers_desc =>
      'Статистика по аппаратам появится, когда начнётся майнинг.';

  @override
  String get no_rewards_desc =>
      'Награды появятся после того, как пул найдёт блоки с вашим участием.';

  @override
  String get couldnt_refresh => 'Не удалось обновить данные';

  @override
  String get unable_to_load => 'Не удалось загрузить статистику';

  @override
  String get unable_to_load_desc =>
      'Проверьте соединение и попробуйте ещё раз.';

  @override
  String last_updated(String time) {
    return 'Обновлено в $time';
  }

  @override
  String get trend_30d => 'Тренд 30 дн.';

  @override
  String get try_demo => 'Попробовать демо-режим';

  @override
  String get demo_badge => 'ДЕМО';

  @override
  String get demo_wallet => 'Демо-кошелёк';

  @override
  String get demo_hint => 'Пример данных, чтобы познакомиться с приложением';

  @override
  String get exit_demo => 'Выйти из демо-режима';

  @override
  String get demo_login_hint =>
      'Ещё не майните? Посмотрите, как всё выглядит, на примере данных.';

  @override
  String get update_required_title => 'Нужно обновить приложение';

  @override
  String get update_required_text =>
      'Эта версия больше не поддерживается. Установите последнюю версию, чтобы продолжить.';

  @override
  String get update_button => 'Обновить';

  @override
  String get update_available => 'Доступна новая версия';

  @override
  String get maintenance_title => 'Технические работы';

  @override
  String get maintenance_text =>
      'Данные пула временно недоступны. Попробуйте чуть позже.';

  @override
  String get promo_default_label => 'Реклама';

  @override
  String get promo_default_cta => 'Подробнее';

  @override
  String get partial_refresh => 'Часть монет не обновилась';

  @override
  String workers_online_of(int online, int total) {
    return '$online/$total в сети';
  }

  @override
  String get next_payout => 'До выплаты';

  @override
  String get payout_with_next_run => 'В ближайшую выплату';

  @override
  String payout_in_hours(int count) {
    return '≈ $count ч';
  }

  @override
  String payout_in_days(int count) {
    return '≈ $count дн.';
  }

  @override
  String payout_progress(String amount, String threshold) {
    return '$amount из $threshold';
  }

  @override
  String get payout_no_earnings => 'Нет дохода за 24 ч';

  @override
  String get payout_over_year => 'больше года';

  @override
  String get widget_sign_in => 'Войдите в K1TOOL, чтобы видеть баланс';

  @override
  String get logout_confirm_title => 'Выйти из аккаунта?';

  @override
  String get logout_confirm_message =>
      'Чтобы снова увидеть статистику, нужно будет ввести адрес кошелька.';

  @override
  String get cancel => 'Отмена';

  @override
  String get copy_address => 'Скопировать адрес';

  @override
  String chart_average(String value) {
    return 'сред. $value';
  }

  @override
  String chart_period_days(int count) {
    return '$countД';
  }

  @override
  String chart_summary(String period, String min, String max, String change) {
    return '$period: минимум $min, максимум $max, изменение $change';
  }

  @override
  String chart_summary_change(String period, String change) {
    return '$period: изменение $change';
  }

  @override
  String get pool_your_hashrate => 'Ваш хешрейт';

  @override
  String pool_share(String value) {
    return 'доля $value';
  }

  @override
  String pool_share_semantics(String value) {
    return '$value хешрейта пула';
  }

  @override
  String pool_luck_pill(int percent) {
    return 'Удача $percent%';
  }

  @override
  String get pool_luck_hint => 'Ниже 100% — пулу везёт';

  @override
  String get pool_luck_lucky => 'пулу везёт';

  @override
  String get pool_luck_unlucky => 'пулу не везёт';

  @override
  String pool_no_devices(String symbol) {
    return 'У вас нет аппаратов на $symbol';
  }

  @override
  String pool_devices_offline(String symbol) {
    return 'Ваши аппараты на $symbol сейчас не в сети';
  }

  @override
  String pool_summary_hashrate(String value) {
    return 'Пул $value';
  }

  @override
  String pool_miners_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count майнера',
      many: '$count майнеров',
      few: '$count майнера',
      one: '$count майнер',
    );
    return '$_temp0';
  }

  @override
  String pool_last_block_short(String ago) {
    return 'блок $ago';
  }

  @override
  String pool_fee_short(String value) {
    return 'комиссия $value';
  }

  @override
  String get pool_about => 'О пуле';

  @override
  String devices_summary(int online, int total) {
    return '$online из $total в сети';
  }

  @override
  String devices_offline_pill(int count) {
    return '$count не в сети';
  }

  @override
  String devices_degraded_pill(int count) {
    return '$count с просадкой';
  }

  @override
  String get devices_all_online => 'Все в сети';

  @override
  String devices_last_share(String ago) {
    return 'последняя шара $ago';
  }

  @override
  String devices_hashrate_drop(String percent) {
    return 'хешрейт $percent% к среднему за 24 ч';
  }

  @override
  String get devices_status_online => 'в сети';

  @override
  String get devices_status_degraded => 'хешрейт просел';

  @override
  String devices_updated_ago(String ago) {
    return 'Обновлено $ago';
  }

  @override
  String get devices_empty_title => 'Аппаратов пока нет';

  @override
  String get devices_empty_desc =>
      'Аппараты появятся здесь, когда начнут отправлять шары на k1pool.';

  @override
  String devices_bar_semantics(int online, int offline) {
    return '$online в сети, $offline не в сети';
  }

  @override
  String get coin_price => 'Цена';

  @override
  String get reward_details => 'Награда';

  @override
  String get block_in_explorer => 'Открыть блок в эксплорере';

  @override
  String get hud_no_devices => 'Нет аппаратов';

  @override
  String hud_devices_online(int online, int total) {
    return '$online из $total аппаратов онлайн';
  }

  @override
  String ago_seconds(int count) {
    return '$count с назад';
  }

  @override
  String data_stale(String ago) {
    return 'Данные устарели · $ago';
  }

  @override
  String updated_ago(String ago) {
    return 'Обновлено $ago';
  }

  @override
  String worker_offline_for(String name, String duration) {
    return '$name не на связи $duration';
  }

  @override
  String worker_offline(String name) {
    return '$name не на связи';
  }

  @override
  String workers_offline_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count аппаратов не на связи',
      few: '$count аппарата не на связи',
      one: '$count аппарат не на связи',
    );
    return '$_temp0';
  }

  @override
  String duration_minutes(int count) {
    return '$count мин';
  }

  @override
  String duration_hours(int count) {
    return '$count ч';
  }

  @override
  String duration_days(int count) {
    return '$count дн.';
  }

  @override
  String vs_yesterday(String percent) {
    return '$percent к вчера';
  }

  @override
  String get income_trend_30d => 'Доход · 30 дн.';

  @override
  String get avg_daily_income => 'Доход в день · по 7 дням';

  @override
  String per_month_estimate(String amount) {
    return '≈ $amount в месяц';
  }

  @override
  String balance_inline(String amount) {
    return 'Баланс $amount';
  }

  @override
  String get upcoming_payouts => 'Ближайшие выплаты';

  @override
  String get pool_threshold => 'порог пула';

  @override
  String hud_updated(String ago) {
    return 'обновлено $ago';
  }

  @override
  String hud_stale(String ago) {
    return 'данные устарели · $ago';
  }
}
