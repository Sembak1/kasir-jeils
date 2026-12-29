window.KasirJeils = window.KasirJeils || {};

(function (app) {
  "use strict";

  const escapeHtml = function (v) {
    return app.utils.escapeHtml(v);
  };
  const formatRupiah = function (n) {
    return app.utils.formatRupiah(n);
  };

  app.ui = {
    renderClock() {
      const el = document.getElementById("current-datetime-display");
      if (el) el.textContent = app.utils.formatClockWIB();
    },

    renderStorageBanner(errorMessage) {
      const banner = document.getElementById("storage-banner");
      if (!banner) return;
      if (errorMessage) {
        banner.textContent = errorMessage;
        banner.classList.remove("hidden");
      } else {
        banner.classList.add("hidden");
      }
    },

    updateHeaderStats(transactions) {
      const today = app.utils.getTodayDateString();
      const todayTx = transactions.filter(function (tx) {
        return tx.date === today;
      });
      const totalOmzet = todayTx.reduce(function (sum, tx) {
        return sum + (Number(tx.total) || 0);
      }, 0);

      const desktop = document.getElementById("header-omzet-desktop");
      const mobile = document.getElementById("header-omzet-mobile");
      const badge = document.getElementById("badge-tx-count");

      if (desktop) desktop.textContent = formatRupiah(totalOmzet);
      if (mobile) mobile.textContent = formatRupiah(totalOmzet);
      if (badge) badge.textContent = String(todayTx.length);
    },

    renderCategoryButtons(activeCategory) {
      document.querySelectorAll(".cat-btn").forEach(function (btn) {
        const isActive = btn.dataset.cat === activeCategory;
        btn.setAttribute("aria-pressed", String(isActive));
        if (isActive) {
          btn.className =
            "cat-btn px-4 py-2 rounded-xl text-xs sm:text-sm font-semibold transition-all bg-jeilBlue-900 text-white shadow-sm min-h-[44px] flex items-center gap-2";
        } else {
          btn.className =
            "cat-btn px-4 py-2 rounded-xl text-xs sm:text-sm font-semibold transition-all bg-slate-100 text-slate-600 hover:bg-jeilOrange-100 hover:text-jeilOrange-700 min-h-[44px] flex items-center gap-2";
        }
      });
    },

    renderPosMenu(menus, cart, currentCategory, searchQuery) {
      const grid = document.getElementById("pos-menu-grid");
      const emptyState = document.getElementById("pos-empty-state");
      if (!grid || !emptyState) return;

      const query = (searchQuery || "").toLowerCase().trim();
      const filtered = menus.filter(function (item) {
        const matchCat = currentCategory === "Semua" || item.category === currentCategory;
        const matchSearch = item.name.toLowerCase().includes(query);
        return matchCat && matchSearch;
      });

      if (filtered.length === 0) {
        grid.innerHTML = "";
        emptyState.classList.remove("hidden");
        return;
      }

      emptyState.classList.add("hidden");
      grid.innerHTML = filtered
        .map(function (item) {
          const inCart = cart.find(function (c) {
            return c.id === item.id;
          });
          const qtyBadge = inCart
            ? '<span class="absolute top-2.5 right-2.5 bg-jeilOrange-500 text-white text-xs font-extrabold px-2 py-0.5 rounded-full shadow-sm tabular-nums">' +
              inCart.qty +
              "x</span>"
            : "";
          const iconClass = app.getCategoryIcon(item.category);
          const iconTone = app.getCategoryIconTone(item.category);

          return (
            '<button type="button" data-add-menu="' +
            escapeHtml(item.id) +
            '" class="group relative bg-white hover:bg-jeilOrange-50/60 border-2 ' +
            (inCart ? "border-jeilOrange-400" : "border-slate-200/80") +
            ' hover:border-jeilOrange-500 rounded-2xl p-4 text-left transition-all active:scale-[0.97] shadow-sm hover:shadow-md flex flex-col justify-between min-h-[132px]">' +
            qtyBadge +
            "<div>" +
            '<div class="w-10 h-10 rounded-xl ' +
            iconTone +
            ' flex items-center justify-center text-base mb-2.5 transition" aria-hidden="true">' +
            '<i class="' +
            iconClass +
            '"></i>' +
            "</div>" +
            '<h3 class="font-bold text-slate-800 text-sm sm:text-base leading-snug line-clamp-2">' +
            escapeHtml(item.name) +
            "</h3>" +
            '<span class="inline-block text-[10px] font-semibold text-slate-500 uppercase tracking-wider mt-1">' +
            escapeHtml(item.category) +
            "</span>" +
            "</div>" +
            '<div class="mt-3 pt-2 border-t border-slate-100 flex items-center justify-between w-full">' +
            '<span class="font-extrabold text-jeilBlue-900 text-sm sm:text-base tabular-nums">' +
            formatRupiah(item.price) +
            "</span>" +
            '<span class="w-7 h-7 rounded-lg bg-jeilBlue-50 group-hover:bg-jeilOrange-500 text-jeilBlue-700 group-hover:text-white flex items-center justify-center text-xs transition" aria-hidden="true">' +
            '<i class="fa-solid fa-plus"></i>' +
            "</span>" +
            "</div>" +
            "</button>"
          );
        })
        .join("");
    },

    renderCart(cart, total) {
      const container = document.getElementById("cart-items-container");
      const totalQty = cart.reduce(function (sum, item) {
        return sum + item.qty;
      }, 0);

      const badge = document.getElementById("cart-count-badge");
      const totalDisplay = document.getElementById("cart-total-display");
      const mobileCount = document.getElementById("mobile-cart-count");
      const mobileTotal = document.getElementById("mobile-cart-total");
      const checkoutBtn = document.getElementById("checkout-btn");

      if (badge) badge.textContent = String(totalQty);
      if (totalDisplay) totalDisplay.textContent = formatRupiah(total);
      if (mobileCount) mobileCount.textContent = String(totalQty);
      if (mobileTotal) mobileTotal.textContent = formatRupiah(total);
      if (checkoutBtn) checkoutBtn.disabled = cart.length === 0;

      if (!container) return;

      if (cart.length === 0) {
        container.innerHTML =
          '<div class="h-full flex flex-col items-center justify-center text-center py-8 text-slate-400">' +
          '<i class="fa-solid fa-basket-shopping text-4xl mb-2 text-slate-200" aria-hidden="true"></i>' +
          '<p class="text-sm font-semibold text-slate-500">Keranjang masih kosong</p>' +
          '<p class="text-xs mt-0.5">Ketuk menu di sebelah kiri untuk menambahkan pesanan.</p>' +
          "</div>";
        return;
      }

      container.innerHTML = cart
        .map(function (item) {
          return (
            '<div class="bg-white border border-slate-200 rounded-xl p-3 flex items-center justify-between gap-2 shadow-sm">' +
            '<div class="flex-1 min-w-0">' +
            '<h4 class="font-bold text-sm text-slate-800 truncate">' +
            escapeHtml(item.name) +
            "</h4>" +
            '<p class="text-xs text-jeilBlue-700 font-semibold tabular-nums">' +
            formatRupiah(item.price) +
            ' <span class="text-slate-400 font-normal">× ' +
            item.qty +
            ' =</span> <span class="text-slate-800 font-bold">' +
            formatRupiah(item.price * item.qty) +
            "</span></p>" +
            "</div>" +
            '<div class="flex items-center gap-1.5 shrink-0">' +
            '<button type="button" data-qty-id="' +
            escapeHtml(item.id) +
            '" data-qty-delta="-1" aria-label="Kurangi ' +
            escapeHtml(item.name) +
            '" class="w-8 h-8 rounded-lg bg-slate-100 hover:bg-rose-100 hover:text-rose-600 font-bold text-sm flex items-center justify-center transition">' +
            '<i class="fa-solid fa-minus text-xs" aria-hidden="true"></i></button>' +
            '<span class="w-6 text-center font-extrabold text-sm tabular-nums">' +
            item.qty +
            "</span>" +
            '<button type="button" data-qty-id="' +
            escapeHtml(item.id) +
            '" data-qty-delta="1" aria-label="Tambah ' +
            escapeHtml(item.name) +
            '" class="w-8 h-8 rounded-lg bg-jeilBlue-100 hover:bg-jeilBlue-600 text-jeilBlue-900 hover:text-white font-bold text-sm flex items-center justify-center transition">' +
            '<i class="fa-solid fa-plus text-xs" aria-hidden="true"></i></button>' +
            '<button type="button" data-remove-cart="' +
            escapeHtml(item.id) +
            '" title="Hapus" aria-label="Hapus ' +
            escapeHtml(item.name) +
            '" class="w-7 h-8 rounded-lg text-slate-400 hover:text-rose-500 flex items-center justify-center ml-0.5">' +
            '<i class="fa-solid fa-xmark" aria-hidden="true"></i></button>' +
            "</div>" +
            "</div>"
          );
        })
        .join("");
    },

    renderPaymentMethod(method) {
      const btnTunai = document.getElementById("pay-btn-tunai");
      const btnQris = document.getElementById("pay-btn-qris");
      const cashSection = document.getElementById("cash-payment-section");
      const qrisSection = document.getElementById("qris-payment-section");
      const activeCls =
        "py-2.5 rounded-xl text-xs font-bold border-2 transition flex items-center justify-center gap-1.5 border-jeilBlue-600 bg-jeilBlue-600 text-white min-h-[42px]";
      const idleCls =
        "py-2.5 rounded-xl text-xs font-bold border-2 transition flex items-center justify-center gap-1.5 border-slate-200 bg-white text-slate-600 hover:border-jeilBlue-600 min-h-[42px]";

      if (btnTunai) {
        btnTunai.className = method === "Tunai" ? activeCls : idleCls;
        btnTunai.setAttribute("aria-pressed", String(method === "Tunai"));
      }
      if (btnQris) {
        btnQris.className = method === "QRIS" ? activeCls : idleCls;
        btnQris.setAttribute("aria-pressed", String(method === "QRIS"));
      }
      if (cashSection) cashSection.classList.toggle("hidden", method !== "Tunai");
      if (qrisSection) qrisSection.classList.toggle("hidden", method !== "QRIS");
    },

    renderChange(paymentMethod, total, cashReceived) {
      const changeEl = document.getElementById("change-display");
      if (!changeEl) return;

      if (paymentMethod === "QRIS") {
        changeEl.textContent = "Rp 0";
        changeEl.className = "font-extrabold text-sm text-emerald-600 tabular-nums";
        return;
      }

      if (cashReceived === 0) {
        changeEl.textContent = "Rp 0";
        changeEl.className = "font-extrabold text-sm text-slate-400 tabular-nums";
        return;
      }

      const change = cashReceived - total;
      if (change < 0) {
        changeEl.textContent = "Kurang " + formatRupiah(Math.abs(change));
        changeEl.className = "font-extrabold text-sm text-rose-600 tabular-nums";
      } else {
        changeEl.textContent = formatRupiah(change);
        changeEl.className = "font-extrabold text-sm text-emerald-600 tabular-nums";
      }
    },

    renderManageMenu(menus) {
      const tbody = document.getElementById("manage-menu-tbody");
      const countEl = document.getElementById("total-menu-count");
      if (countEl) countEl.textContent = String(menus.length);
      if (!tbody) return;

      if (menus.length === 0) {
        tbody.innerHTML =
          '<tr><td colspan="4" class="px-5 py-8 text-center text-slate-400">Belum ada menu. Silakan tambah menu di samping.</td></tr>';
        return;
      }

      tbody.innerHTML = menus
        .map(function (item) {
          let badgeClass = "bg-orange-100 text-orange-700";
          if (item.category === "Minuman") badgeClass = "bg-blue-100 text-blue-700";
          if (item.category === "Tambahan") badgeClass = "bg-amber-100 text-amber-700";
          const iconClass = app.getCategoryIcon(item.category);
          const iconTone = app.getCategoryIconTone(item.category);

          return (
            '<tr class="hover:bg-slate-50/80 transition">' +
            '<td class="px-5 py-3.5 font-semibold text-slate-800 whitespace-nowrap">' +
            '<span class="inline-flex items-center justify-center w-8 h-8 rounded-lg mr-2.5 ' +
            iconTone +
            '" aria-hidden="true"><i class="' +
            iconClass +
            ' text-xs"></i></span>' +
            escapeHtml(item.name) +
            "</td>" +
            '<td class="px-5 py-3.5 whitespace-nowrap">' +
            '<span class="px-2.5 py-1 rounded-full text-xs font-bold ' +
            badgeClass +
            '">' +
            escapeHtml(item.category) +
            "</span>" +
            "</td>" +
            '<td class="px-5 py-3.5 text-right font-bold text-jeilBlue-900 whitespace-nowrap tabular-nums">' +
            formatRupiah(item.price) +
            "</td>" +
            '<td class="px-5 py-3.5">' +
            '<div class="flex items-center justify-center gap-2">' +
            '<button type="button" data-edit-menu="' +
            escapeHtml(item.id) +
            '" title="Edit Menu" class="px-3 py-1.5 rounded-lg bg-jeilBlue-50 hover:bg-jeilBlue-600 text-jeilBlue-700 hover:text-white text-xs font-bold transition">' +
            '<i class="fa-solid fa-pen-to-square mr-1" aria-hidden="true"></i> Edit</button>' +
            '<button type="button" data-delete-menu="' +
            escapeHtml(item.id) +
            '" title="Hapus Menu" aria-label="Hapus ' +
            escapeHtml(item.name) +
            '" class="px-3 py-1.5 rounded-lg bg-rose-50 hover:bg-rose-600 text-rose-600 hover:text-white text-xs font-bold transition">' +
            '<i class="fa-solid fa-trash" aria-hidden="true"></i></button>' +
            "</div>" +
            "</td>" +
            "</tr>"
          );
        })
        .join("");
    },

    renderHistory(filtered) {
      const tbody = document.getElementById("history-tbody");
      const emptyState = document.getElementById("history-empty-state");
      const omzetEl = document.getElementById("summary-total-omzet");
      const txEl = document.getElementById("summary-total-tx");
      const itemsEl = document.getElementById("summary-total-items");

      const totalOmzet = filtered.reduce(function (sum, tx) {
        return sum + (Number(tx.total) || 0);
      }, 0);
      const totalItems = filtered.reduce(function (sum, tx) {
        return sum + (Number(tx.totalItems) || 0);
      }, 0);

      if (omzetEl) omzetEl.textContent = formatRupiah(totalOmzet);
      if (txEl) txEl.textContent = String(filtered.length);
      if (itemsEl) itemsEl.textContent = String(totalItems);

      if (!tbody || !emptyState) return;

      if (filtered.length === 0) {
        tbody.innerHTML = "";
        emptyState.classList.remove("hidden");
        return;
      }

      emptyState.classList.add("hidden");
      tbody.innerHTML = filtered
        .map(function (tx) {
          const itemsText = (tx.items || [])
            .map(function (i) {
              return escapeHtml(i.name) + " (" + i.qty + "x)";
            })
            .join(", ");
          const noteHtml = tx.note
            ? '<p class="text-[11px] text-jeilOrange-700 mt-1 italic">Catatan: ' + escapeHtml(tx.note) + "</p>"
            : "";
          const methodBadge =
            tx.method === "Tunai"
              ? "bg-emerald-100 text-emerald-700"
              : "bg-jeilBlue-100 text-jeilBlue-800";

          return (
            '<tr class="hover:bg-slate-50/80 transition">' +
            '<td class="px-5 py-3.5 whitespace-nowrap">' +
            '<p class="font-bold text-jeilBlue-900">#' +
            escapeHtml(tx.txNumber) +
            "</p>" +
            '<p class="text-xs text-slate-400 tabular-nums">' +
            escapeHtml(tx.time) +
            " WIB</p>" +
            "</td>" +
            '<td class="px-5 py-3.5 max-w-xs">' +
            '<p class="text-slate-700 text-xs sm:text-sm leading-relaxed">' +
            itemsText +
            "</p>" +
            noteHtml +
            "</td>" +
            '<td class="px-5 py-3.5 whitespace-nowrap">' +
            '<span class="px-2.5 py-1 rounded-full text-xs font-bold ' +
            methodBadge +
            '">' +
            escapeHtml(tx.method) +
            "</span>" +
            "</td>" +
            '<td class="px-5 py-3.5 text-right font-extrabold text-jeilOrange-600 whitespace-nowrap tabular-nums">' +
            formatRupiah(tx.total) +
            "</td>" +
            '<td class="px-5 py-3.5 text-right text-xs whitespace-nowrap tabular-nums">' +
            '<p class="text-slate-700 font-semibold">' +
            formatRupiah(tx.paid) +
            "</p>" +
            '<p class="text-slate-400">Kembali: ' +
            formatRupiah(tx.change) +
            "</p>" +
            "</td>" +
            '<td class="px-5 py-3.5 text-center whitespace-nowrap">' +
            '<div class="inline-flex items-center gap-1.5">' +
            '<button type="button" data-print-tx="' +
            escapeHtml(tx.id) +
            '" title="Cetak Ulang Struk" aria-label="Cetak struk #' +
            escapeHtml(tx.txNumber) +
            '" class="w-8 h-8 rounded-lg bg-jeilBlue-50 hover:bg-jeilBlue-600 text-jeilBlue-700 hover:text-white transition inline-flex items-center justify-center">' +
            '<i class="fa-solid fa-print text-xs" aria-hidden="true"></i></button>' +
            '<button type="button" data-delete-tx="' +
            escapeHtml(tx.id) +
            '" title="Hapus Transaksi" aria-label="Hapus nota #' +
            escapeHtml(tx.txNumber) +
            '" class="w-8 h-8 rounded-lg bg-rose-50 hover:bg-rose-600 text-rose-600 hover:text-white transition inline-flex items-center justify-center">' +
            '<i class="fa-solid fa-trash-can text-xs" aria-hidden="true"></i></button>' +
            "</div>" +
            "</td>" +
            "</tr>"
          );
        })
        .join("");
    },

    renderReceipt(tx, paperSize) {
      const area = document.getElementById("receipt-print-area");
      if (area) {
        area.classList.toggle("paper-80mm", paperSize === "80mm");
      }

      document.querySelectorAll(".paper-btn").forEach(function (btn) {
        const active = btn.dataset.paperSize === paperSize;
        btn.setAttribute("aria-pressed", String(active));
        btn.className = active
          ? "paper-btn px-2.5 py-1 rounded-md text-xs font-bold bg-jeilBlue-900 text-white transition"
          : "paper-btn px-2.5 py-1 rounded-md text-xs font-bold text-slate-600 hover:bg-white transition";
      });

      const metaEl = document.getElementById("receipt-meta");
      const itemsEl = document.getElementById("receipt-items");
      const noteBox = document.getElementById("receipt-note-box");
      const noteText = document.getElementById("receipt-note-text");
      const totalEl = document.getElementById("receipt-total");
      const methodEl = document.getElementById("receipt-method");
      const paidEl = document.getElementById("receipt-paid");
      const changeEl = document.getElementById("receipt-change");

      if (metaEl) metaEl.textContent = "#" + tx.txNumber + " • " + tx.time + " WIB";
      if (itemsEl) {
        itemsEl.innerHTML = (tx.items || [])
          .map(function (item) {
            return (
              '<div class="flex justify-between gap-2 tabular-nums">' +
              "<span>" +
              escapeHtml(item.name) +
              ' <span class="text-slate-400">×' +
              item.qty +
              "</span></span>" +
              '<span class="font-semibold">' +
              formatRupiah(item.price * item.qty) +
              "</span>" +
              "</div>"
            );
          })
          .join("");
      }

      if (noteBox && noteText) {
        if (tx.note) {
          noteText.textContent = tx.note;
          noteBox.classList.remove("hidden");
        } else {
          noteBox.classList.add("hidden");
        }
      }

      if (totalEl) totalEl.textContent = formatRupiah(tx.total);
      if (methodEl) methodEl.textContent = "Bayar (" + tx.method + ")";
      if (paidEl) paidEl.textContent = formatRupiah(tx.paid);
      if (changeEl) changeEl.textContent = formatRupiah(tx.change);
    },

    renderQrisSection(qrisPayload, total) {
      const unconfigured = document.getElementById("qris-unconfigured-view");
      const emptyCart = document.getElementById("qris-empty-cart-view");
      const activeView = document.getElementById("qris-active-view");
      const merchantLabel = document.getElementById("qris-merchant-label");
      const merchantLabelIdle = document.getElementById("qris-merchant-label-idle");
      const previewBox = document.getElementById("qris-preview-box");
      const previewAmount = document.getElementById("qris-preview-amount");

      if (!unconfigured || !emptyCart || !activeView) return null;

      if (!qrisPayload) {
        unconfigured.classList.remove("hidden");
        emptyCart.classList.add("hidden");
        activeView.classList.add("hidden");
        return null;
      }

      const parsed = app.qris.validateAndParse(qrisPayload);
      if (!parsed.ok) {
        unconfigured.classList.remove("hidden");
        emptyCart.classList.add("hidden");
        activeView.classList.add("hidden");
        return null;
      }

      if (total <= 0) {
        unconfigured.classList.add("hidden");
        emptyCart.classList.remove("hidden");
        activeView.classList.add("hidden");
        if (merchantLabelIdle) {
          merchantLabelIdle.textContent =
            parsed.merchantName + (parsed.merchantCity ? " • " + parsed.merchantCity : "");
        }
        return null;
      }

      const dynamicResult = app.qris.toDynamic(qrisPayload, total);
      if (!dynamicResult.ok) {
        unconfigured.classList.remove("hidden");
        emptyCart.classList.add("hidden");
        activeView.classList.add("hidden");
        return null;
      }

      unconfigured.classList.add("hidden");
      emptyCart.classList.add("hidden");
      activeView.classList.remove("hidden");

      if (merchantLabel) {
        merchantLabel.textContent =
          dynamicResult.merchantName +
          (dynamicResult.merchantCity ? " • " + dynamicResult.merchantCity : "");
      }
      if (previewAmount) previewAmount.textContent = formatRupiah(total);
      app.qris.renderQRCode(previewBox, dynamicResult.payload, 108);
      return dynamicResult;
    },

    renderQrisSetupFeedback(result) {
      const el = document.getElementById("qris-setup-feedback");
      if (!el) return;
      if (!result) {
        el.classList.add("hidden");
        el.textContent = "";
        return;
      }
      el.classList.remove("hidden");
      if (result.ok) {
        el.className =
          "rounded-xl px-3 py-2 text-xs font-semibold bg-emerald-50 text-emerald-700 border border-emerald-200";
        el.textContent =
          "QRIS valid: " +
          result.merchantName +
          (result.merchantCity ? " (" + result.merchantCity + ")" : "");
      } else {
        el.className =
          "rounded-xl px-3 py-2 text-xs font-semibold bg-rose-50 text-rose-700 border border-rose-200";
        el.textContent = result.error;
      }
    },

    renderQrisDisplayModal(dynamicResult) {
      const titleEl = document.getElementById("qris-display-title");
      const cityEl = document.getElementById("qris-display-city");
      const totalEl = document.getElementById("qris-display-total");
      const boxEl = document.getElementById("qris-modal-box");

      if (titleEl) titleEl.textContent = dynamicResult.merchantName;
      if (cityEl) {
        cityEl.textContent = dynamicResult.merchantCity || "";
        cityEl.classList.toggle("hidden", !dynamicResult.merchantCity);
      }
      if (totalEl) totalEl.textContent = formatRupiah(dynamicResult.amount);
      app.qris.renderQRCode(boxEl, dynamicResult.payload, 224);
    }
  };
})(window.KasirJeils);
