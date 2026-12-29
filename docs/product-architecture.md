# MEP Project Intelligence — Product Architecture

**Status:** Phase 1 design baseline  
**Deployment decision:** Cloud  
**Data model:** Isolated project records with reusable engineering master definitions  
**AI behaviour:** Assistance plus controlled automation with human approval for critical actions

## 1. Product definition

MEP Project Intelligence is a project-wise, multi-user MEP Engineering Lifecycle Platform. It serves site MEP engineers, MEP managers, consultants, PMC teams, QA/QC engineers, contractors and commissioning professionals.

The project is the workspace boundary. MEP engineering workflows are the product. It is not a generic construction project-control application.

## 2. Product principles

1. Project-wise isolation: every project-specific record belongs to exactly one project.
2. Engineering-first: navigation and workflows are organised around MEP disciplines, systems, equipment and interfaces.
3. Traceability: technical records link to responsible parties, source documents, revisions, evidence and audit history.
4. Configurable disciplines: projects enable only applicable disciplines and systems.
5. Human accountability: AI can assist and automate approved low-risk tasks, but critical engineering decisions remain human-approved.
6. Incremental migration: the current GitHub Pages prototype remains available while the cloud application is built and validated separately.

## 3. Product hierarchy

- Organisation workspace
  - Users and organisation membership
  - Projects
    - Project membership and role
    - Project MEP dashboard
    - Enabled disciplines
      - Systems
        - Equipment
    - Design and document registers
    - Technical issues and RFIs
    - Cross-discipline interface register
    - Quality and inspection
    - Testing and commissioning
    - Handover and asset records

The Phase 1 implementation establishes the organisation, project, discipline, system, equipment, technical issue and interface foundations. Later phases extend the same model.

## 4. Primary application areas

### Portfolio
A permitted user sees only projects they are authorised to access. Portfolio summaries aggregate permitted project data without weakening project-level access controls.

### Project MEP workspace
Each project has its own dashboard, team, enabled disciplines, systems, equipment, engineering registers and reports.

### Engineering modules
1. Project MEP dashboard
2. Design and drawing management
3. MEP integration and interface management
4. Equipment and technical submittals
5. BOQ, materials and procurement coordination
6. Execution and quality
7. Technical issues and RFI
8. Testing and pre-commissioning
9. Integrated systems testing and commissioning
10. Handover and asset management
11. MEP reports and analytics
12. AI MEP engineering assistant

## 5. Phase 1 scope

- Cloud authentication and user profile
- Organisation and project membership
- Project master
- Project-wise discipline configuration
- System master
- Equipment register
- MEP dashboard
- Technical issue register
- Initial interface register
- Audit history
- Legacy JSON migration and validation

Out of scope for Phase 1: full drawing markup, advanced BIM clash detection, automated design approval, full procurement/ERP integration, statutory certification and autonomous engineering decisions.

## 6. User roles

Roles are scoped by organisation and project, not inferred from a global username:
- Organisation Owner / Administrator
- Project MEP Head / Manager
- MEP Engineer
- PMC / Consultant Reviewer
- QA/QC Engineer
- Commissioning Engineer
- Contractor
- Client / Read-only Reviewer

Permissions must be configurable and enforced by the backend and database.

## 7. AI operating model

### Assistance
AI can summarise documents, classify observations, draft comments, suggest dependencies and prepare reports. Outputs must identify their source and be labelled as suggestions.

### Controlled automation
Automation can create draft records, route reminders and perform explicitly permitted low-risk actions. Approval is required for critical status changes and engineering decisions.

AI must not independently approve designs or materials, certify safety, close critical nonconformities, or declare commissioning complete.

## 8. Product success measures

- No cross-project data exposure
- Complete traceability for engineering issues and interfaces
- Project-specific discipline configuration
- Successful migration of legacy records without duplication
- Usable workflows for site and consultant roles
- Clear audit history for critical actions

## 9. Evolution

Phase 1 establishes the data and access foundation. Later phases add drawing/document workflows, submittals, quality, commissioning, handover, analytics and deeper AI document intelligence.
