window.KasirJeils = window.KasirJeils || {};

(function (app) {
  "use strict";

  function crc16CCITT(str) {
    let crc = 0xffff;
    for (let i = 0; i < str.length; i += 1) {
      crc ^= str.charCodeAt(i) << 8;
      for (let j = 0; j < 8; j += 1) {
        if ((crc & 0x8000) !== 0) {
          crc = ((crc << 1) ^ 0x1021) & 0xffff;
        } else {
          crc = (crc << 1) & 0xffff;
        }
      }
    }
    return crc.toString(16).toUpperCase().padStart(4, "0");
  }

  function parseTLV(payload) {
    const tags = [];
    let index = 0;

    while (index < payload.length) {
      if (index + 4 > payload.length) {
        return { ok: false, error: "Format QRIS terpotong atau tidak lengkap." };
      }
      const id = payload.slice(index, index + 2);
      const lenStr = payload.slice(index + 2, index + 4);
      if (!/^\d{2}$/.test(lenStr)) {
        return { ok: false, error: "Panjang tag QRIS tidak valid pada tag " + id + "." };
      }
      const len = parseInt(lenStr, 10);
      const valueStart = index + 4;
      const valueEnd = valueStart + len;
      if (valueEnd > payload.length) {
        return { ok: false, error: "Isi tag " + id + " melebihi panjang teks QRIS." };
      }
      const value = payload.slice(valueStart, valueEnd);
      tags.push({ id: id, value: value });
      index = valueEnd;
    }

    return { ok: true, tags: tags };
  }

  function formatTLV(id, value) {
    const strVal = String(value);
    const len = String(strVal.length).padStart(2, "0");
    return id + len + strVal;
  }

  app.qris = {
    crc16: crc16CCITT,

    validateAndParse(rawPayload) {
      const cleaned = String(rawPayload || "")
        .replace(/\r?\n/g, "")
        .trim();

      if (!cleaned) {
        return { ok: false, error: "Teks QRIS masih kosong." };
      }

      if (!cleaned.startsWith("00")) {
        return { ok: false, error: "Teks harus diawali format EMVCo/QRIS (00...)." };
      }

      const parsed = parseTLV(cleaned);
      if (!parsed.ok) {
        return parsed;
      }

      const tagMap = {};
      parsed.tags.forEach(function (t) {
        tagMap[t.id] = t.value;
      });

      if (!tagMap["63"] || tagMap["63"].length !== 4) {
        return { ok: false, error: "Tag CRC (63) QRIS tidak ditemukan atau tidak lengkap." };
      }

      const bodyWithoutCrc = cleaned.slice(0, -4);
      const expectedCrc = crc16CCITT(bodyWithoutCrc);
      if (tagMap["63"].toUpperCase() !== expectedCrc) {
        return {
          ok: false,
          error: "Checksum CRC QRIS tidak cocok. Pastikan seluruh teks tersalin tanpa terpotong."
        };
      }

      if (tagMap["58"] !== "ID" && tagMap["53"] !== "360") {
        return { ok: false, error: "Kode QR ini bukan standar QRIS Indonesia (IDR/ID)." };
      }

      return {
        ok: true,
        payload: cleaned,
        tags: parsed.tags,
        merchantName: tagMap["59"] || "Merchant QRIS",
        merchantCity: tagMap["60"] || "",
        pointOfInitiation: tagMap["01"] || "11"
      };
    },

    toDynamic(staticPayload, amount) {
      const check = this.validateAndParse(staticPayload);
      if (!check.ok) {
        return check;
      }

      const intAmount = Math.round(Number(amount || 0));
      if (!Number.isFinite(intAmount) || intAmount <= 0) {
        return { ok: false, error: "Nominal transaksi harus lebih dari Rp 0." };
      }

      const amountStr = String(intAmount);
      const outTags = check.tags.filter(function (t) {
        return t.id !== "63" && t.id !== "54";
      });

      // Ubah Point of Initiation (01) ke "12" (Dynamic QR)
      let hasTag01 = false;
      outTags.forEach(function (t) {
        if (t.id === "01") {
          t.value = "12";
          hasTag01 = true;
        }
      });
      if (!hasTag01) {
        outTags.splice(1, 0, { id: "01", value: "12" });
      }

      // Sisipkan tag 54 (Transaction Amount) tepat setelah tag 53 bila ada, atau sebelum tag 58
      let insertIdx = outTags.findIndex(function (t) {
        return t.id === "53";
      });
      if (insertIdx !== -1) {
        insertIdx += 1;
      } else {
        insertIdx = outTags.findIndex(function (t) {
          return t.id === "58";
        });
        if (insertIdx === -1) insertIdx = outTags.length;
      }
      outTags.splice(insertIdx, 0, { id: "54", value: amountStr });

      const body =
        outTags
          .map(function (t) {
            return formatTLV(t.id, t.value);
          })
          .join("") + "6304";

      const dynamicPayload = body + crc16CCITT(body);

      return {
        ok: true,
        payload: dynamicPayload,
        amount: intAmount,
        merchantName: check.merchantName,
        merchantCity: check.merchantCity
      };
    },

    renderQRCode(containerEl, text, size) {
      if (!containerEl) return false;
      containerEl.innerHTML = "";

      if (typeof window.QRCode === "undefined") {
        containerEl.innerHTML =
          '<p class="text-[11px] text-rose-600 font-semibold p-2 text-center">Library QR belum termuat. Periksa koneksi internet lalu muat ulang halaman.</p>';
        return false;
      }

      const qrSize = size || 160;
      new window.QRCode(containerEl, {
        text: text,
        width: qrSize,
        height: qrSize,
        colorDark: "#0f172a",
        colorLight: "#ffffff",
        correctLevel: window.QRCode.CorrectLevel.M
      });
      return true;
    },

    canScanImage() {
      return typeof window.BarcodeDetector !== "undefined";
    },

    async scanImageFile(file) {
      if (!file) {
        return { ok: false, error: "File gambar tidak dipilih." };
      }
      if (!this.canScanImage()) {
        return {
          ok: false,
          error:
            "Browser ini belum mendukung baca QR otomatis dari gambar. Silakan scan gambar QRIS dengan Google Lens / HP, lalu tempel teksnya di kolom atas."
        };
      }

      try {
        const detector = new window.BarcodeDetector({ formats: ["qr_code"] });
        const bitmap = await window.createImageBitmap(file);
        const results = await detector.detect(bitmap);
        if (typeof bitmap.close === "function") bitmap.close();

        if (!results || results.length === 0) {
          return {
            ok: false,
            error: "Kode QR tidak terdeteksi pada gambar. Pastikan gambar jelas dan tidak terpotong."
          };
        }

        return this.validateAndParse(results[0].rawValue);
      } catch (error) {
        return {
          ok: false,
          error: "Gagal membaca gambar QRIS. Coba salin teks QRIS secara manual."
        };
      }
    }
  };
})(window.KasirJeils);
