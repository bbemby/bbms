-- Give still-valid administrator sessions the longer idle window on upgrade.
-- Expired sessions remain expired; revoked sessions are never recreated.
UPDATE access_tokens t
SET expires_at=GREATEST(t.expires_at,NOW()+INTERVAL '90 days')
FROM users u
WHERE t.user_id=u.id AND u.is_admin AND NOT u.is_disabled
  AND t.expires_at>NOW();
