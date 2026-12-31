-- RLS isolation and role-escalation regression tests.
-- Runs only in the disposable PostgreSQL CI database, never in Supabase production.
\set ON_ERROR_STOP on

-- Supabase normally grants table privileges to authenticated; emulate that here.
grant usage on schema public to authenticated;
grant select, insert, update, delete on all tables in schema public to authenticated;

-- Deterministic test identities.
insert into auth.users(id) values
 ('10000000-0000-0000-0000-000000000001'),
 ('10000000-0000-0000-0000-000000000002'),
 ('10000000-0000-0000-0000-000000000003'),
 ('20000000-0000-0000-0000-000000000001')
on conflict do nothing;

insert into public.organisations(id,name) values
 ('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa','Org A'),
 ('bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb','Org B');

insert into public.profiles(user_id,display_name) values
 ('10000000-0000-0000-0000-000000000001','Org A Owner'),
 ('10000000-0000-0000-0000-000000000002','MEP Manager'),
 ('10000000-0000-0000-0000-000000000003','Contractor'),
 ('20000000-0000-0000-0000-000000000001','Org B Owner');

insert into public.organisation_members(organisation_id,user_id,role,status) values
 ('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa','10000000-0000-0000-0000-000000000001','owner','active'),
 ('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa','10000000-0000-0000-0000-000000000002','member','active'),
 ('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa','10000000-0000-0000-0000-000000000003','member','active'),
 ('bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb','20000000-0000-0000-0000-000000000001','owner','active');

insert into public.projects(id,organisation_id,project_code,name,created_by) values
 ('aaaaaaaa-0000-0000-0000-000000000002','aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa','A-001-PRIVATE','Project A restricted workspace','10000000-0000-0000-0000-000000000001'),
 ('aaaaaaaa-0000-0000-0000-000000000001','aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa','A-001','Project A','10000000-0000-0000-0000-000000000001'),
 ('bbbbbbbb-0000-0000-0000-000000000001','bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb','B-001','Project B','20000000-0000-0000-0000-000000000001');

-- A second project assigned to the same manager verifies that records cannot be moved
-- between two projects even when the actor has access to both.
insert into public.projects(id,organisation_id,project_code,name,created_by) values
 ('aaaaaaaa-0000-0000-0000-000000000003','aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa','A-003','Project A second workspace','10000000-0000-0000-0000-000000000001');

insert into public.project_members(organisation_id,project_id,user_id,role,status) values
 ('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa','aaaaaaaa-0000-0000-0000-000000000001','10000000-0000-0000-0000-000000000001','project_admin','active'),
 ('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa','aaaaaaaa-0000-0000-0000-000000000001','10000000-0000-0000-0000-000000000002','mep_manager','active'),
 ('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa','aaaaaaaa-0000-0000-0000-000000000001','10000000-0000-0000-0000-000000000003','contractor','active'),
 ('bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb','bbbbbbbb-0000-0000-0000-000000000001','20000000-0000-0000-0000-000000000001','project_admin','active');

insert into public.technical_issues(
 organisation_id, project_id, reference_code, observation, priority, status, created_by
) values (
 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa',
 'aaaaaaaa-0000-0000-0000-000000000001',
 'A-ISSUE-001','Test issue for role-based update check','medium','open',
 '10000000-0000-0000-0000-000000000002'
);

insert into public.project_members(organisation_id,project_id,user_id,role,status) values
 ('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa','aaaaaaaa-0000-0000-0000-000000000003','10000000-0000-0000-0000-000000000002','mep_manager','active');

-- A project manager sees only projects explicitly assigned to them, even within their organisation.
set role authenticated;
select set_config('request.jwt.claim.sub','10000000-0000-0000-0000-000000000002',false);
do $$
declare n integer;
begin
  select count(*) into n from public.projects;
  if n <> 1 then raise exception 'Project A manager expected 1 visible project, got %', n; end if;
  if exists (select 1 from public.projects where id='bbbbbbbb-0000-0000-0000-000000000001') then
    raise exception 'Cross-organisation project data leaked';
  end if;
end $$;

-- Even a manager assigned to both projects cannot move an existing issue between them.
do $
begin
  begin
    update public.technical_issues
       set project_id='aaaaaaaa-0000-0000-0000-000000000003'
     where reference_code='A-ISSUE-001';
    raise exception 'SECURITY TEST FAILED: manager moved issue to another project';
  exception when raise_exception then
    if sqlerrm = 'SECURITY TEST FAILED: manager moved issue to another project' then raise; end if;
    if sqlerrm <> 'Project and organisation ownership cannot be changed after record creation' then raise; end if;
  end;
end $;

-- Project teammates can read each other's display names, but not unrelated profiles.
do $$
declare n integer;
begin
  select count(*) into n from public.profiles;
  if n <> 3 then
    raise exception 'Project manager expected 3 visible Org A teammate profiles, got %', n;
  end if;
  if exists (select 1 from public.profiles where user_id='20000000-0000-0000-0000-000000000001') then
    raise exception 'Cross-organisation profile data leaked';
  end if;
end $$;

-- Manager cannot grant project_admin, even to another user.
do $$
begin
  begin
    insert into public.project_members(organisation_id,project_id,user_id,role,status)
    values ('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa','aaaaaaaa-0000-0000-0000-000000000001',
      '10000000-0000-0000-0000-000000000003','project_admin','active');
    raise exception 'SECURITY TEST FAILED: manager inserted project_admin';
  exception when insufficient_privilege then
    null;
  end;
end $$;

-- Manager cannot promote an existing contractor to project_admin.
do $$
begin
  begin
    update public.project_members set role='project_admin'
    where project_id='aaaaaaaa-0000-0000-0000-000000000001'
      and user_id='10000000-0000-0000-0000-000000000003';
    raise exception 'SECURITY TEST FAILED: manager promoted contractor';
  exception when insufficient_privilege then
    null;
  end;
end $$;

-- Manager cannot change their own membership row (USING filters it out).
do $$
declare n integer;
begin
  update public.project_members set role='project_admin'
  where project_id='aaaaaaaa-0000-0000-0000-000000000001'
    and user_id='10000000-0000-0000-0000-000000000002';
  get diagnostics n = row_count;
  if n <> 0 then raise exception 'SECURITY TEST FAILED: manager changed own role'; end if;
end $$;

-- A contractor can read project issues but cannot change priority or close them.
select set_config('request.jwt.claim.sub','10000000-0000-0000-0000-000000000003',false);
do $$
declare n integer;
begin
  update public.technical_issues set status='closed', priority='critical'
  where reference_code='A-ISSUE-001';
  get diagnostics n = row_count;
  if n <> 0 then
    raise exception 'SECURITY TEST FAILED: contractor updated issue status/priority';
  end if;
end $$;

-- Contractor cannot see another organisation's project or create a project.
select set_config('request.jwt.claim.sub','10000000-0000-0000-0000-000000000003',false);
do $$
declare n integer;
begin
  select count(*) into n from public.projects;
  if n <> 1 then raise exception 'Contractor expected only Project A, got %', n; end if;
  begin
    perform public.create_my_project('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa','BAD-01','Forbidden');
    raise exception 'SECURITY TEST FAILED: non-admin created a project';
  exception when raise_exception then
    if sqlerrm = 'SECURITY TEST FAILED: non-admin created a project' then raise; end if;
    if sqlerrm <> 'Organisation owner or admin permission required' then raise; end if;
  end;
end $$;

-- Organisation owner can create a project and receives project_admin membership atomically.
select set_config('request.jwt.claim.sub','10000000-0000-0000-0000-000000000001',false);
select public.create_my_project(
 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa','A-002','Owner-created project','Residential','Mumbai'
) as created_project_id \gset
do $$
begin
  if not exists (
    select 1 from public.projects p
    join public.project_members pm on pm.project_id=p.id and pm.organisation_id=p.organisation_id
    where p.project_code='A-002'
      and pm.user_id='10000000-0000-0000-0000-000000000001'
      and pm.role='project_admin' and pm.status='active'
  ) then
    raise exception 'Owner project bootstrap did not create project_admin membership';
  end if;
end $$;

reset role;

-- Interface register fixture and contractor update denial.
insert into public.interface_register(
 organisation_id, project_id, reference_code, title,
 source_discipline_id, target_discipline_id, status, priority, created_by
)
select
 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa',
 'aaaaaaaa-0000-0000-0000-000000000001',
 'A-IF-001','Test HVAC/electrical interface',
 (select id from public.discipline_catalog where code='HVAC'),
 (select id from public.discipline_catalog where code='ELECTRICAL'),
 'open','medium','10000000-0000-0000-0000-000000000002';

-- Contractor cannot change interface status or priority.
set role authenticated;
select set_config('request.jwt.claim.sub','10000000-0000-0000-0000-000000000003',false);
do $$
declare n integer;
begin
  update public.interface_register set status='closed', priority='critical'
  where reference_code='A-IF-001';
  get diagnostics n = row_count;
  if n <> 0 then
    raise exception 'SECURITY TEST FAILED: contractor updated interface status/priority';
  end if;
end $$;

-- Contractors and other project members may create only open, non-critical records.
-- A manager can subsequently review and raise priority through the manager update policy.
select set_config('request.jwt.claim.sub','10000000-0000-0000-0000-000000000003',false);
do $$
begin
  begin
    insert into public.technical_issues(
      organisation_id, project_id, reference_code, observation, priority, status, created_by
    ) values (
      'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa',
      'aaaaaaaa-0000-0000-0000-000000000001',
      'A-ISSUE-ESCALATE','Attempted critical closed issue','critical','closed',
      '10000000-0000-0000-0000-000000000003'
    );
    raise exception 'SECURITY TEST FAILED: contractor created critical closed issue';
  exception when insufficient_privilege then
    null;
  end;
  insert into public.technical_issues(
    organisation_id, project_id, reference_code, observation, priority, status, created_by
  ) values (
    'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa',
    'aaaaaaaa-0000-0000-0000-000000000001',
    'A-ISSUE-VALID','Normal contractor issue','medium','open',
    '10000000-0000-0000-0000-000000000003'
  );
end $$;

-- Contractors cannot create an interface already marked critical or closed.
do $$
begin
  begin
    insert into public.interface_register(
      organisation_id, project_id, reference_code, title,
      source_discipline_id, target_discipline_id, status, priority, created_by
    )
    select
      'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa',
      'aaaaaaaa-0000-0000-0000-000000000001',
      'A-IF-ESCALATE','Attempted critical closed interface',
      (select id from public.discipline_catalog where code='HVAC'),
      (select id from public.discipline_catalog where code='ELECTRICAL'),
      'closed','critical','10000000-0000-0000-0000-000000000003';
    raise exception 'SECURITY TEST FAILED: contractor created critical closed interface';
  exception when insufficient_privilege then
    null;
  end;
end $$;

-- Public/anonymous callers must not execute privileged bootstrap or access helpers.
reset role;
do $$
begin
  if has_function_privilege('anon', 'public.create_my_organisation(text)', 'EXECUTE') then
    raise exception 'SECURITY TEST FAILED: anon can execute create_my_organisation';
  end if;
  if has_function_privilege('anon', 'public.create_my_project(uuid,text,text,text,text)', 'EXECUTE') then
    raise exception 'SECURITY TEST FAILED: anon can execute create_my_project';
  end if;
  if has_function_privilege('anon', 'public.is_active_org_member(uuid)', 'EXECUTE') then
    raise exception 'SECURITY TEST FAILED: anon can execute membership helper';
  end if;
  if not has_function_privilege('authenticated', 'public.create_my_organisation(text)', 'EXECUTE') then
    raise exception 'Authenticated role cannot execute organisation bootstrap';
  end if;
end $$;
