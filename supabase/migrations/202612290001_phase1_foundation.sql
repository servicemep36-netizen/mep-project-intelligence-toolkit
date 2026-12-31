-- MEP Project Intelligence: Phase 1 cloud foundation
-- Apply to a NEW Supabase development project only.
-- Never apply to production or a database containing existing records without review/backups.

create extension if not exists pgcrypto;

-- ---------- Common helpers ----------
create or replace function public.set_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

create table if not exists public.organisations (
  id uuid primary key default gen_random_uuid(),
  name text not null check (length(trim(name)) > 0),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.profiles (
  user_id uuid primary key references auth.users(id) on delete cascade,
  display_name text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.organisation_members (
  id uuid primary key default gen_random_uuid(),
  organisation_id uuid not null references public.organisations(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  role text not null check (role in ('owner','admin','member')),
  status text not null default 'active' check (status in ('invited','active','suspended')),
  created_at timestamptz not null default now(),
  unique (organisation_id, user_id)
);

create table if not exists public.projects (
  id uuid primary key default gen_random_uuid(),
  organisation_id uuid not null references public.organisations(id) on delete restrict,
  project_code text not null,
  name text not null check (length(trim(name)) > 0),
  project_type text,
  location text,
  client_name text,
  consultant_name text,
  contractor_name text,
  status text not null default 'active' check (status in ('planning','active','on_hold','handover','completed','archived')),
  created_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  archived_at timestamptz,
  unique (organisation_id, project_code),
  unique (id, organisation_id)
);

create table if not exists public.project_members (
  id uuid primary key default gen_random_uuid(),
  organisation_id uuid not null,
  project_id uuid not null,
  user_id uuid not null references auth.users(id) on delete cascade,
  role text not null check (role in ('project_admin','mep_manager','mep_engineer','consultant_reviewer','qa_qc','commissioning','contractor','client_viewer')),
  status text not null default 'active' check (status in ('invited','active','suspended')),
  created_at timestamptz not null default now(),
  unique (project_id, user_id),
  foreign key (project_id, organisation_id) references public.projects(id, organisation_id) on delete cascade
);

create table if not exists public.discipline_catalog (
  id uuid primary key default gen_random_uuid(),
  code text not null unique,
  name text not null,
  description text,
  is_active boolean not null default true,
  display_order integer not null default 100
);

create table if not exists public.project_disciplines (
  id uuid primary key default gen_random_uuid(),
  organisation_id uuid not null,
  project_id uuid not null,
  discipline_id uuid not null references public.discipline_catalog(id) on delete restrict,
  enabled boolean not null default true,
  configured_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (project_id, discipline_id),
  unique (id, project_id, organisation_id),
  foreign key (project_id, organisation_id) references public.projects(id, organisation_id) on delete cascade
);

create table if not exists public.systems (
  id uuid primary key default gen_random_uuid(),
  organisation_id uuid not null,
  project_id uuid not null,
  project_discipline_id uuid not null,
  parent_system_id uuid,
  code text not null,
  name text not null,
  description text,
  status text not null default 'active' check (status in ('active','inactive','commissioned','decommissioned')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (project_id, code),
  unique (id, project_id, organisation_id),
  foreign key (project_id, organisation_id) references public.projects(id, organisation_id) on delete cascade,
  foreign key (project_discipline_id, project_id, organisation_id)
    references public.project_disciplines(id, project_id, organisation_id) on delete restrict,
  foreign key (parent_system_id, project_id, organisation_id)
    references public.systems(id, project_id, organisation_id) on delete restrict
);

create table if not exists public.equipment (
  id uuid primary key default gen_random_uuid(),
  organisation_id uuid not null,
  project_id uuid not null,
  project_discipline_id uuid not null,
  system_id uuid,
  equipment_tag text not null,
  equipment_type text not null,
  description text,
  location_reference text,
  manufacturer text,
  model text,
  capacity_text text,
  status text not null default 'planned' check (status in ('planned','submitted','approved','installed','tested','commissioned','rejected','decommissioned')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (project_id, equipment_tag),
  unique (id, project_id, organisation_id),
  foreign key (project_id, organisation_id) references public.projects(id, organisation_id) on delete cascade,
  foreign key (project_discipline_id, project_id, organisation_id)
    references public.project_disciplines(id, project_id, organisation_id) on delete restrict,
  foreign key (system_id, project_id, organisation_id)
    references public.systems(id, project_id, organisation_id) on delete restrict
);

create table if not exists public.documents (
  id uuid primary key default gen_random_uuid(),
  organisation_id uuid not null,
  project_id uuid not null,
  document_number text not null,
  title text not null,
  document_type text not null,
  discipline_id uuid references public.discipline_catalog(id) on delete set null,
  revision text,
  status text not null default 'draft' check (status in ('draft','submitted','under_review','approved','rejected','superseded')),
  storage_path text,
  uploaded_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (project_id, document_number, revision),
  unique (id, project_id, organisation_id),
  foreign key (project_id, organisation_id) references public.projects(id, organisation_id) on delete cascade
);

create table if not exists public.technical_issues (
  id uuid primary key default gen_random_uuid(),
  organisation_id uuid not null,
  project_id uuid not null,
  reference_code text not null,
  discipline_id uuid references public.discipline_catalog(id) on delete set null,
  system_id uuid,
  equipment_id uuid,
  wing text,
  floor text,
  observation text not null,
  responsible_party text,
  responsible_person text,
  indent_date date,
  expected_delivery_date date,
  target_closure_date date,
  priority text not null default 'medium' check (priority in ('low','medium','high','critical')),
  status text not null default 'open' check (status in ('open','in_progress','under_review','closed','cancelled')),
  source_document_id uuid,
  created_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  closed_at timestamptz,
  unique (project_id, reference_code),
  foreign key (project_id, organisation_id) references public.projects(id, organisation_id) on delete cascade,
  foreign key (system_id, project_id, organisation_id)
    references public.systems(id, project_id, organisation_id) on delete restrict,
  foreign key (equipment_id, project_id, organisation_id)
    references public.equipment(id, project_id, organisation_id) on delete restrict,
  foreign key (source_document_id, project_id, organisation_id)
    references public.documents(id, project_id, organisation_id) on delete restrict
);

create table if not exists public.interface_register (
  id uuid primary key default gen_random_uuid(),
  organisation_id uuid not null,
  project_id uuid not null,
  reference_code text not null,
  title text not null,
  description text,
  source_discipline_id uuid not null references public.discipline_catalog(id) on delete restrict,
  target_discipline_id uuid not null references public.discipline_catalog(id) on delete restrict,
  source_system_id uuid,
  target_system_id uuid,
  related_equipment_id uuid,
  responsible_party text,
  status text not null default 'open' check (status in ('open','in_progress','under_review','closed','cancelled')),
  priority text not null default 'medium' check (priority in ('low','medium','high','critical')),
  target_date date,
  evidence_document_id uuid,
  created_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  closed_at timestamptz,
  unique (project_id, reference_code),
  foreign key (project_id, organisation_id) references public.projects(id, organisation_id) on delete cascade,
  foreign key (source_system_id, project_id, organisation_id)
    references public.systems(id, project_id, organisation_id) on delete restrict,
  foreign key (target_system_id, project_id, organisation_id)
    references public.systems(id, project_id, organisation_id) on delete restrict,
  foreign key (related_equipment_id, project_id, organisation_id)
    references public.equipment(id, project_id, organisation_id) on delete restrict,
  foreign key (evidence_document_id, project_id, organisation_id)
    references public.documents(id, project_id, organisation_id) on delete restrict
);

create table if not exists public.audit_logs (
  id uuid primary key default gen_random_uuid(),
  organisation_id uuid not null references public.organisations(id) on delete cascade,
  project_id uuid,
  actor_user_id uuid references auth.users(id) on delete set null,
  entity_type text not null,
  entity_id uuid,
  action text not null,
  before_data jsonb,
  after_data jsonb,
  created_at timestamptz not null default now(),
  foreign key (project_id, organisation_id) references public.projects(id, organisation_id) on delete cascade
);

-- ---------- Access helper functions ----------
-- SECURITY DEFINER functions avoid recursive RLS checks on membership tables.
create or replace function public.is_active_org_member(target_org uuid)
returns boolean
language sql stable security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.organisation_members m
    where m.organisation_id = target_org
      and m.user_id = (select auth.uid())
      and m.status = 'active'
  );
$$;

create or replace function public.has_active_project_access(target_project uuid, target_org uuid)
returns boolean
language sql stable security definer
set search_path = ''
as $$
  select public.is_active_org_member(target_org)
    and exists (
      select 1 from public.project_members pm
      where pm.project_id = target_project
        and pm.organisation_id = target_org
        and pm.user_id = (select auth.uid())
        and pm.status = 'active'
    );
$$;

create or replace function public.can_manage_project(target_project uuid, target_org uuid)
returns boolean
language sql stable security definer
set search_path = ''
as $$
  select public.is_active_org_member(target_org)
    and exists (
      select 1 from public.project_members pm
      where pm.project_id = target_project
        and pm.organisation_id = target_org
        and pm.user_id = (select auth.uid())
        and pm.status = 'active'
        and pm.role in ('project_admin','mep_manager')
    );
$$;

create or replace function public.is_org_admin(target_org uuid)
returns boolean
language sql stable security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.organisation_members m
    where m.organisation_id = target_org
      and m.user_id = (select auth.uid())
      and m.status = 'active'
      and m.role in ('owner','admin')
  );
$$;

-- First-organisation bootstrap: each authenticated user may create an organisation
-- and become its owner in one transaction. No client-supplied user ID is trusted.
create or replace function public.create_my_organisation(org_name text)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  new_org_id uuid;
  current_user_id uuid := auth.uid();
begin
  if current_user_id is null then
    raise exception 'Authentication required';
  end if;

  if org_name is null or length(trim(org_name)) = 0 or length(trim(org_name)) > 120 then
    raise exception 'Organisation name must be between 1 and 120 characters';
  end if;

  insert into public.organisations (name)
  values (trim(org_name))
  returning id into new_org_id;

  insert into public.organisation_members (organisation_id, user_id, role, status)
  values (new_org_id, current_user_id, 'owner', 'active');

  insert into public.profiles (user_id)
  values (current_user_id)
  on conflict (user_id) do nothing;

  return new_org_id;
end;
$$;

-- Project creation: only organisation owners/admins can create a project.
-- The creator is added as project_admin in the same transaction.
create or replace function public.create_my_project(
  target_org uuid,
  project_code_input text,
  project_name_input text,
  project_type_input text default null,
  location_input text default null
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  new_project_id uuid;
  current_user_id uuid := auth.uid();
begin
  if current_user_id is null then
    raise exception 'Authentication required';
  end if;

  if not public.is_org_admin(target_org) then
    raise exception 'Organisation owner or admin permission required';
  end if;

  if project_code_input is null or length(trim(project_code_input)) = 0 or length(trim(project_code_input)) > 40 then
    raise exception 'Project code must be between 1 and 40 characters';
  end if;

  if project_name_input is null or length(trim(project_name_input)) = 0 or length(trim(project_name_input)) > 160 then
    raise exception 'Project name must be between 1 and 160 characters';
  end if;

  insert into public.projects (
    organisation_id, project_code, name, project_type, location, created_by
  )
  values (
    target_org, trim(project_code_input), trim(project_name_input),
    nullif(trim(project_type_input), ''), nullif(trim(location_input), ''), current_user_id
  )
  returning id into new_project_id;

  insert into public.project_members (
    organisation_id, project_id, user_id, role, status
  )
  values (target_org, new_project_id, current_user_id, 'project_admin', 'active');

  return new_project_id;
end;
$$;

revoke all on function public.set_updated_at() from public;
revoke all on function public.is_active_org_member(uuid) from public;
revoke all on function public.is_org_admin(uuid) from public;
revoke all on function public.has_active_project_access(uuid, uuid) from public;
revoke all on function public.can_manage_project(uuid, uuid) from public;
revoke all on function public.create_my_organisation(text) from public;
revoke all on function public.create_my_project(uuid, text, text, text, text) from public;
grant execute on function public.is_active_org_member(uuid) to authenticated;
grant execute on function public.is_org_admin(uuid) to authenticated;
grant execute on function public.has_active_project_access(uuid, uuid) to authenticated;
grant execute on function public.can_manage_project(uuid, uuid) to authenticated;
grant execute on function public.create_my_organisation(text) to authenticated;
grant execute on function public.create_my_project(uuid, text, text, text, text) to authenticated;

-- Prevent records from being reassigned across project or organisation boundaries.
-- RLS controls who can access a row; this trigger preserves the row's original tenant scope.
create or replace function public.prevent_project_scope_change()
returns trigger
language plpgsql
set search_path = ''
as $
begin
  if (to_jsonb(new) -> 'organisation_id') is distinct from (to_jsonb(old) -> 'organisation_id')
     or (to_jsonb(new) -> 'project_id') is distinct from (to_jsonb(old) -> 'project_id') then
    raise exception 'Project and organisation ownership cannot be changed after record creation';
  end if;
  return new;
end;
$;

revoke all on function public.prevent_project_scope_change() from public;

-- ---------- RLS ----------
alter table public.organisations enable row level security;
alter table public.profiles enable row level security;
alter table public.organisation_members enable row level security;
alter table public.projects enable row level security;
alter table public.project_members enable row level security;
alter table public.discipline_catalog enable row level security;
alter table public.project_disciplines enable row level security;
alter table public.systems enable row level security;
alter table public.equipment enable row level security;
alter table public.documents enable row level security;
alter table public.technical_issues enable row level security;
alter table public.interface_register enable row level security;
alter table public.audit_logs enable row level security;

create policy "org members can read own organisations" on public.organisations
for select to authenticated using (public.is_active_org_member(id));

create policy "users read own profile" on public.profiles
for select to authenticated using (user_id = (select auth.uid()));
-- Project teammates may see one another's display names, but unrelated users
-- and users in other projects remain private.
create policy "project teammates read profiles" on public.profiles
for select to authenticated using (
  exists (
    select 1
    from public.project_members target_member
    join public.project_members viewer_member
      on viewer_member.project_id = target_member.project_id
     and viewer_member.organisation_id = target_member.organisation_id
    join public.organisation_members target_org_member
      on target_org_member.organisation_id = target_member.organisation_id
     and target_org_member.user_id = target_member.user_id
     and target_org_member.status = 'active'
    where target_member.user_id = profiles.user_id
      and target_member.status = 'active'
      and viewer_member.user_id = (select auth.uid())
      and viewer_member.status = 'active'
      and public.is_active_org_member(viewer_member.organisation_id)
  )
);
create policy "users create own profile" on public.profiles
for insert to authenticated with check (user_id = (select auth.uid()));
create policy "users update own profile" on public.profiles
for update to authenticated using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));

create policy "org members read memberships" on public.organisation_members
for select to authenticated using (public.is_active_org_member(organisation_id));

create policy "project members read project" on public.projects
for select to authenticated using (public.has_active_project_access(id, organisation_id));
-- Project inserts are intentionally available only through create_my_project(),
-- which creates the project and its initial project_admin membership atomically.
create policy "project managers update project" on public.projects
for update to authenticated using (public.can_manage_project(id, organisation_id))
with check (public.can_manage_project(id, organisation_id));

create policy "project members read project membership" on public.project_members
for select to authenticated using (public.has_active_project_access(project_id, organisation_id));
-- Organisation owners/admins can inspect memberships across their organisation,
-- including projects they are not individually assigned to.
create policy "organisation admins read project memberships" on public.project_members
for select to authenticated using (public.is_org_admin(organisation_id));

-- Organisation owners/admins may manage all project memberships.
create policy "organisation admins manage project memberships" on public.project_members
for all to authenticated
using (public.is_org_admin(organisation_id))
with check (public.is_org_admin(organisation_id));

-- Project admins/MEP managers may manage other non-admin memberships only.
-- They cannot grant project_admin, edit their own membership, or modify an
-- existing project_admin membership. Organisation admins handle admin grants.
create policy "project managers manage non-admin memberships" on public.project_members
for insert to authenticated
with check (
  public.can_manage_project(project_id, organisation_id)
  and role <> 'project_admin'
  and user_id <> (select auth.uid())
);

create policy "project managers update non-admin memberships" on public.project_members
for update to authenticated
using (
  public.can_manage_project(project_id, organisation_id)
  and role <> 'project_admin'
  and user_id <> (select auth.uid())
)
with check (
  public.can_manage_project(project_id, organisation_id)
  and role <> 'project_admin'
  and user_id <> (select auth.uid())
);

create policy "project managers remove non-admin memberships" on public.project_members
for delete to authenticated
using (
  public.can_manage_project(project_id, organisation_id)
  and role <> 'project_admin'
  and user_id <> (select auth.uid())
);

create policy "authenticated users read discipline catalog" on public.discipline_catalog
for select to authenticated using (is_active = true);

create policy "project members read project disciplines" on public.project_disciplines
for select to authenticated using (public.has_active_project_access(project_id, organisation_id));
create policy "project managers configure disciplines" on public.project_disciplines
for all to authenticated
using (public.can_manage_project(project_id, organisation_id))
with check (public.can_manage_project(project_id, organisation_id));

create policy "project members read systems" on public.systems
for select to authenticated using (public.has_active_project_access(project_id, organisation_id));
create policy "project managers manage systems" on public.systems
for all to authenticated
using (public.can_manage_project(project_id, organisation_id))
with check (public.can_manage_project(project_id, organisation_id));

create policy "project members read equipment" on public.equipment
for select to authenticated using (public.has_active_project_access(project_id, organisation_id));
create policy "project managers manage equipment" on public.equipment
for all to authenticated
using (public.can_manage_project(project_id, organisation_id))
with check (public.can_manage_project(project_id, organisation_id));

create policy "project members read documents" on public.documents
for select to authenticated using (public.has_active_project_access(project_id, organisation_id));
create policy "project managers manage document metadata" on public.documents
for all to authenticated
using (public.can_manage_project(project_id, organisation_id))
with check (public.can_manage_project(project_id, organisation_id));

create policy "project members read technical issues" on public.technical_issues
for select to authenticated using (public.has_active_project_access(project_id, organisation_id));
create policy "project members create technical issues" on public.technical_issues
for insert to authenticated with check (
  public.has_active_project_access(project_id, organisation_id)
  and created_by = (select auth.uid())
  and status = 'open'
  and priority in ('low','medium','high')
);
create policy "project managers update technical issues" on public.technical_issues
for update to authenticated using (public.can_manage_project(project_id, organisation_id))
with check (public.can_manage_project(project_id, organisation_id));

create policy "project members read interfaces" on public.interface_register
for select to authenticated using (public.has_active_project_access(project_id, organisation_id));
create policy "project members create interfaces" on public.interface_register
for insert to authenticated with check (
  public.has_active_project_access(project_id, organisation_id)
  and created_by = (select auth.uid())
  and status = 'open'
  and priority in ('low','medium','high')
);
create policy "project managers update interfaces" on public.interface_register
for update to authenticated using (public.can_manage_project(project_id, organisation_id))
with check (public.can_manage_project(project_id, organisation_id));

create policy "project members read audit history" on public.audit_logs
for select to authenticated using (
  project_id is not null and public.has_active_project_access(project_id, organisation_id)
);
-- No client-side insert/update/delete policy: audit writes are reserved for trusted server-side code.

-- ---------- Indexes ----------
create index if not exists idx_projects_org_status on public.projects(organisation_id, status);
create index if not exists idx_project_members_user_status on public.project_members(user_id, status);
create index if not exists idx_project_disciplines_project on public.project_disciplines(project_id, enabled);
create index if not exists idx_systems_project_discipline on public.systems(project_id, project_discipline_id);
create index if not exists idx_equipment_project_system on public.equipment(project_id, system_id);
create index if not exists idx_issues_project_status on public.technical_issues(project_id, status);
create index if not exists idx_issues_project_target on public.technical_issues(project_id, target_closure_date);
create index if not exists idx_interfaces_project_status on public.interface_register(project_id, status);
create index if not exists idx_documents_project on public.documents(project_id);
create index if not exists idx_audit_project_created on public.audit_logs(project_id, created_at desc);

-- ---------- Updated-at triggers ----------
do $$
declare t text;
begin
  foreach t in array array['organisations','profiles','projects','project_disciplines','systems','equipment','documents','technical_issues','interface_register']
  loop
    execute format('drop trigger if exists set_updated_at on public.%I', t);
    execute format('create trigger set_updated_at before update on public.%I for each row execute function public.set_updated_at()', t);
  end loop;
end $$;

-- Project and organisation identity is immutable on project-scoped records.
do $
declare t text;
begin
  foreach t in array array['projects','project_members','project_disciplines','systems','equipment','documents','technical_issues','interface_register','audit_logs']
  loop
    execute format('drop trigger if exists prevent_project_scope_change on public.%I', t);
    execute format('create trigger prevent_project_scope_change before update on public.%I for each row execute function public.prevent_project_scope_change()', t);
  end loop;
end $;

-- ---------- Standard MEP discipline catalog ----------
insert into public.discipline_catalog (code, name, description, display_order)
values
 ('HVAC','HVAC','Heating, ventilation and air conditioning',10),
 ('ELECTRICAL','Electrical','HT/LT power, lighting, earthing and electrical distribution',20),
 ('PLUMBING_PHE','Plumbing & Public Health','Water supply, drainage and public health engineering',30),
 ('FIRE_FIGHTING','Fire Fighting','Fire pumps, hydrants, sprinklers and suppression',40),
 ('FIRE_ALARM','Fire Alarm','Fire detection, alarm and cause-and-effect systems',50),
 ('BMS','BMS','Building management and controls',60),
 ('ELV_ICT','ELV & ICT','ELV, structured cabling, security and ICT systems',70),
 ('LIFTS_ESCALATORS','Lifts & Escalators','Vertical transportation systems',80),
 ('MEDICAL_GAS','Medical Gas','Medical gas pipeline and associated systems',90),
 ('STP_WTP','STP/WTP','Sewage and water treatment plants',100),
 ('SOLAR_RENEWABLE','Solar/Renewable','Solar and renewable energy systems',110),
 ('SPECIAL_SYSTEMS','Special Systems','Project-specific specialist MEP systems',120)
on conflict (code) do update set
 name = excluded.name,
 description = excluded.description,
 display_order = excluded.display_order;
