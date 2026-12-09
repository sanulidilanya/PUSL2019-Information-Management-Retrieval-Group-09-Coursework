function clean(v) { return v == null ? '' : String(v).trim(); }
function isMoney(v) { return v === '' || v == null || (!isNaN(Number(v)) && Number(v) >= 0); }
function num(v) {
    if (v === '' || v == null) return null;
    const n = Number(v);
    return Number.isFinite(n) ? n : null;
}
module.exports = { clean, isMoney, num };
