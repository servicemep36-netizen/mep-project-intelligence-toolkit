# Supabase development backend

This folder contains the Phase 1 database migration for MEP Project Intelligence.

## Important safety boundary
Apply this migration only to a new, empty **development** Supabase project. Do not apply it to the current prototype, a production database, or any database containing project records. Review the SQL and test the policies before real project data is introduced.

## What the migration creates
- Organisation and profile tables
- Organisation and project memberships
- Project master
- Standard MEP discipline catalog and project discipline configuration
- Systems and equipment
- Document metadata
- Technical issues and interface register
- Audit history foundation
- Row Level Security (RLS) policies and access helper functions

## Apply using Supabase
1. Create a separate Supabase development project.
2. Open its SQL Editor.
3. Review `migrations/202612290001_phase1_foundation.sql`.
4. Run it only after confirming the project is new and empty.
5. Verify the tables, indexes, functions and RLS policies.
6. Do not add a service-role key to the browser application.

## Still required before production
- Automated cross-project and cross-organisation security tests
- Invitation and first-organisation-owner provisioning workflow
- Storage bucket and project-scoped file policies
- Server-side audit event writer
- Role-specific permissions beyond the initial manager/member baseline
- Backup and restore test
- Production review and data-residency decision
