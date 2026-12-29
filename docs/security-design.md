# MEP Project Intelligence — Security Design

**Status:** Phase 1 security baseline  
**Deployment:** Cloud  
**Data model:** Organisation tenancy with isolated project workspaces

## 1. Security objectives

- Prevent cross-organisation and cross-project data exposure.
- Restrict each user to explicitly assigned projects and permitted actions.
- Keep drawings and engineering files private.
- Maintain accountability for engineering changes and approvals.
- Protect credentials and AI service access.
- Support reliable backup, recovery and incident response.

## 2. Identity and authentication

- Use a managed authentication provider (Supabase Auth is the initial candidate).
- Support verified email sign-in and secure password reset.
- Require MFA for organisation administrators and privileged roles when supported.
- Use short-lived access tokens and secure session handling.
- Disable or revoke access promptly when a user leaves a project or organisation.
- Do not implement custom password storage.

## 3. Authorisation model

Use organisation membership plus project membership. A user must pass both checks before accessing project data.

Suggested project roles:
- Project MEP Head / Manager: project-wide engineering administration.
- MEP Engineer: assigned discipline workflows.
- PMC / Consultant Reviewer: review and comment permissions.
- QA/QC Engineer: inspection and quality workflows.
- Commissioning Engineer: testing and commissioning workflows.
- Contractor: limited assigned submissions and assigned issue closures.
- Client: approved read-only visibility.

Role names alone are not sufficient: define explicit permissions for read, create, update, submit, review, approve, close, export and administer.

## 4. Database enforcement

- Enable PostgreSQL RLS on all tenant/project tables.
- Derive the authenticated user from the verified session, not a client-supplied user ID.
- Check active organisation and project membership in policies or trusted database functions.
- Enforce same-project relationships for foreign keys and referenced records.
- Deny access by default.
- Test direct API calls, guessed UUIDs, modified project IDs and unauthorised exports.

## 5. File security

- Store drawings, BOQs, specifications, site photographs and reports in private storage buckets.
- Issue short-lived signed download URLs only after project access checks.
- Validate file type, file size and upload permissions.
- Keep document metadata and revision history in the database.
- Do not store confidential project files in the public GitHub repository or public GitHub Pages.
- Scan uploaded files where a suitable scanning service is available.
- Define retention and deletion rules with the organisation.

## 6. Secrets and API security

- Frontend may contain only public client configuration intended for browser use.
- Never expose database service-role keys, AI provider keys or privileged secrets in JavaScript bundles, GitHub commits or browser storage.
- Route privileged actions and AI calls through trusted server-side functions.
- Validate inputs server-side and rate-limit sensitive endpoints.
- Keep development, test and production environments separate.

## 7. AI safety and approval

AI output is advisory unless a specific low-risk automation has been explicitly enabled.

Automatic assistance may include summarisation, classification suggestions and draft generation. Human approval is mandatory for design/material approvals, safety decisions, technical acceptance, NCR closure, commissioning certification and destructive data actions.

- Keep source file and revision references for AI outputs.
- Mark generated content as AI-assisted.
- Require user confirmation before creating or changing critical records.
- Log automation actor, trigger, proposed action, approval and result.
- Do not allow uploaded documents to override system or application instructions.
- Treat document text as untrusted content.

## 8. Audit and monitoring

Record important create, update, submit, review, approval, close, export and permission changes with actor, project, entity, action and timestamp. Audit logs should be append-only for ordinary application roles.

Monitor authentication failures, permission denials, unusual exports, failed uploads and automation errors.

## 9. Backup and recovery

- Configure managed database backups and confirm retention for the chosen hosting tier.
- Define recovery point and recovery time objectives before production.
- Test restoration periodically.
- Keep an export path for project records and document metadata.
- Encrypt data in transit and at rest using platform-supported controls.
- Document incident response and access revocation procedures.

## 10. Pre-production security acceptance

- Cross-project read/write tests fail as expected.
- Cross-organisation access tests fail.
- Contractor role cannot approve restricted records.
- Private files cannot be downloaded without project permission.
- No privileged secrets appear in frontend bundles or repository history.
- AI critical actions require human approval.
- Audit records are generated for sensitive actions.
- Backup restoration is tested in a non-production environment.
