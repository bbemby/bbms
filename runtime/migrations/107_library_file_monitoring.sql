-- Existing libraries keep their current monitoring behavior.
ALTER TABLE libraries
    ADD COLUMN IF NOT EXISTS file_monitor_enabled BOOLEAN NOT NULL DEFAULT TRUE;
