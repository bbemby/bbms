CREATE TABLE IF NOT EXISTS scrape_match_log (
    id           BIGSERIAL PRIMARY KEY,
    item_id      UUID NOT NULL REFERENCES items(id) ON DELETE CASCADE,
    task_type    VARCHAR(40) NOT NULL,
    outcome      VARCHAR(20) NOT NULL,
    decided_by   VARCHAR(20) NOT NULL,
    provider     VARCHAR(40),
    provider_id  VARCHAR(80),
    score        REAL,
    threshold    REAL,
    matched_query TEXT,
    detail       JSONB,
    created_at   TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_scrape_match_log_item ON scrape_match_log(item_id, created_at DESC, id DESC);
CREATE INDEX IF NOT EXISTS idx_scrape_match_log_age ON scrape_match_log(created_at);
