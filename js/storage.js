window.KasirJeils = window.KasirJeils || {};

(function (app) {
  "use strict";

  const keys = app.CONFIG.STORAGE_KEYS;
  let storageAvailable = true;
  const fallback = {
    menus: null,
    transactions: null,
    paperSize: app.CONFIG.DEFAULT_PAPER_SIZE,
    qrisPayload: ""
  };

  function clone(data) {
    return JSON.parse(JSON.stringify(data));
  }

  function checkStorage() {
    try {
      const k = "__kasir_jeils_probe__";
      window.localStorage.setItem(k, "1");
      window.localStorage.removeItem(k);
      return true;
    } catch (error) {
      return false;
    }
  }

  function readKey(key) {
    if (!storageAvailable) return null;
    try {
      const raw = window.localStorage.getItem(key);
      return raw ? JSON.parse(raw) : null;
    } catch (error) {
      return null;
    }
  }

  function writeKey(key, value) {
    if (!storageAvailable) return false;
    try {
      window.localStorage.setItem(key, JSON.stringify(value));
      return true;
    } catch (error) {
      storageAvailable = false;
      return false;
    }
  }

  app.storage = {
    init() {
      storageAvailable = checkStorage();
      if (!storageAvailable) {
        fallback.menus = clone(app.DEFAULT_MENUS);
        fallback.transactions = app.buildDefaultTransactions();
        return {
          ok: false,
          error: "Penyimpanan browser (localStorage) tidak tersedia. Perubahan hanya berlaku selama tab ini terbuka."
        };
      }

      if (!Array.isArray(readKey(keys.MENU))) {
        writeKey(keys.MENU, app.DEFAULT_MENUS);
      }
      if (!Array.isArray(readKey(keys.TRANSACTIONS))) {
        writeKey(keys.TRANSACTIONS, app.buildDefaultTransactions());
      }
      return { ok: true, error: "" };
    },

    getMenus() {
      if (!storageAvailable) return clone(fallback.menus || app.DEFAULT_MENUS);
      const data = readKey(keys.MENU);
      if (!Array.isArray(data)) {
        const defaults = clone(app.DEFAULT_MENUS);
        writeKey(keys.MENU, defaults);
        return defaults;
      }
      return data;
    },

    saveMenus(menus) {
      if (!storageAvailable) {
        fallback.menus = clone(menus);
        return false;
      }
      return writeKey(keys.MENU, menus);
    },

    getTransactions() {
      if (!storageAvailable) return clone(fallback.transactions || []);
      const data = readKey(keys.TRANSACTIONS);
      if (!Array.isArray(data)) {
        const defaults = app.buildDefaultTransactions();
        writeKey(keys.TRANSACTIONS, defaults);
        return defaults;
      }
      return data;
    },

    saveTransactions(transactions) {
      if (!storageAvailable) {
        fallback.transactions = clone(transactions);
        return false;
      }
      return writeKey(keys.TRANSACTIONS, transactions);
    },

    getPaperSize() {
      if (!storageAvailable) return fallback.paperSize || app.CONFIG.DEFAULT_PAPER_SIZE;
      try {
        return window.localStorage.getItem(keys.PAPER_SIZE) === "80mm" ? "80mm" : "58mm";
      } catch (error) {
        return app.CONFIG.DEFAULT_PAPER_SIZE;
      }
    },

    setPaperSize(size) {
      const normalized = size === "80mm" ? "80mm" : "58mm";
      if (!storageAvailable) {
        fallback.paperSize = normalized;
        return;
      }
      try {
        window.localStorage.setItem(keys.PAPER_SIZE, normalized);
      } catch (error) {
        // Abaikan jika kuota penuh
      }
    },

    getQrisPayload() {
      if (!storageAvailable) return fallback.qrisPayload || "";
      try {
        return window.localStorage.getItem(keys.QRIS_PAYLOAD) || "";
      } catch (error) {
        return "";
      }
    },

    setQrisPayload(payload) {
      const value = String(payload || "").trim();
      if (!storageAvailable) {
        fallback.qrisPayload = value;
        return false;
      }
      try {
        if (value) {
          window.localStorage.setItem(keys.QRIS_PAYLOAD, value);
        } else {
          window.localStorage.removeItem(keys.QRIS_PAYLOAD);
        }
        return true;
      } catch (error) {
        return false;
      }
    },

    resetMenus() {
      const defaults = clone(app.DEFAULT_MENUS);
      this.saveMenus(defaults);
      return defaults;
    },

    resetDemoData() {
      const defaults = clone(app.DEFAULT_MENUS);
      const defaultTx = app.buildDefaultTransactions();
      this.saveMenus(defaults);
      this.saveTransactions(defaultTx);
      return { menus: defaults, transactions: defaultTx };
    }
  };
})(window.KasirJeils);
