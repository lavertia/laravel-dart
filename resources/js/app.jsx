import React from 'react';
import { createRoot } from 'react-dom/client';
import { createInertiaApp, Link } from '@inertiajs/react';

function Home({ message }) {
  return <main><h1>{message}</h1><p>Local Inertia protocol demo.</p><Link href="/inertia/about">About</Link></main>;
}

function About({ message }) {
  return <main><h1>{message}</h1><Link href="/inertia">Home</Link></main>;
}

const pages = { Home, About };
createInertiaApp({
  resolve: (name) => pages[name],
  setup({ el, App, props }) { createRoot(el).render(<App {...props} />); },
});
