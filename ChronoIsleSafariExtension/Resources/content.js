(() => {
  const STORAGE_KEY = "phonebia_state";
  const BACKDROP_KEY = "chronoisle_backdrop";
  // 前綴、元素 ID 和同步網址都不能和 Phonebia 的擴充相同：兩個都裝時會互搶畫面、互蓋規則
  const SYNC_HASH_PREFIX = "#chronoisle_sync=";
  const SYNC_IMAGE_SEPARATOR = "&img=";
  const HOST_ID = "chronoisle-web-shield-root";
  // 同步頁固定開在這個網址；其他網站就算帶著同樣的 hash 也不能改寫封鎖規則
  const SYNC_HOST = "github.com";
  const SYNC_PATH_PREFIX = "/lucaslee0327/phonebia-chronoisle";
  // 目前蓋在頁面上的內容：同一條封鎖不重畫，同步確認不被輪詢蓋掉
  let mountedKey = "";
  let mountedHost = null;
  let lastTriggeredKey = "";
  let lastTriggeredAt = 0;

  function normalizeDomain(raw) {
    let val = String(raw || "").trim().toLowerCase();
    const schemeIdx = val.indexOf("://");
    if (schemeIdx !== -1) val = val.slice(schemeIdx + 3);
    val = val.split("/")[0].split("?")[0].split("#")[0].split(":")[0];
    if (val.startsWith("www.")) val = val.slice(4);
    return val.replace(/^\.+|\.+$/g, "");
  }

  function decodeBase64Url(b64url) {
    let b64 = b64url.replace(/-/g, "+").replace(/_/g, "/");
    while (b64.length % 4 !== 0) b64 += "=";
    const binary = atob(b64);
    const bytes = new Uint8Array(binary.length);
    for (let i = 0; i < binary.length; i += 1) {
      bytes[i] = binary.charCodeAt(i);
    }
    return bytes;
  }

  function decodeBase64UrlUTF8(b64url) {
    return new TextDecoder("utf-8").decode(decodeBase64Url(b64url));
  }

  function domainMatches(host, ruleDomain) {
    const h = normalizeDomain(host);
    const d = normalizeDomain(ruleDomain);
    if (!h || !d) return false;
    return h === d || h.endsWith("." + d);
  }

  function isScheduleActive(rule, date) {
    if (!rule || !rule.isEnabled || !Array.isArray(rule.weekdays) || rule.weekdays.length === 0) {
      return false;
    }
    const swiftWeekday = date.getDay() + 1;
    const prevSwiftWeekday = swiftWeekday === 1 ? 7 : swiftWeekday - 1;
    const currentMinute = date.getHours() * 60 + date.getMinutes();

    if (rule.endMinute > rule.startMinute) {
      return rule.weekdays.includes(swiftWeekday)
        && currentMinute >= rule.startMinute
        && currentMinute < rule.endMinute;
    }
    return (rule.weekdays.includes(swiftWeekday) && currentMinute >= rule.startMinute)
      || (rule.weekdays.includes(prevSwiftWeekday) && currentMinute < rule.endMinute);
  }

  function hasActiveEmergencyPass(state, domain, nowEpoch) {
    if (!Array.isArray(state.passes)) return false;
    const normalized = normalizeDomain(domain);
    const targetName = ("網站：" + normalized).toLowerCase();
    return state.passes.some((pass) => {
      if (!pass || pass.expiresAt <= nowEpoch) return false;
      const t = String(pass.target || "").toLowerCase();
      return t === targetName || t === normalized || t === "safari";
    });
  }

  function evaluateBlock(state, host, now) {
    if (!state || !Array.isArray(state.websites)) return null;
    const matchedSite = state.websites.find((site) => site && site.isEnabled && domainMatches(host, site.domain));
    if (!matchedSite) return null;

    const nowEpoch = now.getTime() / 1000;
    if (hasActiveEmergencyPass(state, matchedSite.domain, nowEpoch)) {
      return null;
    }

    if (matchedSite.alwaysBlock) {
      return { site: matchedSite, ruleTitle: "24H 全天候網站封鎖" };
    }

    if (state.quickLockEndsAt && state.quickLockEndsAt > nowEpoch) {
      return { site: matchedSite, ruleTitle: "即時專注鎖定中" };
    }

    if (Array.isArray(state.schedules)) {
      const activeRule = state.schedules.find((r) => isScheduleActive(r, now));
      if (activeRule) {
        return { site: matchedSite, ruleTitle: activeRule.title || "禁用時段攔截" };
      }
    }

    return null;
  }

  function removeShieldOverlay() {
    if (mountedHost) mountedHost.remove();
    mountedHost = null;
    mountedKey = "";
  }

  function isMounted(key) {
    return mountedKey === key && Boolean(mountedHost);
  }

  // 放進瀏覽器的最上層，網頁或其他擴充的 z-index 再高也蓋不住
  function attachHost() {
    if (!mountedHost.isConnected) document.documentElement.appendChild(mountedHost);
    try {
      if (!mountedHost.matches(":popover-open")) mountedHost.showPopover();
    } catch (_) {}
  }

  function isTrustedSyncPage() {
    return window.location.protocol === "https:"
      && window.location.hostname.toLowerCase() === SYNC_HOST
      && window.location.pathname.toLowerCase().startsWith(SYNC_PATH_PREFIX);
  }

  function isValidPayload(payload) {
    return Boolean(payload) && typeof payload === "object" && Array.isArray(payload.websites);
  }

  function mountOverlay(key, htmlContent, onMount) {
    const attach = () => {
      const target = document.documentElement || document.body;
      if (!target) {
        requestAnimationFrame(attach);
        return;
      }
      removeShieldOverlay();
      const host = document.createElement("div");
      host.id = HOST_ID;
      host.setAttribute("popover", "manual");
      host.style.cssText = "display:block;position:fixed;inset:0;z-index:2147483647;width:100vw;height:100vh;"
        + "max-width:none;max-height:none;margin:0;padding:0;border:0;background:#0B0B0A;overflow:hidden;";
      const shadow = host.attachShadow({ mode: "open" });
      shadow.innerHTML = htmlContent;
      mountedHost = host;
      mountedKey = key;
      attachHost();
      if (onMount) onMount(shadow);
    };
    attach();
  }

  function escapeHTML(str) {
    return String(str || "")
      .replace(/&/g, "&amp;")
      .replace(/</g, "&lt;")
      .replace(/>/g, "&gt;")
      .replace(/"/g, "&quot;");
  }

  function showSyncConfirmation(payload) {
    const enabledCount = Array.isArray(payload.websites)
      ? payload.websites.filter((w) => w.isEnabled).length
      : 0;
    const returnTo = normalizeDomain(payload.returnTo);
    const returnLink = /^[a-z0-9.-]+$/.test(returnTo)
      ? `<a class="btn" href="https://${returnTo}">前往 ${returnTo}</a>`
      : "";
    mountOverlay("sync", `
      <style>
        :host { all: initial; }
        .wrap {
          box-sizing: border-box;
          width: 100%; height: 100%;
          background: #0B0B0A; color: #F2ECE1;
          font-family: -apple-system, BlinkMacSystemFont, "SF Pro Display", sans-serif;
          display: flex; align-items: center; justify-content: center;
          padding: 24px;
        }
        .card {
          width: 100%; max-width: 400px;
          background: #151412;
          border: 1px solid rgba(104, 166, 145, 0.55);
          border-radius: 18px;
          padding: 24px;
          text-align: center;
        }
        .tag {
          display: inline-block;
          font-size: 11px; font-weight: 700; letter-spacing: 1.2px;
          color: #68A691; background: rgba(104, 166, 145, 0.14);
          padding: 4px 10px; border-radius: 999px; margin-bottom: 14px;
        }
        h1 { font-size: 22px; margin: 0 0 10px; line-height: 1.35; }
        p { font-size: 14px; color: #9B958C; margin: 0 0 20px; line-height: 1.5; }
        .btn {
          display: block; width: 100%; box-sizing: border-box;
          padding: 14px 18px; border-radius: 12px;
          background: #D9A74A; color: #0B0B0A;
          font-weight: 800; font-size: 15px; text-decoration: none;
        }
        .btn-quiet { margin-top: 10px; background: #1F1D1A; color: #9B958C; }
      </style>
      <div class="wrap">
        <div class="card">
          <div class="tag">SAFARI SYNC COMPLETE</div>
          <h1>Chrono Isle 網站規則同步成功</h1>
          <p>已寫入 ${enabledCount} 個啟用中的封鎖網域與最新排程設定。現在您可以返回 Chrono Isle。</p>
          ${returnLink}
          <a class="btn${returnLink ? " btn-quiet" : ""}" href="phonebiaisle://synced">返回 Chrono Isle</a>
        </div>
      </div>
    `);
  }

  // 同一網站十分鐘內固定同一句，網頁重新載入也不會一直換
  function pickQuote(quotes, domain, date) {
    let seed = Math.floor(date.getTime() / 600000);
    for (const ch of domain) seed = (seed * 31 + ch.codePointAt(0)) >>> 0;
    return quotes[seed % quotes.length];
  }

  // 用 canvas 畫圖：很多網站的安全政策會擋掉外來的 <img>
  async function drawBackdrop(canvas, b64) {
    if (!b64) return false;
    try {
      const bitmap = await createImageBitmap(new Blob([decodeBase64Url(b64)]));
      canvas.width = bitmap.width;
      canvas.height = bitmap.height;
      canvas.getContext("2d").drawImage(bitmap, 0, 0);
      canvas.dataset.ready = "1";
      return true;
    } catch (_) {
      return false;
    }
  }

  // 先用 App 同步過來的圖片；沒有或壞掉時用內建的島嶼夜景
  async function paintBackdrop(canvas) {
    try {
      const stored = await browser.storage.local.get(BACKDROP_KEY);
      if (await drawBackdrop(canvas, stored && stored[BACKDROP_KEY])) return;
      await drawBackdrop(canvas, await browser.runtime.sendMessage({ type: "default-backdrop" }));
    } catch (err) {
      console.warn("Chrono Isle backdrop error:", err);
    }
  }

  function showBlockedScreen(state, match) {
    const domain = normalizeDomain(match.site.domain);
    const key = "block:" + domain + ":" + match.ruleTitle;
    if (isMounted(key)) {
      attachHost();
      return;
    }
    try {
      window.stop();
    } catch (_) {}

    const quotes = Array.isArray(state.quotes) && state.quotes.length > 0
      ? state.quotes
      : ["非開放時段，請先放下手機"];
    const quote = pickQuote(quotes, domain, new Date());
    const alarmURL = "phonebiaisle://alarm?site=" + encodeURIComponent(domain);
    const emergencyURL = "phonebiaisle://emergency?site=" + encodeURIComponent(domain);

    mountOverlay(key, `
      <style>
        :host { all: initial; }
        .wrap {
          box-sizing: border-box;
          width: 100%; height: 100%;
          position: relative;
          background: linear-gradient(rgba(11, 11, 10, 0.5), rgba(11, 11, 10, 0.2) 30%, rgba(11, 11, 10, 0.85));
          color: #F2ECE1;
          font-family: -apple-system, BlinkMacSystemFont, "SF Pro Display", sans-serif;
          display: flex; flex-direction: column; justify-content: space-between;
          padding: 44px 22px 34px;
          overflow-y: auto;
        }
        .backdrop {
          position: absolute; inset: 0;
          width: 100%; height: 100%;
          object-fit: cover;
        }
        .top {
          display: flex; justify-content: space-between; align-items: center;
          font-family: ui-monospace, SFMono-Regular, monospace;
          font-size: 12px; font-weight: 700; color: #FF8A7E;
          text-shadow: 0 1px 4px #0B0B0A;
        }
        .mid {
          box-sizing: border-box;
          text-align: center; width: 100%; max-width: 420px; margin: auto auto 0;
          background: rgba(11, 11, 10, 0.72);
          border-radius: 18px; padding: 22px 18px;
        }
        .pill {
          display: inline-block;
          background: rgba(224, 69, 56, 0.16);
          border: 1px solid rgba(224, 69, 56, 0.45);
          color: #E04538;
          padding: 6px 12px; border-radius: 999px;
          font-size: 12px; font-weight: 700; margin-bottom: 18px;
        }
        h1 {
          font-size: 22px; line-height: 1.45; margin: 0 0 14px; font-weight: 900;
        }
        .sub {
          font-size: 14px; color: #9B958C; line-height: 1.55; margin: 0 0 18px;
        }
        .rule {
          font-family: ui-monospace, SFMono-Regular, monospace;
          font-size: 12px; color: #D9A74A;
        }
        .actions {
          width: 100%; max-width: 420px; margin: 16px auto 0;
          display: flex; flex-direction: column; gap: 10px;
        }
        .btn-primary {
          display: block; text-align: center; text-decoration: none;
          background: #E04538; color: #F2ECE1;
          font-weight: 800; font-size: 15px;
          padding: 15px 18px; border-radius: 12px;
        }
        .btn-secondary {
          display: block; text-align: center; text-decoration: none;
          background: #1F1D1A; color: #68A691;
          font-weight: 700; font-size: 13px;
          padding: 12px 16px; border-radius: 12px;
          border: 1px solid rgba(104, 166, 145, 0.35);
        }
      </style>
      <canvas class="backdrop"></canvas>
      <div class="wrap">
        <div class="top">
          <span>● WEB-SHIELD · INTERCEPT</span>
          <span>${escapeHTML(domain.toUpperCase())}</span>
        </div>
        <div class="mid">
          <div class="pill">已攔截封鎖網站：${escapeHTML(match.site.displayName || domain)}</div>
          <h1>${escapeHTML(quote)}</h1>
          <p class="sub">Chrono Isle 網站防線已擋下此頁面。請直接關閉分頁，把專注力留給更重要的事。</p>
          <div class="rule">觸發規則：${escapeHTML(match.ruleTitle)}</div>
        </div>
        <div class="actions">
          <a class="btn-primary" href="${alarmURL}">開啟 Chrono Isle 警報畫面</a>
          <a class="btn-secondary" href="${emergencyURL}">真的有急事？申請無聲緊急通行 →</a>
        </div>
      </div>
    `, (shadow) => paintBackdrop(shadow.querySelector(".backdrop")));

    if (state.autoTriggerAlarm) {
      const nowMs = Date.now();
      if (lastTriggeredKey !== domain || nowMs - lastTriggeredAt > 12000) {
        lastTriggeredKey = domain;
        lastTriggeredAt = nowMs;
        setTimeout(() => {
          try {
            window.location.href = alarmURL;
          } catch (_) {}
        }, 120);
      }
    }
  }

  async function handleSyncIfPresent() {
    const hash = window.location.hash || "";
    if (!hash.startsWith(SYNC_HASH_PREFIX) || !isTrustedSyncPage()) return false;

    const [encoded, backdrop = ""] = hash.slice(SYNC_HASH_PREFIX.length).split(SYNC_IMAGE_SEPARATOR);
    if (!encoded) return false;

    try {
      const jsonString = decodeBase64UrlUTF8(encoded);
      const payload = JSON.parse(jsonString);
      if (isValidPayload(payload)) {
        await browser.storage.local.set({ [STORAGE_KEY]: payload, [BACKDROP_KEY]: backdrop });
        showSyncConfirmation(payload);
        try {
          history.replaceState(null, "", window.location.pathname + window.location.search);
        } catch (_) {}
        return true;
      }
    } catch (err) {
      console.warn("Chrono Isle sync parse error:", err);
    }
    return false;
  }

  async function evaluateCurrentPage() {
    const didSync = await handleSyncIfPresent();
    if (didSync || isMounted("sync")) return;

    const host = window.location.hostname || "";
    if (!host) return;

    try {
      const stored = await browser.storage.local.get(STORAGE_KEY);
      const state = stored && stored[STORAGE_KEY];
      if (!state) {
        removeShieldOverlay();
        return;
      }
      const match = evaluateBlock(state, host, new Date());
      if (match) {
        showBlockedScreen(state, match);
      } else {
        removeShieldOverlay();
      }
    } catch (err) {
      console.warn("Chrono Isle evaluate error:", err);
    }
  }

  evaluateCurrentPage();

  const origPushState = history.pushState;
  history.pushState = function (...args) {
    const ret = origPushState.apply(this, args);
    evaluateCurrentPage();
    return ret;
  };
  const origReplaceState = history.replaceState;
  history.replaceState = function (...args) {
    const ret = origReplaceState.apply(this, args);
    evaluateCurrentPage();
    return ret;
  };
  window.addEventListener("popstate", evaluateCurrentPage);
  window.addEventListener("hashchange", evaluateCurrentPage);
  document.addEventListener("visibilitychange", () => {
    if (!document.hidden) evaluateCurrentPage();
  });
  setInterval(evaluateCurrentPage, 1500);
})();
