window.KasirJeils = window.KasirJeils || {};

(function (app) {
  "use strict";

  app.CONFIG = {
    STORAGE_KEYS: {
      MENU: "kasir_jeils_menu_v2",
      TRANSACTIONS: "kasir_jeils_transactions_v2",
      PAPER_SIZE: "kasir_jeils_paper_size_v2",
      QRIS_PAYLOAD: "kasir_jeils_qris_payload_v1"
    },
    CATEGORIES: ["Soto", "Minuman", "Tambahan"],
    DEFAULT_PAPER_SIZE: "58mm"
  };

  app.DEFAULT_MENUS = [
    { id: "s1", name: "Soto Ayam Lamongan", price: 15000, category: "Soto" },
    { id: "s2", name: "Soto Daging Sapi", price: 22000, category: "Soto" },
    { id: "s3", name: "Soto Campur Spesial", price: 20000, category: "Soto" },
    { id: "t1", name: "Nasi Putih", price: 5000, category: "Tambahan" },
    { id: "t2", name: "Sate Telur Puyuh", price: 4000, category: "Tambahan" },
    { id: "t3", name: "Sate Usus / Ati Ampela", price: 4000, category: "Tambahan" },
    { id: "t4", name: "Tempe Goreng / Mendoan", price: 3000, category: "Tambahan" },
    { id: "t5", name: "Kerupuk Puli / Udang", price: 2000, category: "Tambahan" },
    { id: "d1", name: "Es Teh Manis", price: 5000, category: "Minuman" },
    { id: "d2", name: "Es Jeruk Peras", price: 7000, category: "Minuman" },
    { id: "d3", name: "Teh Hangat", price: 4000, category: "Minuman" }
  ];

  app.getCategoryIcon = function getCategoryIcon(category) {
    if (category === "Soto") return "fa-solid fa-bowl-food";
    if (category === "Minuman") return "fa-solid fa-glass-water";
    return "fa-solid fa-utensils";
  };

  app.getCategoryIconTone = function getCategoryIconTone(category) {
    if (category === "Soto") return "bg-jeilOrange-100 text-jeilOrange-700";
    if (category === "Minuman") return "bg-jeilBlue-100 text-jeilBlue-700";
    return "bg-amber-100 text-amber-800";
  };

  app.buildDefaultTransactions = function buildDefaultTransactions() {
    const today = app.utils.getTodayDateString();
    return [
      {
        id: "tx_demo_2",
        txNumber: "JL-002",
        date: today,
        time: "12:15",
        items: [
          { id: "s2", name: "Soto Daging Sapi", price: 22000, qty: 1 },
          { id: "t1", name: "Nasi Putih", price: 5000, qty: 1 },
          { id: "d2", name: "Es Jeruk Peras", price: 7000, qty: 1 }
        ],
        totalItems: 3,
        total: 34000,
        method: "QRIS",
        paid: 34000,
        change: 0,
        note: "Kuah dipisah"
      },
      {
        id: "tx_demo_1",
        txNumber: "JL-001",
        date: today,
        time: "11:30",
        items: [
          { id: "s1", name: "Soto Ayam Lamongan", price: 15000, qty: 2 },
          { id: "t2", name: "Sate Telur Puyuh", price: 4000, qty: 2 },
          { id: "d1", name: "Es Teh Manis", price: 5000, qty: 2 }
        ],
        totalItems: 6,
        total: 48000,
        method: "Tunai",
        paid: 50000,
        change: 2000,
        note: "1 tanpa seledri, 1 pedas"
      }
    ];
  };
})(window.KasirJeils);
