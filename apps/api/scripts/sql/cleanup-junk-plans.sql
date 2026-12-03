-- Removes test / junk scheme enrolments (e.g. "hj", "uvu", "Crest — Customer")
-- that have NO money attached. Plans with any contribution are never touched.
--
-- NOT run automatically. Review step 1 output, then run step 2 inside the
-- same transaction. Take a backup first:  pg_dump -t goals -t contributions ...
--
-- Display-side, the API already shows "<Scheme> · <Mon YYYY>" instead of junk
-- names (src/modules/goals/goal_name.ts), so this is cleanup, not a hotfix.

BEGIN;

-- 1. Preview candidates.
SELECT g.id, g.name, g.scheme_type, g.status, g.created_at, u.phone
FROM goals g
JOIN users u ON u.id = g.user_id
WHERE (
        g.name ~* '\s[—–-]\s*customer\s*$'
     OR length(regexp_replace(lower(g.name), '[^a-z]', '', 'g')) < 3
     OR regexp_replace(lower(g.name), '[^a-z]', '', 'g') !~ '[aeiouy]'
     OR lower(g.name) IN ('uvu', 'test', 'asdf', 'qwerty', 'abc', 'xyz')
      )
  AND NOT EXISTS (SELECT 1 FROM contributions c WHERE c.goal_id = g.id)
ORDER BY g.created_at;

-- 2. After reviewing, cancel them (reversible — status only):
-- UPDATE goals SET status = 'cancelled', updated_at = now()
-- WHERE id IN (<ids from step 1>);

ROLLBACK; -- change to COMMIT once step 2 is uncommented and verified
