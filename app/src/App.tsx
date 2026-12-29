import { useEffect, useState } from 'react';
import type { FormEvent } from 'react';
import type { Session } from '@supabase/supabase-js';
import { supabase, supabaseConfigured } from './lib/supabase';

type Organisation = { id: string; name: string };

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
  const [busy, setBusy] = useState(false);
  const [loadingOrganisations, setLoadingOrganisations] = useState(false);
  const [message, setMessage] = useState('');

  useEffect(() => {
    if (!supabase) return;
    let active = true;
    supabase.auth.getSession().then(({ data }) => {
      if (active) setSession(data.session);
    });
    const { data: listener } = supabase.auth.onAuthStateChange((_event, nextSession) => {
      setSession(nextSession);
      setOrganisations([]);
    });
    return () => {
      active = false;
      listener.subscription.unsubscribe();
    };
  }, []);

  useEffect(() => {
    if (!supabase || !session) {
      setOrganisations([]);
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
        }
        setLoadingOrganisations(false);
      });
    return () => { active = false; };
  }, [session]);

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
    if (!supabase) return;
    setBusy(true);
    setMessage('');
    const { data, error } = await supabase.rpc('create_my_organisation', {
      org_name: organisationName,
    });
    if (error) {
      setMessage('Organisation setup could not be completed: ' + error.message);
    } else {
      setMessage('Your organisation has been created. You are its owner.');
      const { data: refreshed, error: refreshError } = await supabase
        .from('organisation_members')
        .select('organisation_id, organisations(id, name)')
        .eq('user_id', session?.user.id ?? '')
        .eq('status', 'active');
      if (!refreshError) {
        const rows = (refreshed ?? []).flatMap((row: any) => {
          const org = Array.isArray(row.organisations) ? row.organisations[0] : row.organisations;
          return org ? [{ id: org.id, name: org.name }] : [];
        });
        setOrganisations(rows);
      }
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
                <div className="organisation-list">
                  <strong>Your organisations</strong>
                  {organisations.map((org) => <div className="organisation-item" key={org.id}>{org.name}<span>Owner/member access</span></div>)}
                  <p className="auth-copy">The next stage is project creation and project-specific membership.</p>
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
                <button className="secondary-button" type="button" disabled={busy} onClick={(event) => {
                  event.preventDefault();
                  if (supabase) {
                    setBusy(true);
                    setMessage('');
                    supabase.auth.signUp({ email, password }).then(({ error }) => {
                      setBusy(false);
                      setMessage(error?.message ?? 'Account request submitted. Check your email if verification is enabled.');
                    });
                  }
                }}>Create account</button>
              </div>
            </form>
          ) : (
            <p className="auth-copy">The application is ready for Supabase Auth. Add the project URL and public anon/publishable key to a local .env.local file to activate sign-in. Do not add database passwords or service-role keys.</p>
          )}
          {message && <p className="auth-message" role="status">{message}</p>}
        </div>
        <div className="secure-note">
          <strong>Security boundary</strong>
          <p>Only the public anon/publishable key belongs in browser configuration. Organisation ownership is created by an authenticated database function; never expose service-role keys or private AI keys.</p>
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
