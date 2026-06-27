const output = document.getElementById('output');
const statusBadge = document.getElementById('statusBadge');

function setLoading(message) {
  output.textContent = message;
  output.classList.add('loading');
}

function clearLoading() {
  output.classList.remove('loading');
}

function showResult(data) {
  clearLoading();
  output.textContent = JSON.stringify(data, null, 2);
}

async function requestJson(url, options = {}) {
  try {
    const response = await fetch(url, options);
    const data = await response.json();
    if (!response.ok && !data.error) {
      return { ok: false, error: `Request failed (${response.status})` };
    }
    return data;
  } catch (error) {
    return { ok: false, error: error.message || 'Network error — is the gateway running?' };
  }
}

async function sendPost(url, payload) {
  return requestJson(url, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify(payload),
  });
}

async function checkHealth() {
  const health = await requestJson('/health');
  if (health.status === 'ok') {
    statusBadge.textContent = 'Fabric connected';
    statusBadge.className = 'status-badge ok';
  } else {
    statusBadge.textContent = health.error || health.fabric || 'Fabric unavailable';
    statusBadge.className = 'status-badge error';
  }
}

document.getElementById('createForm').addEventListener('submit', async (event) => {
  event.preventDefault();
  setLoading('Submitting create transaction to Fabric...');
  const payload = Object.fromEntries(new FormData(event.target).entries());
  showResult(await sendPost('/assets', payload));
});

document.getElementById('transferForm').addEventListener('submit', async (event) => {
  event.preventDefault();
  setLoading('Submitting transfer transaction to Fabric...');
  const payload = Object.fromEntries(new FormData(event.target).entries());
  showResult(await sendPost('/transfer', payload));
});

document.getElementById('readForm').addEventListener('submit', async (event) => {
  event.preventDefault();
  setLoading('Reading asset from ledger...');
  const assetId = new FormData(event.target).get('assetId');
  showResult(await requestJson(`/assets/${encodeURIComponent(assetId)}`));
});

document.getElementById('historyForm').addEventListener('submit', async (event) => {
  event.preventDefault();
  setLoading('Fetching asset history from ledger...');
  const assetId = new FormData(event.target).get('assetId');
  showResult(await requestJson(`/assets/${encodeURIComponent(assetId)}/history`));
});

document.getElementById('listAllBtn').addEventListener('click', async () => {
  setLoading('Loading all assets from ledger...');
  showResult(await requestJson('/assets'));
});

checkHealth();
