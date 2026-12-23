-- Preserve existing credentials and their metadata. Only their storage format
-- changes; clients keep the same bearer values. The prefix prevents rehashing.
ALTER TABLE api_keys ALTER COLUMN key TYPE VARCHAR(80);
ALTER TABLE access_tokens ADD COLUMN IF NOT EXISTS expires_at TIMESTAMPTZ;

UPDATE access_tokens
SET token='sha256:' || encode(sha256(convert_to(token,'UTF8')),'hex')
WHERE token NOT LIKE 'sha256:%';

UPDATE api_keys
SET key='sha256:' || encode(sha256(convert_to(key,'UTF8')),'hex')
WHERE key NOT LIKE 'sha256:%';

-- Existing sessions retain their previous lifetime (NULL); expiry is assigned
-- only when a new session is created. Do not advance users.security_revision.

INSERT INTO system_config(key,value)
SELECT 'security_setup_complete','true' WHERE EXISTS (SELECT 1 FROM users)
ON CONFLICT (key) DO NOTHING;
