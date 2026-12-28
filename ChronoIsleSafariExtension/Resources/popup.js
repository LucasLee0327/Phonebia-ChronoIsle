const STORAGE_KEY = "phonebia_state";

function normalizeDomain(raw) {
  let val = String(raw || "").trim().toLowerCase();
  const schemeIdx = val.indexOf("://");
  if (schemeIdx !== -1) val = val.slice(schemeIdx + 3);
  val = val.split("/")[0].split("?")[0].split("#")[0].split(":")[0];
  if (val.startsWith("www.")) val = val.slice(4);
  return val.replace(/^\.+|\.+$/g, "");
}

function defaultState() {
  return {
    v: 1,
    syncedAt: 0,
    autoTriggerAlarm: true,
    websites: [],
    schedules: [],
    quickLockEndsAt: null,
    passes: [],
    quotes: ["非開放時段，請先放下手機"]
  };
}

async function loadState() {
  const res = await browser.storage.local.get(STORAGE_KEY);
  const state = { ...defaultState(), ...((res && res[STORAGE_KEY]) || {}) };
  if (!Array.isArray(state.websites)) state.websites = [];
  return state;
}

async function saveState(state) {
  await browser.storage.local.set({ [STORAGE_KEY]: state });
}

async function getCurrentTabHost() {
  try {
    const tabs = await browser.tabs.query({ active: true, currentWindow: true });
    if (tabs && tabs[0] && tabs[0].url) {
      const url = new URL(tabs[0].url);
      if (url.protocol === "http:" || url.protocol === "https:") {
        return normalizeDomain(url.hostname);
      }
    }
  } catch (_) {}
  return "";
}

async function render() {
  const state = await loadState();
  const currentHost = await getCurrentTabHost();

  const hostEl = document.getElementById("currentHost");
  const blockCurrentBtn = document.getElementById("blockCurrentBtn");
  const syncTimeEl = document.getElementById("syncTimeText");
  const listEl = document.getElementById("websiteList");

  if (currentHost) {
    hostEl.textContent = currentHost;
    const exists = state.websites.some((w) => normalizeDomain(w.domain) === currentHost);
    blockCurrentBtn.disabled = exists;
    blockCurrentBtn.textContent = exists ? "已在清單中" : "封鎖此網站";
  } else {
    hostEl.textContent = "非網頁分頁";
    blockCurrentBtn.disabled = true;
    blockCurrentBtn.textContent = "無法偵測";
  }

  if (state.syncedAt && state.syncedAt > 0) {
    const d = new Date(state.syncedAt * 1000);
    syncTimeEl.textContent = "已同步 " + d.toLocaleTimeString([], { hour: "2-digit", minute: "2-digit" });
  } else {
    syncTimeEl.textContent = "未同步（可在此直接新增）";
  }

  listEl.innerHTML = "";
  if (!state.websites || state.websites.length === 0) {
    const empty = document.createElement("div");
    empty.className = "empty";
    empty.textContent = "尚未加入任何封鎖網站。可在上方直接封鎖目前網站，或從 Chrono Isle App 同步排程規則。";
    listEl.appendChild(empty);
    return;
  }

  state.websites.forEach((site, idx) => {
    const row = document.createElement("div");
    row.className = "site-item";

    const info = document.createElement("div");
    info.className = "site-info";

    const dom = document.createElement("div");
    dom.className = "site-domain";
    dom.textContent = site.displayName || site.domain;

    const sub = document.createElement("div");
    sub.className = "site-sub";
    sub.textContent = site.domain;

    info.appendChild(dom);
    info.appendChild(sub);

    const modeBtn = document.createElement("button");
    modeBtn.className = "pill-btn " + (site.alwaysBlock ? "pill-24h" : "pill-sched");
    modeBtn.textContent = site.alwaysBlock ? "24H" : "排程";
    modeBtn.addEventListener("click", async () => {
      state.websites[idx].alwaysBlock = !state.websites[idx].alwaysBlock;
      await saveState(state);
      render();
    });

    const toggleBtn = document.createElement("button");
    toggleBtn.className = "toggle-btn " + (site.isEnabled ? "toggle-on" : "toggle-off");
    toggleBtn.textContent = site.isEnabled ? "開" : "關";
    toggleBtn.addEventListener("click", async () => {
      state.websites[idx].isEnabled = !state.websites[idx].isEnabled;
      await saveState(state);
      render();
    });

    const delBtn = document.createElement("button");
    delBtn.className = "del-btn";
    delBtn.textContent = "✕";
    delBtn.addEventListener("click", async () => {
      state.websites.splice(idx, 1);
      await saveState(state);
      render();
    });

    row.appendChild(info);
    row.appendChild(modeBtn);
    row.appendChild(toggleBtn);
    row.appendChild(delBtn);
    listEl.appendChild(row);
  });
}

document.getElementById("blockCurrentBtn").addEventListener("click", async () => {
  const host = await getCurrentTabHost();
  if (!host) return;
  const state = await loadState();
  if (!state.websites.some((w) => normalizeDomain(w.domain) === host)) {
    state.websites.unshift({
      domain: host,
      displayName: host,
      isEnabled: true,
      alwaysBlock: true
    });
    await saveState(state);
  }
  render();
});

document.getElementById("addForm").addEventListener("submit", async (e) => {
  e.preventDefault();
  const input = document.getElementById("domainInput");
  const domain = normalizeDomain(input.value);
  if (!domain) return;
  const state = await loadState();
  if (!state.websites.some((w) => normalizeDomain(w.domain) === domain)) {
    state.websites.unshift({
      domain,
      displayName: domain,
      isEnabled: true,
      alwaysBlock: true
    });
    await saveState(state);
  }
  input.value = "";
  render();
});

render();
