import { useEffect, useState } from 'react';
import type { FormEvent } from 'react';
import type { Session } from '@supabase/supabase-js';
import { supabase, supabaseConfigured } from './lib/supabase';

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
  const [busy, setBusy] = useState(false);
  const [message, setMessage] = useState('');

  useEffect(() => {
    if (!supabase) return;
    supabase.auth.getSession().then(({ data }) => setSession(data.session));
    const { data: listener } = supabase.auth.onAuthStateChange((_event, nextSession) => {
      setSession(nextSession);
    });
    return () => listener.subscription.unsubscribe();
  }, []);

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

  async function handleSignUp() {
    if (!supabase) return;
    setBusy(true);
    setMessage('');
    const { error } = await supabase.auth.signUp({ email, password });
    setBusy(false);
    setMessage(error?.message ?? 'Account request submitted. Check your email if verification is enabled.');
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
          <h2>{session ? 'You are signed in' : 'Cloud sign-in setup'}</h2>
          {session ? (
            <>
              <p className="auth-copy">Signed in as {session.user.email}. Project workspace access will appear after organisation and project membership are provisioned.</p>
              <button className="primary-button" onClick={handleSignOut}>Sign out</button>
            </>
          ) : supabaseConfigured ? (
            <form onSubmit={(event) => handleAuth(event, 'signin')} className="auth-form">
              <label>Email<input type="email" value={email} onChange={(event) => setEmail(event.target.value)} required autoComplete="email" /></label>
              <label>Password<input type="password" value={password} onChange={(event) => setPassword(event.target.value)} required minLength={8} autoComplete="current-password" /></label>
              <div className="auth-actions">
                <button className="primary-button" disabled={busy}>Sign in</button>
                <button className="secondary-button" type="button" disabled={busy} onClick={handleSignUp}>Create account</button>
              </div>
            </form>
          ) : (
            <p className="auth-copy">The application is ready for Supabase Auth. No cloud project or credentials have been connected yet. This page will activate sign-in after you create the free project and add its public URL and anon key locally.</p>
          )}
          {message && <p className="auth-message" role="status">{message}</p>}
        </div>
        <div className="secure-note">
          <strong>Security boundary</strong>
          <p>Only the public anon key belongs in the browser. Never paste passwords, service-role keys or private AI keys into the repository.</p>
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
        <span>Free-tier development · Mumbai region preferred</span>
        <span>Legacy prototype and its records remain separate</span>
      </footer>
    </main>
  );
}
