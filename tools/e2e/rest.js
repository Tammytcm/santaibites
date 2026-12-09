const BASE = 'http://127.0.0.1:8080/v1/projects/demo-santai-bites/databases/(default)/documents';
const H = { Authorization: 'Bearer owner' };
const val = (v) => v == null ? null : ('integerValue' in v ? Number(v.integerValue) : 'stringValue' in v ? v.stringValue : 'booleanValue' in v ? v.booleanValue : 'nullValue' in v ? null : 'mapValue' in v ? Object.fromEntries(Object.entries(v.mapValue.fields || {}).map(([k, x]) => [k, val(x)])) : 'arrayValue' in v ? (v.arrayValue.values || []).map(val) : 'timestampValue' in v ? v.timestampValue : v);
const flat = (d) => ({ id: d.name.split('/').pop(), ...Object.fromEntries(Object.entries(d.fields || {}).map(([k, v]) => [k, val(v)])) });
async function getDoc(path) { const r = await fetch(`${BASE}/${path}`, { headers: H }); return r.ok ? flat(await r.json()) : null; }
async function list(col) { const r = await fetch(`${BASE}/${col}?pageSize=500`, { headers: H }); const j = await r.json(); return (j.documents || []).map(flat); }
module.exports = { getDoc, list };
