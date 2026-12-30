const STORAGE_KEY = "phonebia_state";

browser.runtime.onInstalled.addListener(async () => {
  const existing = await browser.storage.local.get(STORAGE_KEY);
  if (!existing || !existing[STORAGE_KEY]) {
    await browser.storage.local.set({
      [STORAGE_KEY]: {
        v: 1,
        syncedAt: 0,
        autoTriggerAlarm: true,
        websites: [],
        schedules: [],
        quickLockEndsAt: null,
        passes: [],
        quotes: ["非開放時段，請先放下手機"]
      }
    });
  }
});

// 內建背景圖由這裡讀出來交給封鎖畫面；網頁裡直接載入會被部分網站的安全政策擋掉
async function readDefaultBackdrop() {
  const response = await fetch(browser.runtime.getURL("backdrop.jpg"));
  const bytes = new Uint8Array(await response.arrayBuffer());
  let binary = "";
  for (let i = 0; i < bytes.length; i += 8192) {
    binary += String.fromCharCode(...bytes.subarray(i, i + 8192));
  }
  return btoa(binary);
}

browser.runtime.onMessage.addListener((message, _sender, sendResponse) => {
  if (!message || message.type !== "default-backdrop") return false;
  readDefaultBackdrop().then(sendResponse, () => sendResponse(""));
  return true;
});
