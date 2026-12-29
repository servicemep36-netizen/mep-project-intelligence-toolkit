# Supabase development backend

This folder contains the Phase 1 database migration for MEP Project Intelligence.

## Free development setup
Use the Supabase Free plan for development. The current official limits include two active free projects, 500 MB database, 1 GB storage, 50,000 monthly active users and 5 GB egress. Free projects may pause after a week of low activity and automatic backups are not included. Confirm current limits on https://supabase.com/pricing before creating the project.

Preferred region: **South Asia (Mumbai), ap-south-1**. Region selection is permanent; a move requires a new project and migration.

## Important safety boundary
Apply the migration only to a new, empty development project. Do not apply it to the current prototype, a production database, or any database containing project records. Review the SQL and test the policies before real project data is introduced.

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
1. Create a separate Supabase Free project.
2. Choose South Asia (Mumbai), ap-south-1.
3. Open its SQL Editor.
4. Review `migrations/202612290001_phase1_foundation.sql`.
5. Run it only after confirming the project is new and empty.
6. Verify the tables, indexes, functions and RLS policies.
7. Sign in through the application, then call the authenticated RPC
   `create_my_organisation('MEP Project Intelligence')` once to create the
   first organisation and assign the signed-in user as its owner. The function
   derives the owner from `auth.uid()`; never pass a user ID from the browser.
8. Create projects through the authenticated RPC
   `create_my_project(org_id, project_code, project_name, project_type, location)`.
   It checks organisation-admin rights and adds the creator as project admin in
   the same transaction. Do not create project rows directly from the client.
9. Do not add a service-role key to the browser application.

## Local app connection
1. Copy `app/.env.example` to `app/.env.local`.
2. Set only the Project URL and public anon/publishable key.
3. Never add service-role keys, database passwords or AI provider secrets to browser environment variables or Git.
4. Run the app locally using the instructions in `app/README.md`.

## Still required before production
- Automated cross-project and cross-organisation security tests
- Invitation workflow (organisation and project bootstrap RPCs are implemented
  but still need integration/UI testing)
- Storage bucket and project-scoped file policies
- Server-side audit event writer
- Role-specific permissions beyond the initial manager/member baseline
- Backup and restore test
- Production review and data-residency decision
