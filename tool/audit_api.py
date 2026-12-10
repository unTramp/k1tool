#!/usr/bin/env python3
"""Сверка формул приложения K1TOOL с живым API k1pool.

Каждое значение, которое показывает приложение, считается той же формулой,
что в `lib/model/*.dart`, и сравнивается с независимыми данными того же API
(другим полем, суммой отдельных записей и т. п.).

Запуск:
    python3 tool/audit_api.py Kr... Kr...        # your wallets + active miners
    python3 tool/audit_api.py --pools etc kaspa  # только выбранные пулы

Код возврата 1, если есть расхождения. Нужен только Python 3, без зависимостей.

Формулы (держать в синхроне с Dart-кодом):
    доход по периодам     sumrewards[].reward / pool.coinMul      miner_stats.dart
    доход по дням         rewardsChart[day]   / pool.coinMul      miner_stats.dart
    награды майнера       rewards[].reward    / pool.coinMul      miner_stats.dart
    баланс                pendingBalance (уже в монетах)          miner_stats.dart
    монет в день          coinsPerDay    (уже в монетах)          miner_stats.dart
    награды блоков пула   blocks[].reward     / stats.coinMulR    pool_stats.dart
    удача пула            luck × 100 %, «удачно» ⇔ luck ≤ 1       pool_stats.dart
    фиат                  сумма в USD × rates[валюта]             format.dart
"""
import argparse
import json
import sys
import urllib.request

API = 'https://ru.k1pool.com/api'
DEFAULT_POOLS = ['etc', 'kaspa', 'rvn', 'erg', 'ethw', 'octa', 'xel']
DAY = 86400


def get(path):
    # Сервер отвечает 403 на User-Agent Python — представляемся как curl.
    req = urllib.request.Request(API + path, headers={'User-Agent': 'curl/8'})
    return json.load(urllib.request.urlopen(req, timeout=30))


class Report:
    def __init__(self):
        self.failures = 0

    def check(self, label, ours, reference, tol_pct):
        diff = 0.0 if ours == reference else \
            abs(ours - reference) / max(abs(ours), abs(reference)) * 100
        ok = diff <= tol_pct
        self.failures += not ok
        print(f'    [{"OK " if ok else "DIFF"}] {label}: '
              f'ours={ours:.8g} ref={reference:.8g} ({diff:.2f}%, tol {tol_pct}%)')

    def flag(self, label, ok):
        self.failures += not ok
        print(f'    [{"OK " if ok else "DIFF"}] {label}')


def interval(miner, name):
    item = next(x for x in miner['sumrewards'] if x['name'] == name)
    return item['invervalfrom'], item['invervalto']  # опечатка «inverval» — из API


def audit_miner(report, pool, wallet, title):
    d = get(f'/miner/{pool}/{wallet}')
    m, p = d['miner'], d['pool']
    mul = float(p['coinMul'])
    price = float(p['coinPriceUsd'])
    sums = {x['name']: x['reward'] / mul for x in m['sumrewards']}
    chart = {int(k) // 1000: v / mul for k, v in m['rewardsChart'].items()} \
        if isinstance(m['rewardsChart'], dict) else {}
    print(f'  {title} [{pool}] price=${price:g} coinMul={mul:g}')

    # «24 часа» — поле 24hReward из того же ответа.
    report.check('24h == 24hReward',
                 sums['reward.last_24_hours'], m['24hReward'] / mul, 0.01)

    today_from, now = interval(m, 'reward.today')
    if today_from in chart:
        report.check('today == chart[today]',
                     sums['reward.today'], chart[today_from], 0.01)
    if today_from - DAY in chart:
        # Поля API считаются из разных источников и могут расходиться на
        # несколько процентов (наблюдалось до ~6% у XEL). Проверка ловит
        # ошибки делителя — они дают разницу в разы.
        report.check('yesterday ≈ chart[yesterday]',
                     sums['reward.yesterday'], chart[today_from - DAY], 10)

    # «7 дней» — скользящее окно; сверяем с днями графика, пропорционально
    # учитывая неполный первый день. Только если график покрывает окно.
    week_from, week_to = interval(m, 'reward.last_7_days')
    first_day = week_from - week_from % DAY
    if first_day in chart and sums['reward.last_7_days'] > 0:
        part = 1 - (week_from - first_day) / DAY
        week = chart[first_day] * part + sum(
            v for day, v in chart.items() if first_day < day < week_to)
        report.check('7d ≈ sum(chart over window)',
                     sums['reward.last_7_days'], week, 5)

    if m['coinsPerDay'] > 0 and sums['reward.last_24_hours'] > 0:
        ratio = sums['reward.last_24_hours'] / m['coinsPerDay']
        # Факт против прогноза пула. Реальная дисперсия большая: у монет с
        # редкими блоками (ERG) и у майнеров, начавших недавно, бывало 0.05×.
        # Проверка ловит только ошибку делителя — она дала бы 1e-8…1e-9 или 1e8…1e9.
        report.flag(f'24h / coinsPerDay = {ratio:.2f} (без ошибки делителя)',
                    1e-3 < ratio < 1e3)

    workers = m['workers'] if isinstance(m['workers'], dict) else {}
    if workers:
        report.check('sum(worker hr) == curHashrate',
                     sum(w['hr'] for w in workers.values()), m['curHashrate'], 2)
        report.check('online workers == workersOnline',
                     sum(not w['offline'] for w in workers.values()),
                     m['workersOnline'], 0)

    rewards = m.get('rewards') or []
    hour_from, _ = interval(m, 'reward.last_60_minutes')
    if rewards and rewards[-1]['timestamp'] < hour_from:
        hour = sum(r['reward'] for r in rewards if r['timestamp'] >= hour_from)
        report.check('sum(rewards, 1h) == last_60_minutes',
                     hour / mul, sums['reward.last_60_minutes'], 3)

    print(f'    баланс {m["pendingBalance"]} → ${m["pendingBalance"] * price:.2f}; '
          f'в день {m["coinsPerDay"]} → ${m["coinsPerDay"] * price:.2f}')


def audit_pool(report, pool):
    s, b = get(f'/stats/{pool}'), get(f'/blocks/{pool}')['blocks']
    mulr = float(s['coinMulR'])
    print(f'  pool [{pool}] coinMulR={mulr:g}')
    rewards = [float(x['reward']) / mulr
               for x in b['matured'] if float(x.get('reward') or 0) > 0]
    if rewards:
        report.check('avg(block reward / coinMulR) ~ blocks.avgReward',
                     sum(rewards) / len(rewards), float(b['avgReward']), 25)
    luck = b.get('luck') or {}
    report.flag('luck ≤ 1 ⇔ lucky: ' + ', '.join(
        f'{k}:{v["luck"]}' for k, v in luck.items()),
        all((v['luck'] <= 1) == v['lucky'] for v in luck.values()))


def median_active_miner(pool):
    miners = get(f'/miners/{pool}')['miner']['miners']
    if not miners:
        return None
    return sorted(miners, key=lambda k: miners[k]['hr'])[len(miners) // 2]


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument('wallets', nargs='+')
    parser.add_argument('--pools', nargs='+', default=DEFAULT_POOLS)
    parser.add_argument('--no-active', action='store_true',
                        help='не проверять случайных активных майнеров пула')
    args = parser.parse_args()

    report = Report()
    for wallet in args.wallets:
        print(f'== Кошелёк {wallet[:10]}… ==')
        for pool in args.pools:
            audit_miner(report, pool, wallet, 'wallet')
    if not args.no_active:
        print('== Активные майнеры (медианные по хешрейту) ==')
        for pool in args.pools:
            wallet = median_active_miner(pool)
            if wallet:
                audit_miner(report, pool, wallet, 'active')
    print('== Пулы ==')
    for pool in args.pools:
        audit_pool(report, pool)
    rates = get('/pools')['rates']
    print(f'== Валюта == 1 USD = {rates["rub"]} RUB, {rates["eur"]} EUR')

    print('\nИТОГ:', 'все проверки сошлись' if report.failures == 0
          else f'расхождений: {report.failures}')
    sys.exit(1 if report.failures else 0)


if __name__ == '__main__':
    main()
