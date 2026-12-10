// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get settings => 'Settings';

  @override
  String get submit => 'Submit';

  @override
  String get enter_wallet => 'Enter your Kr_wallet';

  @override
  String get total_paid => 'Total paid';

  @override
  String get estimated_daily => 'Est. per day';

  @override
  String get workers => 'Workers';

  @override
  String get hashrate => 'Hashrate';

  @override
  String get hashrate_24 => '24 hours';

  @override
  String get current_hashrate => 'Current';

  @override
  String get average_hashrate => 'Average';

  @override
  String get net_difficulty => 'Network difficulty';

  @override
  String get miners_online => 'Miners online';

  @override
  String get time => 'Time';

  @override
  String get privacy_message_first =>
      'By clicking the “Submit” button, you accept the ';

  @override
  String get terms_conditions_privacy => 'Terms, conditions and Privacy policy';

  @override
  String get pool_hashrate => 'Pool hashrate';

  @override
  String get documents => 'Documents';

  @override
  String get account_change => 'Change an account';

  @override
  String get join_the_community => 'Join the community';

  @override
  String get rate_app => 'Rate the app';

  @override
  String get about_developer => 'About the developer';

  @override
  String get about_developer_text =>
      'Happy mining, friends! ⛏ Besides K1TOOL, I make music, with new content coming soon. If you\'re curious, I\'d be glad to see you!';

  @override
  String app_version(String version) {
    return 'App version: $version';
  }

  @override
  String get new_badge => 'new';

  @override
  String get dont_have_account => 'Don\'t have an account? ';

  @override
  String get sign_up_now => 'Sign up now';

  @override
  String get portfolio => 'Portfolio';

  @override
  String get earned_24h => 'Last 24 hours';

  @override
  String get coins => 'Coins';

  @override
  String get pending => 'Pending';

  @override
  String get immature => 'Unconfirmed';

  @override
  String get period_1h => '1 hour';

  @override
  String get period_12h => '12 hours';

  @override
  String get period_24h => '24 hours';

  @override
  String get period_today => 'Today';

  @override
  String get period_yesterday => 'Yesterday';

  @override
  String get period_7d => '7 days';

  @override
  String get period_30d => '30 days';

  @override
  String get daily_earnings => 'Daily earnings';

  @override
  String get block => 'Block';

  @override
  String get luck => 'Luck';

  @override
  String get show_more => 'Show more';

  @override
  String get pool => 'Pool';

  @override
  String get pool_fee => 'Fee';

  @override
  String get reward_type => 'Payout scheme';

  @override
  String get offline => 'offline';

  @override
  String get currency => 'Currency';

  @override
  String get theme => 'Theme';

  @override
  String get theme_dark => 'Dark';

  @override
  String get theme_light => 'Light';

  @override
  String get theme_system => 'System';

  @override
  String get search => 'Search';

  @override
  String get logout => 'Log out';

  @override
  String get no_activity => 'No activity for this address on k1pool.';

  @override
  String get load_error => 'Failed to load data. Check your connection.';

  @override
  String get retry => 'Retry';

  @override
  String get test_accounts => 'Test accounts';

  @override
  String get wallet_address => 'Wallet address';

  @override
  String get login_title => 'k1pool mining stats';

  @override
  String workers_online_count(int count) {
    return '$count online';
  }

  @override
  String updated_at(String time) {
    return 'Updated at $time';
  }

  @override
  String get network => 'Network';

  @override
  String get network_hashrate => 'Network hashrate';

  @override
  String get block_height => 'Block height';

  @override
  String get block_time => 'Block time';

  @override
  String get last_block => 'Last block';

  @override
  String get blocks_found => 'Blocks found';

  @override
  String get pool_luck => 'Pool luck';

  @override
  String get effort => 'Effort';

  @override
  String get last_blocks => 'Recent blocks';

  @override
  String get status_confirmed => 'Confirmed';

  @override
  String get status_immature => 'Unconfirmed';

  @override
  String get status_orphan => 'Orphan';

  @override
  String get tab_earnings => 'Earnings';

  @override
  String get tab_workers => 'Workers';

  @override
  String get tab_rewards => 'Rewards';

  @override
  String get pool_hashrate_5d => 'Pool hashrate, 5 days';

  @override
  String get ago_just_now => 'just now';

  @override
  String last_blocks_count(int count) {
    return 'Last $count blocks';
  }

  @override
  String ago_minutes(int count) {
    return '$count min ago';
  }

  @override
  String ago_hours(int count) {
    return '$count h ago';
  }

  @override
  String ago_days(int count) {
    return '$count d ago';
  }

  @override
  String seconds_short(String value) {
    return '$value s';
  }

  @override
  String get no_rewards => 'No recent rewards';

  @override
  String get total_balance => 'Total balance';

  @override
  String get view_in_explorer => 'View in explorer';

  @override
  String get appearance => 'Appearance';

  @override
  String get account => 'Account';

  @override
  String get preferences => 'App';

  @override
  String get support => 'Support';

  @override
  String get copied => 'Address copied';

  @override
  String get no_active_workers => 'No active workers';

  @override
  String get no_active_workers_desc =>
      'Worker statistics will appear here when mining starts.';

  @override
  String get no_rewards_desc =>
      'Rewards will appear once the pool finds blocks with your shares.';

  @override
  String get couldnt_refresh => 'Couldn\'t refresh data';

  @override
  String get unable_to_load => 'Unable to load mining statistics';

  @override
  String get unable_to_load_desc => 'Check your connection and try again.';

  @override
  String last_updated(String time) {
    return 'Last updated $time';
  }

  @override
  String get trend_30d => '30d trend';

  @override
  String get try_demo => 'Try demo mode';

  @override
  String get demo_badge => 'DEMO';

  @override
  String get demo_wallet => 'Demo wallet';

  @override
  String get demo_hint => 'Sample data to preview the app';

  @override
  String get exit_demo => 'Exit demo mode';

  @override
  String get demo_login_hint =>
      'Not mining yet? See how it looks with sample data.';

  @override
  String get update_required_title => 'Update required';

  @override
  String get update_required_text =>
      'This version is no longer supported. Install the latest version to continue.';

  @override
  String get update_button => 'Update';

  @override
  String get update_available => 'A new version is available';

  @override
  String get maintenance_title => 'Under maintenance';

  @override
  String get maintenance_text =>
      'Pool data is temporarily unavailable. Please try again later.';

  @override
  String get promo_default_label => 'Sponsored';

  @override
  String get promo_default_cta => 'Learn more';

  @override
  String get partial_refresh => 'Some coins didn\'t refresh';

  @override
  String workers_online_of(int online, int total) {
    return '$online/$total online';
  }

  @override
  String get next_payout => 'Next payout';

  @override
  String get payout_with_next_run => 'With the next payout';

  @override
  String payout_in_hours(int count) {
    return 'in ≈ $count h';
  }

  @override
  String payout_in_days(int count) {
    return 'in ≈ $count d';
  }

  @override
  String payout_progress(String amount, String threshold) {
    return '$amount of $threshold';
  }

  @override
  String get payout_no_earnings => 'No earnings in 24 h';

  @override
  String get payout_over_year => 'in over a year';

  @override
  String get widget_sign_in => 'Sign in to K1TOOL to see your balance';

  @override
  String get logout_confirm_title => 'Log out?';

  @override
  String get logout_confirm_message =>
      'To see your stats again, you\'ll need to enter your wallet address.';

  @override
  String get cancel => 'Cancel';

  @override
  String get copy_address => 'Copy address';

  @override
  String chart_average(String value) {
    return 'avg $value';
  }

  @override
  String chart_period_days(int count) {
    return '${count}D';
  }

  @override
  String chart_summary(String period, String min, String max, String change) {
    return '$period: low $min, high $max, change $change';
  }

  @override
  String chart_summary_change(String period, String change) {
    return '$period: change $change';
  }

  @override
  String get pool_your_hashrate => 'Your hashrate';

  @override
  String pool_share(String value) {
    return 'share $value';
  }

  @override
  String pool_share_semantics(String value) {
    return '$value of the pool hashrate';
  }

  @override
  String pool_luck_pill(int percent) {
    return 'Luck $percent%';
  }

  @override
  String get pool_luck_hint => 'Below 100% — the pool is lucky';

  @override
  String get pool_luck_lucky => 'the pool is lucky';

  @override
  String get pool_luck_unlucky => 'the pool is unlucky';

  @override
  String pool_no_devices(String symbol) {
    return 'You have no devices on $symbol';
  }

  @override
  String pool_devices_offline(String symbol) {
    return 'Your $symbol devices are offline right now';
  }

  @override
  String pool_summary_hashrate(String value) {
    return 'Pool $value';
  }

  @override
  String pool_miners_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count miners',
      one: '$count miner',
    );
    return '$_temp0';
  }

  @override
  String pool_last_block_short(String ago) {
    return 'block $ago';
  }

  @override
  String pool_fee_short(String value) {
    return 'fee $value';
  }

  @override
  String get pool_about => 'About the pool';

  @override
  String devices_summary(int online, int total) {
    return '$online of $total online';
  }

  @override
  String devices_offline_pill(int count) {
    return '$count offline';
  }

  @override
  String devices_degraded_pill(int count) {
    return '$count degraded';
  }

  @override
  String get devices_all_online => 'All online';

  @override
  String devices_last_share(String ago) {
    return 'last share $ago';
  }

  @override
  String devices_hashrate_drop(String percent) {
    return 'hashrate $percent% vs 24 h average';
  }

  @override
  String get devices_status_online => 'online';

  @override
  String get devices_status_degraded => 'hashrate dropped';

  @override
  String devices_updated_ago(String ago) {
    return 'Updated $ago';
  }

  @override
  String get devices_empty_title => 'No workers yet';

  @override
  String get devices_empty_desc =>
      'Workers will appear here once they start sending shares to k1pool.';

  @override
  String devices_bar_semantics(int online, int offline) {
    return '$online online, $offline offline';
  }

  @override
  String get coin_price => 'Price';

  @override
  String get reward_details => 'Reward';

  @override
  String get block_in_explorer => 'Open block in explorer';

  @override
  String get hud_no_devices => 'No devices';

  @override
  String hud_devices_online(int online, int total) {
    return '$online of $total devices online';
  }

  @override
  String ago_seconds(int count) {
    return '$count s ago';
  }

  @override
  String data_stale(String ago) {
    return 'Data is out of date · $ago';
  }

  @override
  String updated_ago(String ago) {
    return 'Updated $ago';
  }

  @override
  String worker_offline_for(String name, String duration) {
    return '$name offline for $duration';
  }

  @override
  String worker_offline(String name) {
    return '$name is offline';
  }

  @override
  String workers_offline_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count devices offline',
      one: '$count device offline',
    );
    return '$_temp0';
  }

  @override
  String duration_minutes(int count) {
    return '$count min';
  }

  @override
  String duration_hours(int count) {
    return '$count h';
  }

  @override
  String duration_days(int count) {
    return '$count d';
  }

  @override
  String vs_yesterday(String percent) {
    return '$percent vs yesterday';
  }

  @override
  String get income_trend_30d => 'Income · 30 d';

  @override
  String get avg_daily_income => 'Daily income · 7-day average';

  @override
  String per_month_estimate(String amount) {
    return '≈ $amount a month';
  }

  @override
  String balance_inline(String amount) {
    return 'Balance $amount';
  }

  @override
  String get upcoming_payouts => 'Upcoming payouts';

  @override
  String get pool_threshold => 'pool threshold';

  @override
  String hud_updated(String ago) {
    return 'updated $ago';
  }

  @override
  String hud_stale(String ago) {
    return 'data out of date · $ago';
  }
}
