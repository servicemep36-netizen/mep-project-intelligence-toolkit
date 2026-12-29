const foundations = [
  { number: '01', title: 'Project MEP Workspace', detail: 'One isolated engineering workspace for each project.' },
  { number: '02', title: 'Discipline & System Masters', detail: 'Configure HVAC, electrical, plumbing, fire and other applicable disciplines.' },
  { number: '03', title: 'Equipment & Technical Issues', detail: 'Connect equipment, observations, owners, dates and evidence.' },
  { number: '04', title: 'MEP Integration Register', detail: 'Track interfaces and dependencies between MEP disciplines and systems.' },
];

export default function App() {
  return (
    <main className="shell">
      <header className="topbar">
        <div className="brand-mark">MEP</div>
        <div>
          <p className="eyebrow">ENGINEERING LIFECYCLE PLATFORM</p>
          <strong>MEP Project Intelligence</strong>
        </div>
        <span className="environment">DEVELOPMENT FOUNDATION</span>
      </header>

      <section className="hero">
        <p className="eyebrow">PROJECT-WISE. ENGINEERING-FIRST.</p>
        <h1>Every MEP discipline.<br /><span>One connected workspace.</span></h1>
        <p className="intro">
          A dedicated workspace for MEP professionals to coordinate disciplines,
          systems, equipment, technical issues and engineering interfaces with traceability.
        </p>
        <div className="status-line"><span className="status-dot" /> Application scaffold created</div>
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
        <span>Cloud-ready architecture · Project data isolation is a backend requirement</span>
        <span>Prototype and production records remain separate</span>
      </footer>
    </main>
  );
}
