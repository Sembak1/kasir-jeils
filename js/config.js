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
})(window.KasirJeils);
