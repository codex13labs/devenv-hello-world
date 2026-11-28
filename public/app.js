const elements = {
  appStatus: document.querySelector('#app-status'),
  appDetail: document.querySelector('#app-detail'),
  dbStatus: document.querySelector('#db-status'),
  dbDetail: document.querySelector('#db-detail'),
  counter: document.querySelector('#counter'),
  increment: document.querySelector('#increment'),
  refresh: document.querySelector('#refresh'),
  lastUpdated: document.querySelector('#last-updated'),
  message: document.querySelector('#message'),
  greeting: document.querySelector('#greeting'),
  version: document.querySelector('#info-version'),
  node: document.querySelector('#info-node'),
  platform: document.querySelector('#info-platform'),
  environment: document.querySelector('#info-environment'),
};

let messageTimer;

async function request(path, options = {}) {
  const controller = new AbortController();
  const timer = setTimeout(() => controller.abort(), 4_000);

  try {
    const response = await fetch(path, {
      ...options,
      headers: { Accept: 'application/json', ...options.headers },
      signal: controller.signal,
    });
    const body = await response.json();
    if (!response.ok) throw new Error(body.error?.message ?? 'Request failed');
    return body;
  } finally {
    clearTimeout(timer);
  }
}

function setStatus(element, detail, state, label, message) {
  element.dataset.state = state;
  element.lastChild.textContent = label;
  detail.textContent = message;
}

function showMessage(message) {
  clearTimeout(messageTimer);
  elements.message.textContent = message;
  elements.message.dataset.visible = 'true';
  messageTimer = setTimeout(() => {
    elements.message.dataset.visible = 'false';
  }, 4_000);
}

async function refreshHealth() {
  elements.refresh.disabled = true;
  setStatus(
    elements.appStatus,
    elements.appDetail,
    'unknown',
    'Checking',
    'Calling liveness…',
  );
  setStatus(
    elements.dbStatus,
    elements.dbDetail,
    'unknown',
    'Checking',
    'Calling readiness…',
  );

  const [live, ready] = await Promise.allSettled([
    request('/api/health/live'),
    request('/api/health/ready'),
  ]);

  if (live.status === 'fulfilled') {
    setStatus(
      elements.appStatus,
      elements.appDetail,
      'ready',
      'Alive',
      'Fastify is serving requests.',
    );
  } else {
    setStatus(
      elements.appStatus,
      elements.appDetail,
      'error',
      'Unavailable',
      'The HTTP process did not answer.',
    );
  }

  if (ready.status === 'fulfilled') {
    setStatus(
      elements.dbStatus,
      elements.dbDetail,
      'ready',
      'Ready',
      'MySQL and the counter schema are usable.',
    );
  } else {
    setStatus(
      elements.dbStatus,
      elements.dbDetail,
      'error',
      'Not ready',
      'The database dependency is unavailable.',
    );
  }

  elements.lastUpdated.textContent = `Checked ${new Date().toLocaleTimeString()}`;
  elements.refresh.disabled = false;
}

async function refreshCounter() {
  try {
    const body = await request('/api/counter');
    elements.counter.value = String(body.counter);
    elements.counter.textContent = String(body.counter);
    elements.increment.disabled = false;
  } catch {
    elements.counter.value = '—';
    elements.counter.textContent = '—';
    elements.increment.disabled = true;
  }
}

async function loadRuntime() {
  try {
    const [hello, info] = await Promise.all([
      request('/api/hello'),
      request('/api/info'),
    ]);
    elements.greeting.textContent = hello.greeting;
    elements.version.textContent = info.version;
    elements.node.textContent = info.nodeVersion;
    elements.platform.textContent = `${info.platform}/${info.architecture}`;
    elements.environment.textContent = info.environment;
  } catch {
    elements.version.textContent = 'Unavailable';
    elements.node.textContent = 'Unavailable';
    elements.platform.textContent = 'Unavailable';
    elements.environment.textContent = 'Unavailable';
  }
}

elements.refresh.addEventListener('click', async () => {
  await Promise.all([refreshHealth(), refreshCounter(), loadRuntime()]);
});

elements.increment.addEventListener('click', async () => {
  elements.increment.disabled = true;
  try {
    const body = await request('/api/counter/increment', { method: 'POST' });
    elements.counter.value = String(body.counter);
    elements.counter.textContent = String(body.counter);
  } catch (error) {
    showMessage(
      error instanceof Error ? error.message : 'The counter could not be updated.',
    );
  } finally {
    elements.increment.disabled = false;
  }
});

await Promise.all([refreshHealth(), refreshCounter(), loadRuntime()]);
