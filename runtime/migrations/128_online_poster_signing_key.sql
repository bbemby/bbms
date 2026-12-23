INSERT INTO system_config (key, value)
VALUES ('security_online_poster_signing_key', replace(gen_random_uuid()::text || gen_random_uuid()::text, '-', ''))
ON CONFLICT (key) DO NOTHING;
