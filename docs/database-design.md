# MEP Project Intelligence — Database Design

**Status:** Phase 1 logical schema proposal  
**Candidate platform:** PostgreSQL managed through Supabase  
**Key rule:** project-specific records are isolated by project and protected by database-level row-level security (RLS).

## 1. Data boundaries

- Organisation: tenant and billing/security boundary.
- User: authenticated identity.
- Organisation membership: user's role in an organisation.
- Project: engineering workspace within an organisation.
- Project membership: user's role and access in one project.
- Project-specific records: must include organisation_id and project_id where applicable.

Do not rely on frontend filtering for security. RLS policies and server-side validation must enforce access.

## 2. Core tables

### organisations
- id (UUID, primary key)
- name
- created_at, updated_at

### profiles
- user_id (UUID, primary key; references auth user)
- display_name
- created_at, updated_at

### organisation_members
- id
- organisation_id
- user_id
- role
- status
- created_at
- Unique organisation_id + user_id

### projects
- id
- organisation_id
- project_code
- name
- project_type
- location
- client_name (optional)
- consultant_name (optional)
- contractor_name (optional)
- status
- created_by
- created_at, updated_at, archived_at (nullable)
- Unique organisation_id + project_code

### project_members
- id
- organisation_id
- project_id
- user_id
- role
- status
- created_at
- Unique project_id + user_id

### discipline_catalog
Reusable standard definitions such as HVAC, Electrical, Plumbing & Public Health, Fire Fighting, Fire Alarm, BMS, ELV & ICT, Lifts & Escalators, Medical Gas, STP/WTP, Solar/Renewable and Special Systems.

- id
- code (unique)
- name
- description
- is_active

### project_disciplines
- id
- organisation_id
- project_id
- discipline_id
- enabled
- configured_by
- created_at, updated_at
- Unique project_id + discipline_id

### systems
- id
- organisation_id
- project_id
- project_discipline_id
- parent_system_id (nullable)
- code
- name
- description
- status
- created_at, updated_at
- Unique project_id + code

### equipment
- id
- organisation_id
- project_id
- project_discipline_id
- system_id
- equipment_tag
- equipment_type
- description
- location_reference (wing/floor/room/area)
- manufacturer (nullable)
- model (nullable)
- capacity_text (nullable; retain units and source context)
- status
- created_at, updated_at
- Unique project_id + equipment_tag

### technical_issues
- id
- organisation_id
- project_id
- reference_code
- discipline_id (nullable)
- system_id (nullable)
- equipment_id (nullable)
- wing (nullable)
- floor (nullable)
- observation
- responsible_party (nullable)
- responsible_person (nullable)
- indent_date (nullable)
- expected_delivery_date (nullable)
- target_closure_date (nullable)
- priority
- status
- source_document_id (nullable; FK added after documents table)
- created_by
- created_at, updated_at, closed_at (nullable)
- Unique project_id + reference_code

### interface_register
- id
- organisation_id
- project_id
- reference_code
- title
- description
- source_discipline_id
- target_discipline_id
- source_system_id (nullable)
- target_system_id (nullable)
- related_equipment_id (nullable)
- responsible_party (nullable)
- status
- priority
- target_date (nullable)
- evidence_document_id (nullable)
- created_by
- created_at, updated_at, closed_at (nullable)
- Unique project_id + reference_code

### documents (Phase 1 metadata foundation)
- id
- organisation_id
- project_id
- document_number
- title
- document_type
- discipline_id (nullable)
- revision
- status
- storage_path (private bucket object key; nullable until upload)
- uploaded_by
- created_at, updated_at
- Unique project_id + document_number + revision

### audit_logs
- id
- organisation_id
- project_id (nullable for organisation-level events)
- actor_user_id
- entity_type
- entity_id
- action
- before_data (JSONB; minimise sensitive content)
- after_data (JSONB; minimise sensitive content)
- created_at

## 3. Relationships

- Organisation has many projects and organisation members.
- Project has many project members, project disciplines, systems, equipment, issues, interfaces and documents.
- Project discipline links a project to a reusable discipline definition.
- System belongs to a project discipline and may have a parent system.
- Equipment belongs to a project, discipline and system.
- Issues and interfaces may reference systems, equipment and documents.
- Audit events are append-only to normal application users.

## 4. Isolation and RLS requirements

1. Enable RLS on every tenant/project table.
2. A user must be an active organisation member and active project member to read project records.
3. Writes require a role-specific permission in the same project.
4. Validate that referenced system, equipment, document and discipline records belong to the same project and organisation.
5. Never trust organisation_id or project_id supplied by the browser without checking membership and relationships.
6. Private document storage paths must be checked against project membership.
7. Service-role credentials must never be shipped to the frontend.
8. Test cross-project reads, writes, updates, deletes and storage access with separate test users.

## 5. Shared engineering masters

The discipline catalog is global reusable reference data. Project-specific enabled disciplines and system definitions are stored separately. Do not share project documents, equipment, issues, approvals or interface records across projects.

## 6. Data quality

- Use UUID primary keys.
- Use timestamps in UTC; render in the user's local timezone.
- Use controlled status and priority values.
- Store capacity and engineering quantities with explicit units.
- Preserve original document revisions.
- Add database constraints and indexes for project_id, organisation_id, status, discipline_id and target dates.
- Use soft archive for projects; use audited, permission-controlled deletion only where legally and operationally appropriate.

## 7. Migration compatibility

Legacy JSON IDs are not production primary keys. Maintain a migration mapping table or import log linking legacy project/issue IDs to new UUIDs. Import must be idempotent, validate references, report rejected rows and never silently overwrite existing cloud records.
