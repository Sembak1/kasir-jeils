window.KasirJeils = window.KasirJeils || {};

(function (app) {
  "use strict";

  const state = {
    menus: [],
    transactions: [],
    cart: [],
    currentCategory: "Semua",
    searchQuery: "",
    paymentMethod: "Tunai",
    cashInputMode: "ribu",
    paperSize: "58mm",
    qrisPayload: "",
    activeDynamicQris: null,
    activeReceiptTx: null,
    confirmCallback: null
  };

  let clockInterval = null;
  let deferredInstallPrompt = null;

  function setupPwa() {
    const installBtn = document.getElementById("btn-install-pwa");

    window.addEventListener("beforeinstallprompt", function (event) {
      event.preventDefault();
      deferredInstallPrompt = event;
      if (installBtn) {
        installBtn.classList.remove("hidden");
        installBtn.classList.add("inline-flex");
      }
    });

    if (installBtn) {
      installBtn.addEventListener("click", async function () {
        if (!deferredInstallPrompt) return;
        deferredInstallPrompt.prompt();
        const choice = await deferredInstallPrompt.userChoice;
        if (choice && choice.outcome === "accepted") {
          app.utils.showToast("Kasir Jeil's sedang di-install!", "success");
        }
        deferredInstallPrompt = null;
        installBtn.classList.add("hidden");
        installBtn.classList.remove("inline-flex");
      });
    }

    window.addEventListener("appinstalled", function () {
      deferredInstallPrompt = null;
      if (installBtn) {
        installBtn.classList.add("hidden");
        installBtn.classList.remove("inline-flex");
      }
      app.utils.showToast("Kasir Jeil's berhasil di-install sebagai aplikasi!", "success");
    });

    if ("serviceWorker" in navigator && (window.location.protocol === "https:" || window.location.protocol === "http:")) {
      navigator.serviceWorker
        .register("./sw.js", { updateViaCache: "none" })
        .then(function (reg) {
          if (reg && typeof reg.update === "function") reg.update();
        })
        .catch(function () {
          // Abaikan jika registrasi gagal (mis. mode incognito ketat)
        });
    }
  }

  function getCartTotal() {
    return state.cart.reduce(function (sum, item) {
      return sum + item.price * item.qty;
    }, 0);
  }

  function getSelectedDate() {
    const input = document.getElementById("history-date-filter");
    return (input && input.value) || app.utils.getTodayDateString();
  }

  function getFilteredTransactions() {
    const selectedDate = getSelectedDate();
    return state.transactions.filter(function (tx) {
      return tx.date === selectedDate;
    });
  }

  function getCashReceived() {
    const cashInput = document.getElementById("cash-received-input");
    const rawNum = app.utils.parseDigits(cashInput && cashInput.value);
    return state.cashInputMode === "ribu" ? rawNum * 1000 : rawNum;
  }

  function setCashReceivedAmount(rupiahAmount) {
    const cashInput = document.getElementById("cash-received-input");
    if (!cashInput) return;
    if (!rupiahAmount || rupiahAmount <= 0) {
      cashInput.value = "";
    } else if (state.cashInputMode === "ribu") {
      const ribuVal = Math.round(rupiahAmount / 1000);
      cashInput.value = app.utils.formatNumberID(ribuVal);
    } else {
      cashInput.value = app.utils.formatNumberID(rupiahAmount);
    }
    syncCashInputUI();
  }

  function syncCashInputUI() {
    const cashInput = document.getElementById("cash-received-input");
    const clearBtn = document.getElementById("btn-clear-cash");
    const thousandBtn = document.getElementById("btn-cash-thousand");
    const prefix = document.getElementById("cash-unit-prefix");
    const suffix = document.getElementById("cash-unit-suffix");
    const hint = document.getElementById("cash-parsed-hint");
    const modeRpBtn = document.getElementById("cash-mode-rp");
    const modeRibuBtn = document.getElementById("cash-mode-ribu");

    const isRibu = state.cashInputMode === "ribu";
    const activeModeCls = "px-2.5 py-1 rounded-md font-bold bg-white text-jeilBlue-900 shadow-sm transition";
    const idleModeCls = "px-2.5 py-1 rounded-md font-bold text-slate-600 hover:text-jeilBlue-900 transition";

    if (modeRpBtn) {
      modeRpBtn.className = isRibu ? idleModeCls : activeModeCls;
      modeRpBtn.setAttribute("aria-pressed", String(!isRibu));
    }
    if (modeRibuBtn) {
      modeRibuBtn.className = isRibu ? activeModeCls : idleModeCls;
      modeRibuBtn.setAttribute("aria-pressed", String(isRibu));
    }
    if (prefix) prefix.textContent = "Rp";
    if (suffix) suffix.classList.toggle("hidden", !isRibu);
    if (cashInput) {
      cashInput.placeholder = isRibu ? "50" : "50.000";
      cashInput.classList.toggle("pr-20", isRibu);
      cashInput.classList.toggle("pr-9", !isRibu);
    }
    if (thousandBtn) thousandBtn.classList.toggle("hidden", isRibu);

    const hasValue = Boolean(cashInput && cashInput.value.trim() !== "");
    if (clearBtn) clearBtn.classList.toggle("hidden", !hasValue);

    const rupiah = getCashReceived();
    if (hint) hint.textContent = "= " + app.utils.formatRupiah(rupiah);
  }

  function calculateChange() {
    syncCashInputUI();
    app.ui.renderChange(state.paymentMethod, getCartTotal(), getCashReceived());
  }

  function refreshQrisView() {
    if (state.paymentMethod !== "QRIS") {
      state.activeDynamicQris = null;
      return;
    }
    state.activeDynamicQris = app.ui.renderQrisSection(state.qrisPayload, getCartTotal());
  }

  function resetQrisConfirmedCheckbox() {
    const checkbox = document.getElementById("qris-confirmed-checkbox");
    if (checkbox) checkbox.checked = false;
  }

  function openQrisSetupModal() {
    const input = document.getElementById("qris-payload-input");
    const removeBtn = document.getElementById("btn-remove-qris");
    if (input) input.value = state.qrisPayload || "";
    if (removeBtn) removeBtn.classList.toggle("hidden", !state.qrisPayload);
    if (state.qrisPayload) {
      app.ui.renderQrisSetupFeedback(app.qris.validateAndParse(state.qrisPayload));
    } else {
      app.ui.renderQrisSetupFeedback(null);
    }

    const modal = document.getElementById("qris-setup-modal");
    if (modal) {
      modal.classList.remove("hidden");
      modal.classList.add("flex");
    }
    if (input) input.focus();
  }

  function closeQrisSetupModal() {
    const modal = document.getElementById("qris-setup-modal");
    if (modal) {
      modal.classList.add("hidden");
      modal.classList.remove("flex");
    }
  }

  function openQrisDisplayModal() {
    const total = getCartTotal();
    if (!state.qrisPayload || total <= 0) {
      app.utils.showToast("Atur QRIS dan tambahkan pesanan terlebih dahulu.", "error");
      return;
    }
    const dynamicResult = app.qris.toDynamic(state.qrisPayload, total);
    if (!dynamicResult.ok) {
      app.utils.showToast(dynamicResult.error, "error");
      return;
    }
    state.activeDynamicQris = dynamicResult;
    app.ui.renderQrisDisplayModal(dynamicResult);
    const modal = document.getElementById("qris-display-modal");
    if (modal) {
      modal.classList.remove("hidden");
      modal.classList.add("flex");
    }
  }

  function closeQrisDisplayModal() {
    const modal = document.getElementById("qris-display-modal");
    if (modal) {
      modal.classList.add("hidden");
      modal.classList.remove("flex");
    }
  }

  function switchTab(tabName) {
    document.querySelectorAll(".tab-content").forEach(function (el) {
      el.classList.add("hidden");
    });
    const target = document.getElementById("tab-" + tabName);
    if (target) target.classList.remove("hidden");

    document.querySelectorAll(".tab-btn").forEach(function (btn) {
      const active = btn.dataset.tab === tabName;
      btn.setAttribute("aria-selected", String(active));
      if (active) {
        btn.classList.add("bg-jeilOrange-500", "text-white", "shadow-sm");
        btn.classList.remove("text-blue-100");
      } else {
        btn.classList.remove("bg-jeilOrange-500", "text-white", "shadow-sm");
        btn.classList.add("text-blue-100");
      }
    });

    const mobileBar = document.getElementById("mobile-cart-bar");
    if (mobileBar) {
      mobileBar.classList.toggle("hidden", tabName !== "kasir");
    }

    if (tabName === "riwayat") {
      app.ui.renderHistory(getFilteredTransactions());
    } else if (tabName === "menu") {
      app.ui.renderManageMenu(state.menus);
    }
  }

  function toggleMobileCart(show) {
    const panel = document.getElementById("cart-panel");
    if (!panel) return;
    panel.classList.toggle("hidden", !show);
  }

  function addToCart(menuId) {
    const menu = state.menus.find(function (m) {
      return m.id === menuId;
    });
    if (!menu) return;

    const existing = state.cart.find(function (c) {
      return c.id === menuId;
    });
    if (existing) {
      existing.qty += 1;
      existing.price = menu.price;
      existing.name = menu.name;
    } else {
      state.cart.push({ id: menu.id, name: menu.name, price: menu.price, qty: 1 });
    }

    app.ui.renderCart(state.cart, getCartTotal());
    app.ui.renderPosMenu(state.menus, state.cart, state.currentCategory, state.searchQuery);
    calculateChange();
    resetQrisConfirmedCheckbox();
    refreshQrisView();
    app.utils.showToast(menu.name + " ditambahkan", "success");
  }

  function updateCartQty(menuId, delta) {
    const item = state.cart.find(function (c) {
      return c.id === menuId;
    });
    if (!item) return;

    item.qty += delta;
    if (item.qty <= 0) {
      state.cart = state.cart.filter(function (c) {
        return c.id !== menuId;
      });
    }

    app.ui.renderCart(state.cart, getCartTotal());
    app.ui.renderPosMenu(state.menus, state.cart, state.currentCategory, state.searchQuery);
    calculateChange();
    resetQrisConfirmedCheckbox();
    refreshQrisView();
  }

  function removeFromCart(menuId) {
    state.cart = state.cart.filter(function (c) {
      return c.id !== menuId;
    });
    app.ui.renderCart(state.cart, getCartTotal());
    app.ui.renderPosMenu(state.menus, state.cart, state.currentCategory, state.searchQuery);
    calculateChange();
    resetQrisConfirmedCheckbox();
    refreshQrisView();
  }

  function clearCart() {
    state.cart = [];
    const noteInput = document.getElementById("order-note-input");
    const cashInput = document.getElementById("cash-received-input");
    if (noteInput) noteInput.value = "";
    if (cashInput) cashInput.value = "";
    app.ui.renderCart(state.cart, 0);
    app.ui.renderPosMenu(state.menus, state.cart, state.currentCategory, state.searchQuery);
    calculateChange();
    resetQrisConfirmedCheckbox();
    refreshQrisView();
  }

  function openReceiptModal(tx) {
    state.activeReceiptTx = tx;
    app.ui.renderReceipt(tx, state.paperSize);
    const modal = document.getElementById("receipt-modal");
    if (modal) {
      modal.classList.remove("hidden");
      modal.classList.add("flex");
    }
  }

  function closeReceiptModal() {
    const modal = document.getElementById("receipt-modal");
    if (modal) {
      modal.classList.add("hidden");
      modal.classList.remove("flex");
    }
  }

  function openConfirmModal(title, message, callback) {
    const titleEl = document.getElementById("confirm-title");
    const msgEl = document.getElementById("confirm-message");
    if (titleEl) titleEl.textContent = title;
    if (msgEl) msgEl.textContent = message;
    state.confirmCallback = callback;

    const modal = document.getElementById("confirm-modal");
    if (modal) {
      modal.classList.remove("hidden");
      modal.classList.add("flex");
    }
  }

  function closeConfirmModal() {
    const modal = document.getElementById("confirm-modal");
    if (modal) {
      modal.classList.add("hidden");
      modal.classList.remove("flex");
    }
    state.confirmCallback = null;
  }

  function processTransaction() {
    if (state.cart.length === 0) {
      app.utils.showToast("Keranjang masih kosong!", "error");
      return;
    }

    const total = getCartTotal();
    let paid = total;
    let change = 0;

    if (state.paymentMethod === "Tunai") {
      const cashInput = document.getElementById("cash-received-input");
      const cashVal = getCashReceived();
      if (cashVal < total) {
        app.utils.showToast("Uang tunai yang diterima kurang!", "error");
        if (cashInput) cashInput.focus();
        return;
      }
      paid = cashVal;
      change = cashVal - total;
    } else if (state.paymentMethod === "QRIS" && state.qrisPayload) {
      const checkbox = document.getElementById("qris-confirmed-checkbox");
      if (checkbox && !checkbox.checked) {
        app.utils.showToast("Centang konfirmasi pembayaran QRIS sudah masuk terlebih dahulu.", "error");
        checkbox.focus();
        return;
      }
    }

    const noteInput = document.getElementById("order-note-input");
    const note = noteInput ? noteInput.value.trim() : "";
    const dateString = app.utils.getTodayDateString();
    const txNumber = app.utils.generateTxNumber(state.transactions, dateString);
    const timeString = app.utils.getCurrentTimeWIB();

    const newTx = {
      id: "tx_" + Date.now(),
      txNumber: txNumber,
      date: dateString,
      time: timeString,
      items: state.cart.map(function (item) {
        return { id: item.id, name: item.name, price: item.price, qty: item.qty };
      }),
      totalItems: state.cart.reduce(function (sum, item) {
        return sum + item.qty;
      }, 0),
      total: total,
      method: state.paymentMethod,
      paid: paid,
      change: change,
      note: note
    };

    state.transactions.unshift(newTx);
    app.storage.saveTransactions(state.transactions);
    app.ui.updateHeaderStats(state.transactions);
    app.ui.renderHistory(getFilteredTransactions());

    openReceiptModal(newTx);
    clearCart();
    toggleMobileCart(false);
    app.utils.showToast("Transaksi " + txNumber + " berhasil disimpan!", "success");
  }

  function resetMenuForm() {
    const form = document.getElementById("menu-form");
    const idInput = document.getElementById("edit-menu-id");
    const titleEl = document.getElementById("menu-form-title");
    const saveBtn = document.getElementById("save-menu-btn");
    const cancelBtn = document.getElementById("cancel-edit-btn");

    if (form) form.reset();
    if (idInput) idInput.value = "";
    if (titleEl) {
      titleEl.innerHTML =
        '<i class="fa-solid fa-plus-circle text-jeilOrange-400" aria-hidden="true"></i><span>Tambah Menu Baru</span>';
    }
    if (saveBtn) {
      saveBtn.innerHTML =
        '<i class="fa-solid fa-floppy-disk" aria-hidden="true"></i><span>Simpan Menu</span>';
    }
    if (cancelBtn) cancelBtn.classList.add("hidden");
  }

  function handleSaveMenu(event) {
    event.preventDefault();
    const id = document.getElementById("edit-menu-id").value;
    const name = document.getElementById("menu-name-input").value.trim();
    const price = Number(document.getElementById("menu-price-input").value);
    const category = document.getElementById("menu-category-input").value;

    if (!name || price <= 0) {
      app.utils.showToast("Mohon isi nama dan harga yang valid!", "error");
      return;
    }

    if (id) {
      const idx = state.menus.findIndex(function (m) {
        return m.id === id;
      });
      if (idx !== -1) {
        state.menus[idx] = { id: id, name: name, price: price, category: category };
        state.cart.forEach(function (c) {
          if (c.id === id) {
            c.name = name;
            c.price = price;
          }
        });
        app.utils.showToast('Menu "' + name + '" berhasil diperbarui!', "success");
      }
    } else {
      state.menus.push({
        id: "m_" + Date.now(),
        name: name,
        price: price,
        category: category
      });
      app.utils.showToast('Menu "' + name + '" berhasil ditambahkan!', "success");
    }

    app.storage.saveMenus(state.menus);
    resetMenuForm();
    app.ui.renderManageMenu(state.menus);
    app.ui.renderPosMenu(state.menus, state.cart, state.currentCategory, state.searchQuery);
    app.ui.renderCart(state.cart, getCartTotal());
    refreshQrisView();
  }

  function editMenu(id) {
    const menu = state.menus.find(function (m) {
      return m.id === id;
    });
    if (!menu) return;

    document.getElementById("edit-menu-id").value = menu.id;
    document.getElementById("menu-name-input").value = menu.name;
    document.getElementById("menu-price-input").value = String(menu.price);
    document.getElementById("menu-category-input").value = menu.category;

    document.getElementById("menu-form-title").innerHTML =
      '<i class="fa-solid fa-pen-to-square text-jeilOrange-400" aria-hidden="true"></i><span>Edit Menu</span>';
    document.getElementById("save-menu-btn").innerHTML =
      '<i class="fa-solid fa-check" aria-hidden="true"></i><span>Update Menu</span>';
    document.getElementById("cancel-edit-btn").classList.remove("hidden");
    document.getElementById("menu-name-input").focus();
  }

  function bindEvents() {
    // Tab navigation
    document.querySelectorAll(".tab-btn").forEach(function (btn) {
      btn.addEventListener("click", function () {
        switchTab(btn.dataset.tab);
      });
    });

    // Search & category filter
    const searchInput = document.getElementById("search-menu-input");
    if (searchInput) {
      searchInput.addEventListener("input", function (event) {
        state.searchQuery = event.target.value;
        app.ui.renderPosMenu(state.menus, state.cart, state.currentCategory, state.searchQuery);
      });
    }

    const catContainer = document.getElementById("category-filters");
    if (catContainer) {
      catContainer.addEventListener("click", function (event) {
        const btn = event.target.closest(".cat-btn");
        if (!btn) return;
        state.currentCategory = btn.dataset.cat;
        app.ui.renderCategoryButtons(state.currentCategory);
        app.ui.renderPosMenu(state.menus, state.cart, state.currentCategory, state.searchQuery);
      });
    }

    // Menu grid add-to-cart
    const menuGrid = document.getElementById("pos-menu-grid");
    if (menuGrid) {
      menuGrid.addEventListener("click", function (event) {
        const btn = event.target.closest("[data-add-menu]");
        if (btn) addToCart(btn.dataset.addMenu);
      });
    }

    // Cart item actions
    const cartContainer = document.getElementById("cart-items-container");
    if (cartContainer) {
      cartContainer.addEventListener("click", function (event) {
        const qtyBtn = event.target.closest("[data-qty-id]");
        if (qtyBtn) {
          updateCartQty(qtyBtn.dataset.qtyId, Number(qtyBtn.dataset.qtyDelta));
          return;
        }
        const rmBtn = event.target.closest("[data-remove-cart]");
        if (rmBtn) removeFromCart(rmBtn.dataset.removeCart);
      });
    }

    // Cart clear & mobile drawer
    const clearBtn = document.getElementById("btn-clear-cart");
    if (clearBtn) clearBtn.addEventListener("click", clearCart);

    const openMobileBtn = document.getElementById("btn-open-cart-mobile");
    const closeMobileBtn = document.getElementById("btn-close-cart-mobile");
    const cartPanel = document.getElementById("cart-panel");
    if (openMobileBtn) {
      openMobileBtn.addEventListener("click", function () {
        toggleMobileCart(true);
      });
    }
    if (closeMobileBtn) {
      closeMobileBtn.addEventListener("click", function () {
        toggleMobileCart(false);
      });
    }
    if (cartPanel) {
      cartPanel.addEventListener("click", function (event) {
        if (event.target === cartPanel) toggleMobileCart(false);
      });
    }

    // Payment method & quick cash
    document.querySelectorAll("[data-payment]").forEach(function (btn) {
      btn.addEventListener("click", function () {
        state.paymentMethod = btn.dataset.payment;
        app.ui.renderPaymentMethod(state.paymentMethod);
        calculateChange();
        resetQrisConfirmedCheckbox();
        refreshQrisView();
      });
    });

    // QRIS Dinamis setup & display modal events
    ["btn-open-qris-setup", "btn-edit-qris-idle", "btn-edit-qris-active"].forEach(function (id) {
      const el = document.getElementById(id);
      if (el) el.addEventListener("click", openQrisSetupModal);
    });

    const enlargeQrisBtn = document.getElementById("btn-enlarge-qris");
    if (enlargeQrisBtn) enlargeQrisBtn.addEventListener("click", openQrisDisplayModal);

    ["btn-close-qris-setup", "btn-cancel-qris-setup"].forEach(function (id) {
      const el = document.getElementById(id);
      if (el) el.addEventListener("click", closeQrisSetupModal);
    });

    const qrisSetupModal = document.getElementById("qris-setup-modal");
    if (qrisSetupModal) {
      qrisSetupModal.addEventListener("click", function (event) {
        if (event.target === qrisSetupModal) closeQrisSetupModal();
      });
    }

    const qrisPayloadInput = document.getElementById("qris-payload-input");
    if (qrisPayloadInput) {
      qrisPayloadInput.addEventListener("input", function () {
        const val = qrisPayloadInput.value.trim();
        if (!val) {
          app.ui.renderQrisSetupFeedback(null);
          return;
        }
        app.ui.renderQrisSetupFeedback(app.qris.validateAndParse(val));
      });
    }

    const qrisImageInput = document.getElementById("qris-image-file-input");
    if (qrisImageInput) {
      qrisImageInput.addEventListener("change", async function (event) {
        const file = event.target.files && event.target.files[0];
        if (!file) return;
        const result = await app.qris.scanImageFile(file);
        if (result.ok) {
          if (qrisPayloadInput) qrisPayloadInput.value = result.payload;
          app.ui.renderQrisSetupFeedback(result);
          app.utils.showToast("QRIS berhasil dibaca dari gambar!", "success");
        } else {
          app.ui.renderQrisSetupFeedback(result);
          app.utils.showToast(result.error, "error");
        }
        qrisImageInput.value = "";
      });
    }

    const saveQrisBtn = document.getElementById("btn-save-qris");
    if (saveQrisBtn) {
      saveQrisBtn.addEventListener("click", function () {
        const val = qrisPayloadInput ? qrisPayloadInput.value : "";
        const result = app.qris.validateAndParse(val);
        if (!result.ok) {
          app.ui.renderQrisSetupFeedback(result);
          app.utils.showToast(result.error, "error");
          return;
        }
        state.qrisPayload = result.payload;
        app.storage.setQrisPayload(state.qrisPayload);
        closeQrisSetupModal();
        refreshQrisView();
        app.utils.showToast("QRIS " + result.merchantName + " berhasil disimpan!", "success");
      });
    }

    const removeQrisBtn = document.getElementById("btn-remove-qris");
    if (removeQrisBtn) {
      removeQrisBtn.addEventListener("click", function () {
        state.qrisPayload = "";
        app.storage.setQrisPayload("");
        closeQrisSetupModal();
        refreshQrisView();
        app.utils.showToast("Pengaturan QRIS dihapus.", "success");
      });
    }

    const closeQrisDisplayBtn = document.getElementById("btn-close-qris-display");
    if (closeQrisDisplayBtn) closeQrisDisplayBtn.addEventListener("click", closeQrisDisplayModal);

    const qrisDisplayModal = document.getElementById("qris-display-modal");
    if (qrisDisplayModal) {
      qrisDisplayModal.addEventListener("click", function (event) {
        if (event.target === qrisDisplayModal) closeQrisDisplayModal();
      });
    }

    const confirmQrisPaidBtn = document.getElementById("btn-confirm-qris-paid");
    if (confirmQrisPaidBtn) {
      confirmQrisPaidBtn.addEventListener("click", function () {
        const checkbox = document.getElementById("qris-confirmed-checkbox");
        if (checkbox) checkbox.checked = true;
        closeQrisDisplayModal();
        processTransaction();
      });
    }

    const cashInput = document.getElementById("cash-received-input");
    if (cashInput) {
      cashInput.addEventListener("input", function () {
        const digits = app.utils.parseDigits(cashInput.value);
        cashInput.value = app.utils.formatNumberID(digits);
        calculateChange();
      });
    }

    const clearCashBtn = document.getElementById("btn-clear-cash");
    if (clearCashBtn) {
      clearCashBtn.addEventListener("click", function () {
        if (cashInput) {
          cashInput.value = "";
          cashInput.focus();
        }
        calculateChange();
      });
    }

    const cashThousandBtn = document.getElementById("btn-cash-thousand");
    if (cashThousandBtn) {
      cashThousandBtn.addEventListener("click", function () {
        if (!cashInput) return;
        const current = app.utils.parseDigits(cashInput.value);
        if (current <= 0) {
          cashInput.focus();
          return;
        }
        const nextVal = current * 1000;
        if (nextVal <= 100000000) {
          cashInput.value = app.utils.formatNumberID(nextVal);
        }
        calculateChange();
      });
    }

    document.querySelectorAll("[data-cash-mode]").forEach(function (btn) {
      btn.addEventListener("click", function () {
        const nextMode = btn.dataset.cashMode === "ribu" ? "ribu" : "rp";
        if (nextMode === state.cashInputMode) return;
        const currentRupiah = getCashReceived();
        state.cashInputMode = nextMode;
        if (currentRupiah > 0) {
          setCashReceivedAmount(currentRupiah);
        }
        calculateChange();
      });
    });

    document.querySelectorAll("[data-quick-cash]").forEach(function (btn) {
      btn.addEventListener("click", function () {
        const val = btn.dataset.quickCash;
        const targetAmount = val === "exact" ? getCartTotal() : Number(val);
        if (val === "exact" && state.cashInputMode === "ribu" && targetAmount % 1000 !== 0) {
          state.cashInputMode = "rp";
        }
        setCashReceivedAmount(targetAmount);
        calculateChange();
      });
    });

    const checkoutBtn = document.getElementById("checkout-btn");
    if (checkoutBtn) checkoutBtn.addEventListener("click", processTransaction);

    // Manage menu form & table actions
    const menuForm = document.getElementById("menu-form");
    if (menuForm) menuForm.addEventListener("submit", handleSaveMenu);

    const cancelEditBtn = document.getElementById("cancel-edit-btn");
    if (cancelEditBtn) cancelEditBtn.addEventListener("click", resetMenuForm);

    const resetDefaultMenuBtn = document.getElementById("btn-reset-default-menu");
    if (resetDefaultMenuBtn) {
      resetDefaultMenuBtn.addEventListener("click", function () {
        openConfirmModal(
          "Pulihkan Menu Default?",
          "Daftar menu akan dikembalikan ke 11 menu soto default.",
          function () {
            state.menus = app.storage.resetMenus();
            app.ui.renderManageMenu(state.menus);
            app.ui.renderPosMenu(state.menus, state.cart, state.currentCategory, state.searchQuery);
            app.utils.showToast("Menu default berhasil dipulihkan!", "success");
          }
        );
      });
    }

    const manageTbody = document.getElementById("manage-menu-tbody");
    if (manageTbody) {
      manageTbody.addEventListener("click", function (event) {
        const editBtn = event.target.closest("[data-edit-menu]");
        if (editBtn) {
          editMenu(editBtn.dataset.editMenu);
          return;
        }
        const delBtn = event.target.closest("[data-delete-menu]");
        if (delBtn) {
          const target = state.menus.find(function (m) {
            return m.id === delBtn.dataset.deleteMenu;
          });
          if (!target) return;
          openConfirmModal(
            "Hapus Menu?",
            'Yakin ingin menghapus "' + target.name + '" dari daftar menu?',
            function () {
              state.menus = state.menus.filter(function (m) {
                return m.id !== target.id;
              });
              state.cart = state.cart.filter(function (c) {
                return c.id !== target.id;
              });
              app.storage.saveMenus(state.menus);
              app.ui.renderManageMenu(state.menus);
              app.ui.renderPosMenu(state.menus, state.cart, state.currentCategory, state.searchQuery);
              app.ui.renderCart(state.cart, getCartTotal());
              refreshQrisView();
              app.utils.showToast('Menu "' + target.name + '" telah dihapus.', "success");
            }
          );
        }
      });
    }

    // History filter & export
    const dateFilter = document.getElementById("history-date-filter");
    if (dateFilter) {
      dateFilter.addEventListener("change", function () {
        app.ui.renderHistory(getFilteredTransactions());
      });
    }

    const excelBtn = document.getElementById("btn-export-excel");
    if (excelBtn) {
      excelBtn.addEventListener("click", function () {
        const res = app.exporter.exportToExcel(getFilteredTransactions(), getSelectedDate());
        app.utils.showToast(res.message, res.ok ? "success" : "error");
      });
    }

    const csvBtn = document.getElementById("btn-export-csv");
    if (csvBtn) {
      csvBtn.addEventListener("click", function () {
        const res = app.exporter.exportToCSV(getFilteredTransactions(), getSelectedDate());
        app.utils.showToast(res.message, res.ok ? "success" : "error");
      });
    }

    const historyTbody = document.getElementById("history-tbody");
    if (historyTbody) {
      historyTbody.addEventListener("click", function (event) {
        const printBtn = event.target.closest("[data-print-tx]");
        if (printBtn) {
          const tx = state.transactions.find(function (t) {
            return t.id === printBtn.dataset.printTx;
          });
          if (tx) openReceiptModal(tx);
          return;
        }
        const delBtn = event.target.closest("[data-delete-tx]");
        if (delBtn) {
          const tx = state.transactions.find(function (t) {
            return t.id === delBtn.dataset.deleteTx;
          });
          if (!tx) return;
          openConfirmModal(
            "Hapus Transaksi?",
            "Apakah Anda yakin ingin menghapus nota #" + tx.txNumber + "?",
            function () {
              state.transactions = state.transactions.filter(function (t) {
                return t.id !== tx.id;
              });
              app.storage.saveTransactions(state.transactions);
              app.ui.updateHeaderStats(state.transactions);
              app.ui.renderHistory(getFilteredTransactions());
              app.utils.showToast("Nota #" + tx.txNumber + " dihapus.", "success");
            }
          );
        }
      });
    }

    // Receipt modal & thermal paper size
    document.querySelectorAll(".paper-btn").forEach(function (btn) {
      btn.addEventListener("click", function () {
        state.paperSize = btn.dataset.paperSize;
        app.storage.setPaperSize(state.paperSize);
        if (state.activeReceiptTx) {
          app.ui.renderReceipt(state.activeReceiptTx, state.paperSize);
        }
      });
    });

    const printReceiptBtn = document.getElementById("btn-print-receipt");
    if (printReceiptBtn) {
      printReceiptBtn.addEventListener("click", function () {
        window.print();
      });
    }

    const closeReceiptBtn = document.getElementById("btn-close-receipt");
    if (closeReceiptBtn) closeReceiptBtn.addEventListener("click", closeReceiptModal);

    // Confirm modal buttons
    const confirmCancel = document.getElementById("confirm-cancel-btn");
    const confirmYes = document.getElementById("confirm-yes-btn");
    if (confirmCancel) confirmCancel.addEventListener("click", closeConfirmModal);
    if (confirmYes) {
      confirmYes.addEventListener("click", function () {
        const cb = state.confirmCallback;
        closeConfirmModal();
        if (typeof cb === "function") cb();
      });
    }

    // Keyboard Escape to close overlays
    document.addEventListener("keydown", function (event) {
      if (event.key === "Escape") {
        closeReceiptModal();
        closeConfirmModal();
        closeQrisSetupModal();
        closeQrisDisplayModal();
        toggleMobileCart(false);
      }
    });
  }

  function init() {
    const storageInit = app.storage.init();
    app.ui.renderStorageBanner(storageInit.error);

    state.menus = app.storage.getMenus();
    state.transactions = app.storage.getTransactions();
    state.paperSize = app.storage.getPaperSize();
    state.qrisPayload = app.storage.getQrisPayload();

    const dateFilter = document.getElementById("history-date-filter");
    if (dateFilter) dateFilter.value = app.utils.getTodayDateString();

    app.ui.renderClock();
    clockInterval = window.setInterval(function () {
      app.ui.renderClock();
    }, 1000);

    bindEvents();
    setupPwa();
    app.ui.renderCategoryButtons(state.currentCategory);
    app.ui.renderPaymentMethod(state.paymentMethod);
    syncCashInputUI();
    app.ui.renderPosMenu(state.menus, state.cart, state.currentCategory, state.searchQuery);
    app.ui.renderCart(state.cart, 0);
    app.ui.renderManageMenu(state.menus);
    app.ui.renderHistory(getFilteredTransactions());
    app.ui.updateHeaderStats(state.transactions);

    window.addEventListener("beforeunload", function () {
      if (clockInterval) window.clearInterval(clockInterval);
    });
  }

  if (document.readyState === "loading") {
    document.addEventListener("DOMContentLoaded", init);
  } else {
    init();
  }
})(window.KasirJeils);
