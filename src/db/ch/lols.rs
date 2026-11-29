//! `lols_daily_stats`: per-day counts of the spam checker's requests to lols.bot.

use super::*;
use crate::lols::LolsDailyStats;

impl ClickhouseDb {
    pub async fn write_lols_daily_stats(&self, row: &LolsDailyStats) -> DbResult<()> {
        Ok(insert_rows(
            &self.ch,
            "lols_daily_stats_buffer",
            std::slice::from_ref(row),
        )
        .await?)
    }
}
