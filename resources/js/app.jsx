import React from 'react';
import { createRoot } from 'react-dom/client';
import { createInertiaApp, Deferred, Head, Link, router, useForm, usePage } from '@inertiajs/react';
import './app.css';

function Layout({ children }) {
  const { app } = usePage().props;
  return <div className="shell">
    <header><Link className="brand" href="/inertia">LD<span>Laravel Dart</span></Link>
      <nav aria-label="Primary navigation"><Link href="/inertia">Overview</Link><Link href="/inertia/form">Form example</Link><Link href="/inertia/about">About</Link></nav>
      <span className="badge">{app.environment}</span></header>
    <main>{children}</main>
    <footer>Independent Laravel-inspired Dart framework · Inertia v3 + React</footer>
  </div>;
}

function Home({ message, serverTime, capabilities }) {
  return <>
    <Head title="Inertia · Laravel Dart" />
    <p className="eyebrow">SERVER ROUTES. REACT PAGES.</p>
    <h1>{message}<br /><span>meets Inertia.</span></h1>
    <p className="lead">A Dart backend, a React frontend, and one application. Navigate, validate a form, and reload a single prop without refreshing the page.</p>
    <div className="actions"><Link className="button" href="/inertia/form">Try the form</Link><Link href="/inertia/about">How it works <span aria-hidden="true">↗</span></Link></div>
    <div className="cards">
      <section className="panel"><h2>Partial reload</h2><p>Refresh only the server timestamp while preserving this page.</p><output data-testid="server-time">{serverTime}</output>
        <button className="secondary" onClick={() => router.reload({ only: ['serverTime'] })}>Refresh server time</button></section>
      <section className="panel"><h2>Deferred data</h2><Deferred data="capabilities" fallback={<p role="status">Loading capabilities…</p>}>
        <ul>{capabilities?.map((item) => <li key={item}>{item}</li>)}</ul>
      </Deferred></section>
    </div>
  </>;
}

function About({ message }) {
  return <><Head title="About · Laravel Dart" /><p className="eyebrow">THE REQUEST LIFECYCLE</p><h1>{message}</h1>
    <p className="lead">The first request returns HTML. Later visits return a page object containing the component, props, URL, and asset version.</p>
    <div className="panel"><h2>Application-owned security</h2><p>Authorize every route before rendering. Keep secrets out of props, use session-bound CSRF on authenticated mutations, and persist validation errors in your session before redirecting.</p>
      <p>This local example validates input without storing it. SSR, file uploads, and a production session flash store are separate integrations.</p></div>
    <Link className="text-link" href="/inertia">Back to overview</Link></>;
}

function Form({ saved }) {
  const form = useForm({ name: '' });
  function submit(event) {
    event.preventDefault();
    form.post('/inertia/form', { preserveScroll: true });
  }
  return <><Head title="Form · Laravel Dart" /><p className="eyebrow">VALIDATE. REDIRECT. RENDER.</p><h1>A familiar form flow.</h1>
    <p className="lead">Submit an empty name to see server validation. A valid name demonstrates a successful 303 redirect. This example does not save personal data.</p>
    <section className="panel form-panel">
      {saved && <div className="success" role="status">Validation passed. No personal data was stored.</div>}
      <form onSubmit={submit} noValidate>
        <label htmlFor="name">Your name</label><input id="name" autoComplete="name" value={form.data.name} onChange={(event) => form.setData('name', event.target.value)} aria-invalid={Boolean(form.errors.name)} aria-describedby={form.errors.name ? 'name-error' : 'name-help'} />
        {form.errors.name ? <p className="error" id="name-error" role="alert">{form.errors.name}</p> : <p id="name-help" className="help">Between 2 and 80 characters.</p>}
        <button className="button" disabled={form.processing} type="submit">{form.processing ? 'Checking…' : 'Validate name'}</button>
      </form>
    </section><Link className="text-link" href="/inertia">Back to overview</Link></>;
}

const pages = { Home, About, Form };
createInertiaApp({
  resolve(name) {
    const page = pages[name];
    if (!page) throw new Error(`Unknown Inertia page: ${name}`);
    page.layout = (content) => <Layout>{content}</Layout>;
    return page;
  },
  setup({ el, App, props }) { createRoot(el).render(<App {...props} />); },
});
