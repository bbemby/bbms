CREATE TABLE ingest_filter_cases (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    library_id UUID NOT NULL REFERENCES libraries(id) ON DELETE CASCADE,
    media_path TEXT NOT NULL,
    item_id UUID REFERENCES items(id) ON DELETE SET NULL,
    status TEXT NOT NULL CHECK (status IN ('waiting', 'blocked', 'passed', 'allowed')),
    hidden BOOLEAN NOT NULL DEFAULT FALSE,
    evidence JSONB NOT NULL,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    allowed_at TIMESTAMPTZ,
    allowed_by TEXT,
    UNIQUE (library_id, media_path)
);

CREATE INDEX idx_ingest_filter_cases_hidden_item ON ingest_filter_cases (item_id)
    WHERE hidden AND item_id IS NOT NULL;
CREATE INDEX idx_ingest_filter_cases_library_updated ON ingest_filter_cases (library_id, updated_at DESC, id DESC);
