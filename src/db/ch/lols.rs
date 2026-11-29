//! `lols_daily_stats`: per-day counts of the spam checker's requests to lols.bot.

use super::*;
use crate::lols::LolsDailyStats;

impl ClickhouseDb {
    pub async fn write_lols_daily_stats(&self, rows: &[LolsDailyStats]) -> DbResult<()> {
        Ok(insert_rows(&self.ch, "lols_daily_stats", rows).await?)
    }
}
