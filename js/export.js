window.KasirJeils = window.KasirJeils || {};

(function (app) {
  "use strict";

  function buildRows(transactions) {
    return transactions.map(function (tx, idx) {
      return {
        No: idx + 1,
        "No. Nota": tx.txNumber,
        Tanggal: tx.date,
        "Waktu (WIB)": tx.time,
        "Daftar Item": (tx.items || [])
          .map(function (i) {
            return i.name + " (" + i.qty + "x)";
          })
          .join("; "),
        "Jumlah Item": tx.totalItems || 0,
        Catatan: tx.note || "-",
        "Metode Bayar": tx.method,
        "Total (Rp)": Number(tx.total) || 0,
        "Bayar (Rp)": Number(tx.paid) || 0,
        "Kembalian (Rp)": Number(tx.change) || 0
      };
    });
  }

  app.exporter = {
    exportToCSV(transactions, selectedDate) {
      if (!Array.isArray(transactions) || transactions.length === 0) {
        return { ok: false, message: "Belum ada transaksi pada tanggal ini untuk diunduh!" };
      }

      const headers = [
        "No",
        "No. Nota",
        "Tanggal",
        "Waktu (WIB)",
        "Daftar Item",
        "Jumlah Item",
        "Catatan",
        "Metode Bayar",
        "Total (Rp)",
        "Bayar (Rp)",
        "Kembalian (Rp)"
      ];
      const lines = [headers.join(";")];

      transactions.forEach(function (tx, idx) {
        const detail = (tx.items || [])
          .map(function (i) {
            return i.name + " (" + i.qty + "x)";
          })
          .join(", ");
        const safeNote = (tx.note || "-").replace(/"/g, '""');
        const safeDetail = detail.replace(/"/g, '""');

        lines.push(
          [
            idx + 1,
            tx.txNumber,
            tx.date,
            tx.time,
            '"' + safeDetail + '"',
            tx.totalItems || 0,
            '"' + safeNote + '"',
            tx.method,
            tx.total,
            tx.paid,
            tx.change
          ].join(";")
        );
      });

      const csvContent = "\uFEFF" + lines.join("\n");
      const blob = new Blob([csvContent], { type: "text/csv;charset=utf-8;" });
      const url = URL.createObjectURL(blob);

      const link = document.createElement("a");
      link.href = url;
      link.download = "Kasir_Jeils_Laporan_" + selectedDate + ".csv";
      document.body.appendChild(link);
      link.click();
      document.body.removeChild(link);
      window.setTimeout(function () {
        URL.revokeObjectURL(url);
      }, 1000);

      return { ok: true, message: "File CSV (.csv) berhasil diunduh!" };
    },

    exportToExcel(transactions, selectedDate) {
      if (!Array.isArray(transactions) || transactions.length === 0) {
        return { ok: false, message: "Belum ada transaksi pada tanggal ini untuk diunduh!" };
      }

      const rows = buildRows(transactions);
      const totalOmzet = transactions.reduce(function (sum, tx) {
        return sum + (Number(tx.total) || 0);
      }, 0);
      const totalQty = transactions.reduce(function (sum, tx) {
        return sum + (Number(tx.totalItems) || 0);
      }, 0);

      rows.push({
        No: "",
        "No. Nota": "TOTAL",
        Tanggal: "",
        "Waktu (WIB)": "",
        "Daftar Item": "",
        "Jumlah Item": totalQty,
        Catatan: "",
        "Metode Bayar": "",
        "Total (Rp)": totalOmzet,
        "Bayar (Rp)": "",
        "Kembalian (Rp)": ""
      });

      try {
        if (typeof window.XLSX !== "undefined" && window.XLSX.utils) {
          const ws = window.XLSX.utils.json_to_sheet(rows);
          ws["!cols"] = [
            { wch: 5 },
            { wch: 12 },
            { wch: 12 },
            { wch: 12 },
            { wch: 40 },
            { wch: 12 },
            { wch: 22 },
            { wch: 14 },
            { wch: 14 },
            { wch: 14 },
            { wch: 14 }
          ];
          const wb = window.XLSX.utils.book_new();
          window.XLSX.utils.book_append_sheet(wb, ws, "Laporan Kasir");
          window.XLSX.writeFile(wb, "Kasir_Jeils_Laporan_" + selectedDate + ".xlsx");
          return { ok: true, message: "File Excel (.xlsx) berhasil diunduh!" };
        }
      } catch (error) {
        // Fallback otomatis ke CSV jika SheetJS gagal
      }

      const fallback = this.exportToCSV(transactions, selectedDate);
      return {
        ok: fallback.ok,
        message: "SheetJS tidak tersedia (offline). Laporan diunduh sebagai CSV."
      };
    }
  };
})(window.KasirJeils);
