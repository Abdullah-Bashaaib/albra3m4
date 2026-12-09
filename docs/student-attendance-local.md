# Student attendance: local first
- From the manager menu, **حضور الطلاب** reads the school's roster already cached
  from **إدارة الطلاب**. The roster is not fetched from Firestore by this screen.
- Opening a new day marks no one present by default. Save creates or replaces
  one SQLite row per school, manager account, student and calendar day. Editing
  a day updates the same row. A success message requires a successful write.
- Results are local to this device and the manager account that saved them.
  They are not shared with teachers, other managers or other devices. The
  existing general student cache has no school field; verify the roster for
  the school before using attendance, and do not use this as a multi-school
  workflow on a shared device.
- Schema 8 adds a table without migrating or deleting existing records.

## Before Firestore synchronization
1. Obtain the active Firestore rules for the existing project; do not replace
   them with a snippet. Review permissions for user roles and affected flows.
2. Establish server-verifiable school ownership for eligible students and a
   scoped roster/cache. Do not assign ownership of old rows by guessing.
3. In a staging environment, confirm correct-school staff access and denial
   when a nonauthorized account, school or role is used. Test a repeated save
   and updating separate days. Only then enable synchronization.
