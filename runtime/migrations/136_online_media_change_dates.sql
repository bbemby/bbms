ALTER TABLE online_media_playables
  ADD COLUMN IF NOT EXISTS updated_at TIMESTAMPTZ;

ALTER TABLE online_media_libraries
  ADD COLUMN IF NOT EXISTS updated_at TIMESTAMPTZ;

CREATE TABLE IF NOT EXISTS online_media_display_preferences (
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  item_id UUID NOT NULL,
  client TEXT NOT NULL,
  preferences JSONB NOT NULL,
  PRIMARY KEY (user_id, item_id, client)
);
