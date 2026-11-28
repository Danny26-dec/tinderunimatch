# Roles and authorization in MatchU

MatchU currently has exactly two roles:

- `estudiante` (user)
- `administrador`

An administrator view is available only when the verified Firebase token has the exact role claim `administrador` and the current `staff/{uid}` record is active with that same role. Backend services repeat this check before privileged operations. Firestore rules require the same exact role on both the token and staff record. No unrecognized value is normalized or migrated into an administrator role.

Students retain the student view. Unknown, missing, or stale claims do not unlock administrative views, services, or Firestore queries. A stale role claim must be reviewed and regularized by an authorized project operator; this local code change does not modify Firebase Authentication claims, staff records, permissions, or any production data.

Historical QA and release documents are retained as records of earlier work. References there to prior role names describe historical system behavior only; they do not represent current roles or authorization paths. The explicitly marked negative security tests use an old claim value only to prove it is rejected.
