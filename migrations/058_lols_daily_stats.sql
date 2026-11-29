-- lols.bot requests are no longer kept one by one: each request is inserted
-- as a one-request row through lols_daily_stats_buffer, and the engine folds
-- them into per-day totals. Read with sum()/max() GROUP BY day, endpoint.
CREATE TABLE IF NOT EXISTS telegram_user_bot.lols_daily_stats
(
    `day` Date COMMENT 'UTC day of the requests.',
    `endpoint` LowCardinality(String) COMMENT '`account` (api.lols.bot/account) or `banlist` (lols.bot/spam/banlist.txt).',
    `requests` SimpleAggregateFunction(sum, UInt64) COMMENT 'Requests made.',
    `failures` SimpleAggregateFunction(sum, UInt64) COMMENT 'Requests that gave no usable answer.',
    `no_response` SimpleAggregateFunction(sum, UInt64) COMMENT 'Failures with no HTTP response (timeout, connection error).',
    `banned` SimpleAggregateFunction(sum, UInt64) COMMENT 'API answers that said banned.',
    `duration_ms_sum` SimpleAggregateFunction(sum, UInt64) COMMENT 'Total request time, divide by requests for the mean.',
    `duration_ms_max` SimpleAggregateFunction(max, UInt32) COMMENT 'Slowest request.',
    `ids_max` SimpleAggregateFunction(max, UInt32) COMMENT 'Most ids in a downloaded banlist.'
)
ENGINE = AggregatingMergeTree
ORDER BY (endpoint, day);

CREATE TABLE IF NOT EXISTS telegram_user_bot.lols_daily_stats_buffer AS telegram_user_bot.lols_daily_stats
ENGINE = Buffer(
    'telegram_user_bot',
    lols_daily_stats,
    1,
    10, 60,
    100, 10000,
    65536, 10485760
);

-- Fold the per-request log into the daily table, then drop it.
INSERT INTO telegram_user_bot.lols_daily_stats
SELECT
    toDate(ts) AS day,
    endpoint,
    count() AS requests,
    countIf(NOT success) AS failures,
    countIf(NOT success AND status = 0) AS no_response,
    countIf(banned = true) AS banned,
    sum(toUInt64(duration_ms)) AS duration_ms_sum,
    max(duration_ms) AS duration_ms_max,
    max(ids) AS ids_max
FROM telegram_user_bot.lols_requests
WHERE (SELECT count() FROM telegram_user_bot.lols_daily_stats) = 0
GROUP BY day, endpoint;

DROP TABLE IF EXISTS telegram_user_bot.lols_requests;
