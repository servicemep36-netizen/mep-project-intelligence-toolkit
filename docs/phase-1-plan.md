# MEP Project Intelligence — Phase 1 Implementation Plan

**Status:** Approved planning baseline  
**Deployment target:** Cloud application  
**Project isolation:** Isolated project records  
**AI mode:** Assistance plus controlled automation

## 1. Objective

Build the secure multi-user foundation for a project-wise MEP engineering platform while preserving the current GitHub Pages prototype and its browser-held records.

## 2. Phase 1 deliverables

1. Repository and prototype protection.
2. React + TypeScript application scaffold in a separate application directory.
3. Cloud backend environment and PostgreSQL schema.
4. Authentication and user profile.
5. Organisation membership and project membership.
6. Project Master.
7. Configurable project disciplines.
8. Project systems and equipment register.
9. Project MEP dashboard.
10. MEP Technical Issue Register.
11. Initial cross-discipline Interface Register.
12. Audit history.
13. Legacy JSON import and validation utility.
14. Automated tests for project isolation and core workflows.

## 3. Work packages and sequence

### WP0 — Repository protection
- Confirm default branch and current live commit.
- Create a dedicated development branch.
- Keep production index.html unchanged.
- Keep the existing project-scope document unchanged during the architecture stage.
- Record baseline commit and file hashes.
- Do not enable a new production deployment from the development branch.

### WP1 — Application scaffold
- Create app/ using React and TypeScript.
- Add environment-specific configuration examples without real secrets.
- Add linting, formatting and basic test setup.
- Keep application deployment separate from current GitHub Pages site.

### WP2 — Cloud foundation
- Create separate development and production backend environments.
- Configure authentication.
- Apply database migrations.
- Enable RLS before connecting real project data.
- Create private storage buckets and access policies.
- Store privileged keys only in server-side secrets.

### WP3 — Project and access foundation
- Organisation workspace.
- Organisation membership.
- Project Master.
- Project membership and role permissions.
- Project archive/restore behaviour.

### WP4 — MEP master data
- Standard discipline catalog.
- Project-wise discipline configuration.
- System hierarchy.
- Equipment register and unique project equipment tags.

### WP5 — Engineering workflows
- MEP dashboard.
- Technical Issue Register with wing, floor, responsible party/person, indent date, expected delivery, target closure, priority and status.
- Initial Integration / Interface Register.
- Links to project systems, equipment and document metadata.

### WP6 — Traceability
- Audit logs for critical actions.
- CSV export.
- Permission-aware project reporting.
- Error handling and validation.

### WP7 — Legacy migration
- Obtain a verified JSON export from the actual browser containing localStorage records.
- Preserve the original file unchanged.
- Validate structure and counts.
- Map legacy numeric IDs to new UUIDs.
- Import into a test project first.
- Make imports idempotent.
- Compare all records and references.
- Do not overwrite cloud data silently.

## 4. Acceptance criteria

- Users can authenticate and sign out.
- A user can see only assigned projects.
- Project A users cannot read or modify Project B records through UI or direct API calls.
- Project disciplines can be enabled/disabled without deleting historical records.
- Equipment is linked to a project, discipline and system.
- Issues retain existing fields and support engineering references.
- Interfaces link source and target disciplines/systems.
- Critical changes create audit events.
- CSV export respects project permissions.
- Legacy migration preserves project and issue content, including MEP-005, with no duplicates.
- Current live prototype remains available and unchanged during development.

## 5. Test strategy

### Unit tests
- Validation rules.
- Status transitions.
- Issue reference generation.
- Date and closure alert calculation.
- Legacy JSON parsing.

### Integration tests
- Project creation.
- Membership assignment.
- Discipline configuration.
- Equipment and issue creation.
- Interface linking.
- Audit log generation.

### Security tests
- Cross-project access denial.
- Cross-organisation access denial.
- Role-specific action denial.
- Private storage access denial.
- No privileged secrets in client code.

### Migration tests
- Import same backup twice without duplicates.
- Preserve legacy fields and IDs in mapping.
- Reject invalid rows with an error report.
- Verify record counts and content hashes where applicable.

## 6. Deployment and release

- Development branch and development backend first.
- Preview deployment for internal testing.
- Production backend and deployment only after security and acceptance tests.
- Do not point the existing GitHub Pages production URL at the new app until explicit migration approval.
- Keep the legacy application accessible during pilot and rollback window.

## 7. Dependencies and decisions still required

Before production implementation, confirm:
- Cloud provider account and billing owner.
- Preferred database region and data residency requirements.
- Organisation and project membership model.
- User invitation and contractor access policy.
- Backup retention and recovery objectives.
- AI provider, data handling and retention terms.
- Expected user count, file volume and storage needs.

## 8. Definition of done

Phase 1 is complete only when the cloud application passes functional, project-isolation, migration and backup/restore acceptance tests. A visually complete dashboard alone is not sufficient.
