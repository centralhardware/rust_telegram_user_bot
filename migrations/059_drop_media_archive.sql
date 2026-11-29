-- The S3 media archiver is gone: drop its lookup table and the columns only
-- its `file_uploaded` rows filled. Those rows stay, still naming the message
-- and the file's type, name and size.
--
-- The Buffer is a copy of the table's columns, so it is dropped and created
-- again around the ALTER, as in 054.

DROP TABLE IF EXISTS telegram_user_bot.media_files;

DROP TABLE IF EXISTS telegram_user_bot.events_log_buffer;

ALTER TABLE telegram_user_bot.events_log
    DROP COLUMN IF EXISTS sha256,
    DROP COLUMN IF EXISTS s3_bucket,
    DROP COLUMN IF EXISTS s3_key;

CREATE TABLE telegram_user_bot.events_log_buffer AS telegram_user_bot.events_log
ENGINE = Buffer(
    'telegram_user_bot',
    events_log,
    1,
    10, 60,
    100, 10000,
    65536, 10485760
);
