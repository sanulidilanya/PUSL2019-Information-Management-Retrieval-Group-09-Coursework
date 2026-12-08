const clean = (v) => (typeof v === 'string' ? v.trim() : '');
const isEmail = (v) => /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(v);
const isPhone = (v) => /^\+?[0-9 ]{9,15}$/.test(v);
const isUrl = (v) => /^https?:\/\/[^\s]+\.[^\s]+$/i.test(v);
// money can be typed with commas like 13,500
const isMoney = (v) => /^\d+(\.\d{1,2})?$/.test(String(v).replace(/,/g, ''));
const num = (v) => Number(String(v).replace(/,/g, ''));
// empty string -> null so the db stores NULL
const orNull = (v) => (clean(v) === '' ? null : clean(v));

module.exports = { clean, isEmail, isPhone, isUrl, isMoney, num, orNull };
