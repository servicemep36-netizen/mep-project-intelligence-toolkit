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

insert into public.organisation_members(organisation_id,user_id,role,status) values
 ('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa','10000000-0000-0000-0000-000000000001','owner','active'),
 ('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa','10000000-0000-0000-0000-000000000002','member','active'),
 ('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa','10000000-0000-0000-0000-000000000003','member','active'),
 ('bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb','20000000-0000-0000-0000-000000000001','owner','active');

insert into public.projects(id,organisation_id,project_code,name,created_by) values
 ('aaaaaaaa-0000-0000-0000-000000000002','aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa','A-002-PRIVATE','Project A restricted workspace','10000000-0000-0000-0000-000000000001'),
insert into public.projects(id,organisation_id,project_code,name,created_by) values
 ('aaaaaaaa-0000-0000-0000-000000000001','aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa','A-001','Project A','10000000-0000-0000-0000-000000000001'),
 ('bbbbbbbb-0000-0000-0000-000000000001','bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb','B-001','Project B','20000000-0000-0000-0000-000000000001');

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
