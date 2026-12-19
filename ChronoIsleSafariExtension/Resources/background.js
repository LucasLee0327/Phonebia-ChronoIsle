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
