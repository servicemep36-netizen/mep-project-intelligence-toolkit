import { useEffect, useMemo, useState } from 'react';
import type { FormEvent } from 'react';
import type { Session } from '@supabase/supabase-js';
import { supabase, supabaseConfigured } from './lib/supabase';

type Organisation = { id: string; name: string };
type Project = {
  id: string;
  project_code: string;
  name: string;
  project_type: string | null;
  location: string | null;
};

const foundations = [
  { number: '01', title: 'Project MEP Workspace', detail: 'One isolated engineering workspace for each project.' },
  { number: '02', title: 'Discipline & System Masters', detail: 'Configure HVAC, electrical, plumbing, fire and other applicable disciplines.' },
  { number: '03', title: 'Equipment & Technical Issues', detail: 'Connect equipment, observations, owners, dates and evidence.' },
  { number: '04', title: 'MEP Integration Register', detail: 'Track interfaces and dependencies between MEP disciplines and systems.' },
];

export default function App() {
  const [session, setSession] = useState<Session | null>(null);
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [organisationName, setOrganisationName] = useState('MEP Project Intelligence');
  const [organisations, setOrganisations] = useState<Organisation[]>([]);
  const [selectedOrganisationId, setSelectedOrganisationId] = useState('');
  const [projects, setProjects] = useState<Project[]>([]);
  const [projectCode, setProjectCode] = useState('');
  const [projectName, setProjectName] = useState('');
  const [projectType, setProjectType] = useState('Residential');
  const [projectLocation, setProjectLocation] = useState('');
  const [busy, setBusy] = useState(false);
  const [loadingOrganisations, setLoadingOrganisations] = useState(false);
  const [loadingProjects, setLoadingProjects] = useState(false);
  const [message, setMessage] = useState('');

  const selectedOrganisation = useMemo(
    () => organisations.find((org) => org.id === selectedOrganisationId) ?? null,
    [organisations, selectedOrganisationId],
  );

  useEffect(() => {
    if (!supabase) return;
    let active = true;
    supabase.auth.getSession().then(({ data }) => {
      if (active) setSession(data.session);
    });
    const { data: listener } = supabase.auth.onAuthStateChange((_event, nextSession) => {
      setSession(nextSession);
      setOrganisations([]);
      setProjects([]);
      setSelectedOrganisationId('');
    });
    return () => {
      active = false;
      listener.subscription.unsubscribe();
    };
  }, []);

  useEffect(() => {
    if (!supabase || !session) {
      setOrganisations([]);
      setProjects([]);
      setSelectedOrganisationId('');
      return;
    }
    let active = true;
    setLoadingOrganisations(true);
    supabase
      .from('organisation_members')
      .select('organisation_id, organisations(id, name)')
      .eq('user_id', session.user.id)
      .eq('status', 'active')
      .then(({ data, error }) => {
        if (!active) return;
        if (error) {
          setMessage('Could not load organisation access: ' + error.message);
        } else {
          const rows = (data ?? []).flatMap((row: any) => {
            const org = Array.isArray(row.organisations) ? row.organisations[0] : row.organisations;
            return org ? [{ id: org.id, name: org.name }] : [];
          });
          setOrganisations(rows);
          setSelectedOrganisationId((current) => current || rows[0]?.id || '');
        }
        setLoadingOrganisations(false);
      });
    return () => { active = false; };
  }, [session]);

  useEffect(() => {
    if (!supabase || !selectedOrganisationId) {
      setProjects([]);
      return;
    }
    let active = true;
    setLoadingProjects(true);
    supabase
      .from('projects')
      .select('id, project_code, name, project_type, location')
      .eq('organisation_id', selectedOrganisationId)
      .order('created_at', { ascending: false })
      .then(({ data, error }) => {
        if (!active) return;
        if (error) {
          setMessage('Could not load projects: ' + error.message);
        } else {
          setProjects((data ?? []) as Project[]);
        }
        setLoadingProjects(false);
      });
    return () => { active = false; };
  }, [selectedOrganisationId]);

  async function handleAuth(event: FormEvent<HTMLFormElement>, mode: 'signin' | 'signup') {
    event.preventDefault();
    if (!supabase) return;
    setBusy(true);
    setMessage('');
    const result = mode === 'signup'
      ? await supabase.auth.signUp({ email, password })
      : await supabase.auth.signInWithPassword({ email, password });
    setBusy(false);
    setMessage(result.error?.message ?? (mode === 'signup'
      ? 'Account request submitted. Check your email if verification is enabled.'
      : 'Signed in successfully.'));
  }

  async function handleCreateOrganisation() {
    if (!supabase || !organisationName.trim()) return;
    setBusy(true);
    setMessage('');
    const { error } = await supabase.rpc('create_my_organisation', { org_name: organisationName.trim() });
    if (error) {
      setMessage('Organisation setup could not be completed: ' + error.message);
    } else {
      setMessage('Your organisation has been created. You are its owner.');
      const { data, error: refreshError } = await supabase
        .from('organisation_members')
        .select('organisation_id, organisations(id, name)')
        .eq('user_id', session?.user.id ?? '')
        .eq('status', 'active');
      if (refreshError) {
        setMessage('Organisation created, but the list could not refresh: ' + refreshError.message);
      } else {
        const rows = (data ?? []).flatMap((row: any) => {
          const org = Array.isArray(row.organisations) ? row.organisations[0] : row.organisations;
          return org ? [{ id: org.id, name: org.name }] : [];
        });
        setOrganisations(rows);
        setSelectedOrganisationId(rows[0]?.id ?? '');
      }
    }
    setBusy(false);
  }

  async function handleCreateProject(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    if (!supabase || !selectedOrganisationId) return;
    setBusy(true);
    setMessage('');
    const { data, error } = await supabase.rpc('create_my_project', {
      target_org: selectedOrganisationId,
      project_code_input: projectCode.trim(),
      project_name_input: projectName.trim(),
      project_type_input: projectType,
      location_input: projectLocation.trim(),
    });
    if (error) {
      setMessage('Project could not be created: ' + error.message);
    } else {
      setMessage('Project created successfully. Your account has Project Admin access.');
      setProjectCode('');
      setProjectName('');
      setProjectLocation('');
      const { data: refreshed, error: refreshError } = await supabase
        .from('projects')
        .select('id, project_code, name, project_type, location')
        .eq('organisation_id', selectedOrganisationId)
        .order('created_at', { ascending: false });
      if (!refreshError) setProjects((refreshed ?? []) as Project[]);
      if (data) setMessage('Project created successfully. Project ID: ' + data);
    }
    setBusy(false);
  }

  async function handleSignOut() {
    if (!supabase) return;
    const { error } = await supabase.auth.signOut();
    setMessage(error?.message ?? 'Signed out.');
  }

  return (
    <main className="shell">
      <header className="topbar">
        <div className="brand-mark">MEP</div>
        <div>
          <p className="eyebrow">ENGINEERING LIFECYCLE PLATFORM</p>
          <strong>MEP Project Intelligence</strong>
        </div>
        <span className="environment">FREE DEVELOPMENT BUILD</span>
      </header>

      <section className="hero">
        <p className="eyebrow">PROJECT-WISE. ENGINEERING-FIRST.</p>
        <h1>Every MEP discipline.<br /><span>One connected workspace.</span></h1>
        <p className="intro">
          A dedicated workspace for MEP professionals to coordinate disciplines,
          systems, equipment, technical issues and engineering interfaces with traceability.
        </p>
        <div className="status-line"><span className="status-dot" />
          {supabaseConfigured ? 'Cloud configuration detected' : 'Waiting for your free Supabase project'}
        </div>
      </section>

      <section className="auth-panel">
        <div>
          <p className="eyebrow">ACCOUNT ACCESS</p>
          <h2>{session ? 'Your cloud workspace' : 'Cloud sign-in setup'}</h2>
          {session ? (
            <>
              <p className="auth-copy">Signed in as {session.user.email}.</p>
              {loadingOrganisations ? <p className="auth-copy">Checking organisation access…</p> : organisations.length > 0 ? (
                <div className="onboarding-form">
                  <label>Active organisation
                    <select value={selectedOrganisationId} onChange={(event) => setSelectedOrganisationId(event.target.value)}>
                      {organisations.map((org) => <option key={org.id} value={org.id}>{org.name}</option>)}
                    </select>
                  </label>
                  {selectedOrganisation && <p className="auth-copy">Workspace: {selectedOrganisation.name}</p>}
                  <div className="project-section">
                    <h3>Projects in this organisation</h3>
                    {loadingProjects ? <p className="auth-copy">Loading projects…</p> : projects.length ? (
                      <div className="organisation-list">
                        {projects.map((project) => (
                          <div className="organisation-item" key={project.id}>
                            <strong>{project.project_code} · {project.name}</strong>
                            <span>{[project.project_type, project.location].filter(Boolean).join(' · ') || 'MEP project'}</span>
                          </div>
                        ))}
                      </div>
                    ) : <p className="auth-copy">No projects created yet in this organisation.</p>}
                    <form className="onboarding-form" onSubmit={handleCreateProject}>
                      <h3>Create your first MEP project</h3>
                      <label>Project code<input value={projectCode} onChange={(event) => setProjectCode(event.target.value)} maxLength={40} placeholder="e.g. MEP-001" required /></label>
                      <label>Project name<input value={projectName} onChange={(event) => setProjectName(event.target.value)} maxLength={160} placeholder="e.g. Residential Redevelopment" required /></label>
                      <label>Project type
                        <select value={projectType} onChange={(event) => setProjectType(event.target.value)}>
                          <option>Residential</option><option>Commercial</option><option>Healthcare</option><option>Data Centre</option><option>Hospitality</option><option>Infrastructure</option><option>Industrial</option><option>Retail / Fit-out</option><option>Other</option>
                        </select>
                      </label>
                      <label>Location<input value={projectLocation} onChange={(event) => setProjectLocation(event.target.value)} maxLength={160} placeholder="City, state" /></label>
                      <button className="primary-button" disabled={busy || !projectCode.trim() || !projectName.trim()}>Create MEP project</button>
                    </form>
                  </div>
                </div>
              ) : (
                <div className="onboarding-form">
                  <p className="auth-copy">No organisation is linked to this account yet. Create your first organisation; the database will assign ownership to your signed-in account.</p>
                  <label>Organisation name<input value={organisationName} onChange={(event) => setOrganisationName(event.target.value)} maxLength={120} required /></label>
                  <button className="primary-button" disabled={busy || !organisationName.trim()} onClick={handleCreateOrganisation}>Create my organisation</button>
                </div>
              )}
              <button className="secondary-button signout-button" onClick={handleSignOut}>Sign out</button>
            </>
          ) : supabaseConfigured ? (
            <form onSubmit={(event) => handleAuth(event, 'signin')} className="auth-form">
              <label>Email<input type="email" value={email} onChange={(event) => setEmail(event.target.value)} required autoComplete="email" /></label>
              <label>Password<input type="password" value={password} onChange={(event) => setPassword(event.target.value)} required minLength={8} autoComplete="current-password" /></label>
              <div className="auth-actions">
                <button className="primary-button" disabled={busy}>Sign in</button>
                <button className="secondary-button" type="button" disabled={busy} onClick={() => {
                  if (!supabase) return;
                  setBusy(true);
                  setMessage('');
                  supabase.auth.signUp({ email, password }).then(({ error }) => {
                    setBusy(false);
                    setMessage(error?.message ?? 'Account request submitted. Check your email if verification is enabled.');
                  });
                }}>Create account</button>
              </div>
            </form>
          ) : (
            <p className="auth-copy">The application is ready for Supabase Auth. Add the project URL and public anon/publishable key to the deployment environment to activate sign-in. Never add database passwords or service-role keys.</p>
          )}
          {message && <p className="auth-message" role="status">{message}</p>}
        </div>
        <div className="secure-note">
          <strong>Security boundary</strong>
          <p>Only the public anon/publishable key belongs in browser configuration. Organisation and project ownership are created by authenticated database functions; never expose service-role keys or private AI keys.</p>
        </div>
      </section>

      <section className="section-heading">
        <div>
          <p className="eyebrow">PHASE 1 FOUNDATION</p>
          <h2>Core engineering areas</h2>
        </div>
        <span className="phase-label">01 / FOUNDATION</span>
      </section>

      <section className="foundation-grid">
        {foundations.map((item) => (
          <article className="foundation-card" key={item.number}>
            <span className="card-number">{item.number}</span>
            <h3>{item.title}</h3>
            <p>{item.detail}</p>
            <span className="planned">PLANNED MODULE</span>
          </article>
        ))}
      </section>

      <footer>
        <span>Free-tier development · Mumbai region</span>
        <span>Legacy prototype and its records remain separate</span>
      </footer>
    </main>
  );
}
