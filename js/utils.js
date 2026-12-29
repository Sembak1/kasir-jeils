window.KasirJeils = window.KasirJeils || {};

(function (app) {
  "use strict";

  app.utils = {
    getTodayDateString() {
      const now = new Date();
      const year = now.getFullYear();
      const month = String(now.getMonth() + 1).padStart(2, "0");
      const day = String(now.getDate()).padStart(2, "0");
      return year + "-" + month + "-" + day;
    },

    getCurrentTimeWIB() {
      return new Date()
        .toLocaleTimeString("id-ID", {
          hour: "2-digit",
          minute: "2-digit",
          timeZone: "Asia/Jakarta"
        })
        .replace(/\./g, ":");
    },

    formatClockWIB() {
      const now = new Date();
      const dateStr = now.toLocaleDateString("id-ID", {
        weekday: "short",
        day: "numeric",
        month: "short",
        year: "numeric",
        timeZone: "Asia/Jakarta"
      });
      const timeStr = now
        .toLocaleTimeString("id-ID", {
          hour: "2-digit",
          minute: "2-digit",
          second: "2-digit",
          timeZone: "Asia/Jakarta"
        })
        .replace(/\./g, ":");
      return dateStr + " • " + timeStr + " WIB";
    },

    formatRupiah(amount) {
      return "Rp " + Number(amount || 0).toLocaleString("id-ID");
    },

    formatNumberID(amount) {
      const num = Math.max(0, Math.floor(Number(amount || 0)));
      return num > 0 ? num.toLocaleString("id-ID") : "";
    },

    parseDigits(raw) {
      const digits = String(raw || "").replace(/\D/g, "");
      return digits ? parseInt(digits, 10) : 0;
    },

    generateTxNumber(transactions, dateString) {
      const todayTxs = (transactions || []).filter(function (tx) {
        return tx.date === dateString;
      });
      let maxNum = 0;
      todayTxs.forEach(function (tx) {
        if (typeof tx.txNumber === "string") {
          const match = tx.txNumber.match(/JL-(\d+)$/);
          if (match) {
            const num = parseInt(match[1], 10);
            if (!Number.isNaN(num) && num > maxNum) maxNum = num;
          }
        }
      });
      return "JL-" + String(maxNum + 1).padStart(3, "0");
    },

    escapeHtml(text) {
      const div = document.createElement("div");
      div.textContent = text === null || text === undefined ? "" : String(text);
      return div.innerHTML;
    },

    showToast(message, type) {
      const container = document.getElementById("toast-container");
      if (!container) return;

      const isError = type === "error";
      const bgClass = isError ? "bg-rose-600 border-rose-400" : "bg-jeilBlue-900 border-jeilOrange-400";
      const iconClass = isError ? "fa-circle-exclamation text-white" : "fa-circle-check text-jeilOrange-400";

      const toast = document.createElement("div");
      toast.className =
        bgClass +
        " text-white px-4 py-3 rounded-xl shadow-lg border-l-4 text-xs sm:text-sm font-semibold flex items-center gap-2.5 animate-slide-up pointer-events-auto";
      toast.setAttribute("role", isError ? "alert" : "status");
      toast.innerHTML =
        '<i class="fa-solid ' +
        iconClass +
        '" aria-hidden="true"></i><span>' +
        this.escapeHtml(message) +
        "</span>";

      container.appendChild(toast);
      window.setTimeout(function () {
        toast.style.opacity = "0";
        toast.style.transform = "translateX(20px)";
        toast.style.transition = "all 0.3s ease";
        window.setTimeout(function () {
          if (toast.parentNode) toast.parentNode.removeChild(toast);
        }, 300);
      }, 2500);
    }
  };
})(window.KasirJeils);
