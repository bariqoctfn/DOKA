/**
 * DOKA backend (MySQL)
 * Run:
 *   npm install
 *   set env vars (see .env.example) then: node server.js
 */
const http = require('http');
const crypto = require('crypto');
const { URL } = require('url');
const mysql = require('mysql2/promise');

const PORT = process.env.PORT || 3000;
const DB = {
  host: process.env.DB_HOST || '127.0.0.1',
  port: Number(process.env.DB_PORT || 3306),
  user: process.env.DB_USER || 'root',
  password: process.env.DB_PASSWORD || '',
  database: process.env.DB_NAME || 'doka',
};

let pool;
let csrfToken = crypto.randomBytes(16).toString('hex');
const otps = new Map(); // emailLower -> { code, expiresAt }

function json(res, status, data) {
  const body = JSON.stringify(data);
  res.writeHead(status, {
    'Content-Type': 'application/json; charset=utf-8',
    'Access-Control-Allow-Origin': '*',
    'Access-Control-Allow-Methods': 'GET,POST,OPTIONS',
    'Access-Control-Allow-Headers': 'Content-Type, X-CSRF-TOKEN',
  });
  res.end(body);
}

function readBody(req) {
  return new Promise((resolve, reject) => {
    let data = '';
    req.on('data', (chunk) => { data += chunk; if (data.length > 2_000_000) reject(new Error('Body too large')); });
    req.on('end', () => { try { resolve(data ? JSON.parse(data) : {}); } catch (e) { reject(e); } });
    req.on('error', reject);
  });
}

function hashPassword(password, salt) { return crypto.createHash('sha256').update(`${salt}:${password}`).digest('hex'); }
function normalizeEmail(email) { return String(email || '').trim().toLowerCase(); }
function id(prefix) { return prefix + Date.now().toString(36) + Math.random().toString(36).slice(2, 8); }
function asInt(v, def = 0) { const n = Number(String(v ?? '').replace(/[^0-9-]/g, '')); return Number.isFinite(n) ? Math.trunc(n) : def; }

async function getUserByEmail(email) {
  const e = normalizeEmail(email);
  if (!e) return null;
  const [rows] = await pool.query('SELECT id, full_name, username, email FROM users WHERE email=? LIMIT 1', [e]);
  return rows[0] || null;
}

const DEFAULT_WALLETS = [
  ['wondr by BNI','bank','bni'],
  ['BCA','bank','bca'],
  ['ShopeePay','ewallet','shopee'],
  ['gopay','ewallet','gopay'],
  ['BRImo','bank','bri'],
  ['DANA','ewallet','dana'],
  ['OVO','ewallet','ovo'],
];

async function ensureDefaultWalletsForUser(userId) {
  const [rows] = await pool.query('SELECT id, name, color_key FROM wallets WHERE user_id=?', [userId]);
  const has = (d) => rows.some((r) => {
    const rk = String(r.color_key || '').toLowerCase();
    const rn = String(r.name || '').toLowerCase();
    const dk = String(d[2]).toLowerCase();
    if (rk === dk) return true;
    if (dk === 'bni') return rn.includes('wondr') || rn.includes('bni');
    if (dk === 'bca') return rn.includes('bca');
    if (dk === 'shopee') return rn.includes('shopee');
    if (dk === 'gopay') return rn.includes('gopay') || rn.includes('gojek');
    if (dk === 'bri') return rn.includes('brimo') || rn === 'bri' || rn.includes('bri ');
    if (dk === 'dana') return rn.includes('dana');
    if (dk === 'ovo') return rn.includes('ovo');
    return false;
  });
  for (const d of DEFAULT_WALLETS) {
    if (has(d)) continue;
    const wid = 'w' + Date.now().toString(36) + Math.random().toString(36).slice(2, 8);
    await pool.query('INSERT INTO wallets (id,user_id,name,type,balance,color_key) VALUES (?,?,?,?,?,?)', [wid, userId, d[0], d[1], 0, d[2]]);
  }
}

async function initDb() {
  pool = mysql.createPool({ ...DB, waitForConnections: true, connectionLimit: 10, namedPlaceholders: true });
  // quick check
  await pool.query('SELECT 1');
  await pool.query(`CREATE TABLE IF NOT EXISTS users (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    full_name VARCHAR(120) NOT NULL,
    username VARCHAR(60) NOT NULL UNIQUE,
    email VARCHAR(190) NOT NULL UNIQUE,
    password_hash CHAR(64) NOT NULL,
    salt VARCHAR(32) NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
  )`);
  await pool.query(`CREATE TABLE IF NOT EXISTS wallets (
    id VARCHAR(64) PRIMARY KEY,
    user_id BIGINT UNSIGNED NULL,
    name VARCHAR(100) NOT NULL,
    type VARCHAR(30) NOT NULL,
    balance BIGINT NOT NULL DEFAULT 0,
    color_key VARCHAR(30) NOT NULL DEFAULT 'purple',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
  )`);
  await pool.query(`CREATE TABLE IF NOT EXISTS transactions (
    id VARCHAR(64) PRIMARY KEY,
    user_id BIGINT UNSIGNED NULL,
    wallet_id VARCHAR(64) NOT NULL,
    title VARCHAR(160) NOT NULL,
    amount BIGINT NOT NULL,
    kind ENUM('income','expense') NOT NULL,
    category VARCHAR(60) NOT NULL,
    note TEXT NULL,
    date DATETIME NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
  )`);
  await pool.query(`CREATE TABLE IF NOT EXISTS user_plans (
    user_id BIGINT UNSIGNED PRIMARY KEY,
    monthly_budget BIGINT NOT NULL DEFAULT 0,
    notif_enabled TINYINT(1) NOT NULL DEFAULT 1,
    savings_target BIGINT NOT NULL DEFAULT 0,
    savings_period VARCHAR(20) NOT NULL DEFAULT 'Bulanan',
    savings_saved BIGINT NOT NULL DEFAULT 0,
    period_target BIGINT NOT NULL DEFAULT 0,
    period_saved BIGINT NOT NULL DEFAULT 0,
    savings_wallet_id VARCHAR(64) NULL,
    completed_plans_json TEXT NULL,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
  )`);
  await pool.query(`CREATE TABLE IF NOT EXISTS savings_deposits (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    user_id BIGINT UNSIGNED NOT NULL,
    amount BIGINT NOT NULL,
    date DATETIME NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_dep_user (user_id)
  )`);
  // Safe migration for existing DBs (add user_id columns/indexes if missing).
  for (const sql of [
    "ALTER TABLE wallets ADD COLUMN user_id BIGINT UNSIGNED NULL",
    "ALTER TABLE transactions ADD COLUMN user_id BIGINT UNSIGNED NULL",
    "ALTER TABLE wallets ADD INDEX idx_wallets_user (user_id)",
    "ALTER TABLE transactions ADD INDEX idx_txn_user (user_id)",
    "ALTER TABLE user_plans ADD COLUMN completed_plans_json TEXT NULL",
    "ALTER TABLE user_plans ADD COLUMN budget_start_date DATETIME NULL",
  ]) { try { await pool.query(sql); } catch (_) {} }
}

async function getBootstrap(userId) {
  await ensureDefaultWalletsForUser(userId);
  const [wallets] = await pool.query('SELECT id,name,type,balance,color_key AS colorKey FROM wallets WHERE user_id=? ORDER BY created_at ASC', [userId]);
  const [txns] = await pool.query('SELECT id,wallet_id AS walletId,title,amount,kind,category,note,date FROM transactions WHERE user_id=? ORDER BY date DESC, created_at DESC LIMIT 200', [userId]);
  return { wallets, txns };
}

const server = http.createServer(async (req, res) => {
  const url = new URL(req.url, `http://${req.headers.host || 'localhost'}`);
  try {
    if (req.method === 'OPTIONS') {
      res.writeHead(204, { 'Access-Control-Allow-Origin': '*', 'Access-Control-Allow-Methods': 'GET,POST,OPTIONS', 'Access-Control-Allow-Headers': 'Content-Type, X-CSRF-TOKEN' });
      return res.end();
    }
    if (req.method === 'GET' && url.pathname === '/api/health') return json(res, 200, { ok: true, service: 'doka-backend', db: 'mysql' });
    if (req.method === 'GET' && (url.pathname === '/api/bootstrap' || url.pathname === '/bootstrap')) {
      const email = String(url.searchParams.get('email') || '').trim();
      const user = await getUserByEmail(email);
      if (!user) return json(res, 401, { ok: false, message: 'User tidak ditemukan / email wajib.' });
      const data = await getBootstrap(user.id);
      return json(res, 200, { ok: true, csrf: csrfToken, data });
    }

    if (req.method === 'POST' && url.pathname === '/api/reset-data') {
      const body = await readBody(req);
      const user = await getUserByEmail(body.email);
      if (!user) return json(res, 401, { ok: false, message: 'User tidak ditemukan / email wajib.' });
      await pool.query('DELETE FROM transactions WHERE user_id=?', [user.id]);
      await pool.query('DELETE FROM wallets WHERE user_id=?', [user.id]);
      await pool.query('DELETE FROM savings_deposits WHERE user_id=?', [user.id]);
      await pool.query('DELETE FROM user_plans WHERE user_id=?', [user.id]);
      await ensureDefaultWalletsForUser(user.id);
      const data = await getBootstrap(user.id);
      return json(res, 200, { ok: true, data });
    }

    if (req.method === 'GET' && url.pathname === '/api/plan') {
      const email = String(url.searchParams.get('email') || '').trim();
      const user = await getUserByEmail(email);
      if (!user) return json(res, 401, { ok: false, message: 'User tidak ditemukan / email wajib.' });
      const [rows] = await pool.query('SELECT monthly_budget, notif_enabled, savings_target, savings_period, savings_saved, period_target, period_saved, savings_wallet_id, completed_plans_json, budget_start_date FROM user_plans WHERE user_id=? LIMIT 1', [user.id]);
      const [deps] = await pool.query('SELECT amount, date FROM savings_deposits WHERE user_id=? ORDER BY date ASC, id ASC', [user.id]);
      const p = rows[0] || {};
      let completedPlans = [];
      try { completedPlans = JSON.parse(p.completed_plans_json || '[]'); if (!Array.isArray(completedPlans)) completedPlans = []; } catch (_) { completedPlans = []; }
      return json(res, 200, { ok: true, plan: {
        monthlyBudget: Number(p.monthly_budget || 0),
        notifEnabled: p.notif_enabled == null ? true : !!Number(p.notif_enabled),
        budgetStartDate: p.budget_start_date ? new Date(p.budget_start_date).toISOString() : null,
        savings: {
          target: Number(p.savings_target || 0),
          period: p.savings_period || 'Bulanan',
          saved: Number(p.savings_saved || 0),
          periodTarget: Number(p.period_target || 0),
          periodSaved: Number(p.period_saved || 0),
          walletId: p.savings_wallet_id || null,
          history: deps.map(d => ({ amount: Number(d.amount || 0), date: new Date(d.date).toISOString() })),
          completedPlans,
        }
      }});
    }

    if (req.method === 'POST' && url.pathname === '/api/plan/simpan') {
      const body = await readBody(req);
      const user = await getUserByEmail(body.email);
      if (!user) return json(res, 401, { ok: false, message: 'User tidak ditemukan / email wajib.' });
      const monthlyBudget = Math.max(0, asInt(body.monthlyBudget, 0));
      const notifEnabled = body.notifEnabled === false ? 0 : 1;
      const budgetStartDate = body.budgetStartDate ? new Date(String(body.budgetStartDate)) : null;
      const s = body.savings || {};
      const target = Math.max(0, asInt(s.target, 0));
      const period = String(s.period || 'Bulanan');
      const saved = Math.max(0, asInt(s.saved, 0));
      const periodTarget = Math.max(0, asInt(s.periodTarget, 0));
      const periodSaved = Math.max(0, asInt(s.periodSaved, 0));
      const walletId = s.walletId ? String(s.walletId) : null;
      const completedPlansJson = JSON.stringify(Array.isArray(s.completedPlans) ? s.completedPlans : []);
      await pool.query(
        `INSERT INTO user_plans (user_id, monthly_budget, notif_enabled, savings_target, savings_period, savings_saved, period_target, period_saved, savings_wallet_id, completed_plans_json, budget_start_date)
         VALUES (?,?,?,?,?,?,?,?,?,?,?)
         ON DUPLICATE KEY UPDATE monthly_budget=VALUES(monthly_budget), notif_enabled=VALUES(notif_enabled), savings_target=VALUES(savings_target), savings_period=VALUES(savings_period), savings_saved=VALUES(savings_saved), period_target=VALUES(period_target), period_saved=VALUES(period_saved), savings_wallet_id=VALUES(savings_wallet_id), completed_plans_json=VALUES(completed_plans_json), budget_start_date=VALUES(budget_start_date)`,
        [user.id, monthlyBudget, notifEnabled, target, period, saved, periodTarget, periodSaved, walletId, completedPlansJson, budgetStartDate]
      );
      // Replace deposits history (simple source-of-truth sync)
      const history = Array.isArray(s.history) ? s.history : [];
      await pool.query('DELETE FROM savings_deposits WHERE user_id=?', [user.id]);
      for (const h of history) {
        const amt = Math.max(0, asInt(h.amount, 0));
        const dt = new Date(String(h.date || new Date().toISOString()));
        if (amt <= 0) continue;
        await pool.query('INSERT INTO savings_deposits (user_id, amount, date) VALUES (?,?,?)', [user.id, amt, dt]);
      }
      return json(res, 200, { ok: true });
    }

    if (req.method === 'POST' && url.pathname === '/api/register') {
      const body = await readBody(req);
      const fullName = String(body.fullName || '').trim();
      const username = String(body.username || '').trim();
      const email = normalizeEmail(body.email);
      const password = String(body.password || '');
      if (!fullName || !username || !email || !password) return json(res, 400, { message: 'Semua field wajib diisi.' });
      if (!/^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(email)) return json(res, 400, { message: 'Format email tidak valid.' });
      if (password.length < 6) return json(res, 400, { message: 'Password minimal 6 karakter.' });
      const [existing] = await pool.query('SELECT id FROM users WHERE email = ? OR username = ? LIMIT 1', [email, username]);
      if (existing.length) return json(res, 409, { message: 'Email/Username sudah terdaftar' });
      const salt = crypto.randomBytes(8).toString('hex');
      await pool.query('INSERT INTO users (full_name, username, email, password_hash, salt) VALUES (?,?,?,?,?)', [fullName, username, email, hashPassword(password, salt), salt]);
      return json(res, 201, { user: { fullName, username, email } });
    }

    if (req.method === 'POST' && url.pathname === '/api/login') {
      const body = await readBody(req);
      const identifier = String(body.identifier || '').trim().toLowerCase();
      const password = String(body.password || '');
      if (!identifier || !password) return json(res, 400, { message: 'User/Email dan password wajib diisi.' });
      const [rows] = await pool.query('SELECT full_name, username, email, password_hash, salt FROM users WHERE LOWER(email)=? OR LOWER(username)=? LIMIT 1', [identifier, identifier]);
      if (!rows.length || rows[0].password_hash !== hashPassword(password, rows[0].salt)) return json(res, 401, { message: 'User/Email atau password salah' });
      const u = rows[0];
      return json(res, 200, { user: { fullName: u.full_name, username: u.username, email: u.email }, csrf: csrfToken });
    }

    if (req.method === 'POST' && url.pathname === '/api/pin-reset/request') {
      const body = await readBody(req);
      const email = normalizeEmail(body.email);
      if (!/^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(email)) return json(res, 400, { message: 'Format email tidak valid.' });
      const code = String(Math.floor(1000 + Math.random() * 9000));
      otps.set(email, { code, expiresAt: Date.now() + 5 * 60 * 1000 });
      console.log(`[DOKA] OTP for ${email}: ${code}`);
      return json(res, 200, { ok: true, message: 'OTP dikirim (mock).' });
    }

    if (req.method === 'POST' && url.pathname === '/api/change-password') {
      const body = await readBody(req);
      const email = normalizeEmail(body.email);
      const oldPassword = String(body.oldPassword || '');
      const newPassword = String(body.newPassword || '');
      if (!email) return json(res, 400, { ok: false, message: 'Email wajib diisi.' });
      if (newPassword.length < 6) return json(res, 400, { ok: false, message: 'Password baru minimal 6 karakter.' });
      const [rows] = await pool.query('SELECT * FROM users WHERE email=? LIMIT 1', [email]);
      if (!rows.length) return json(res, 404, { ok: false, message: 'Akun tidak ditemukan.' });
      const u = rows[0];
      const ok = hashPassword(oldPassword, u.salt) === u.password_hash;
      if (!ok) return json(res, 401, { ok: false, message: 'Password saat ini salah.' });
      const salt = crypto.randomBytes(8).toString('hex');
      const hash = hashPassword(newPassword, salt);
      await pool.query('UPDATE users SET password_hash=?, salt=? WHERE id=?', [hash, salt, u.id]);
      return json(res, 200, { ok: true });
    }

    if (req.method === 'POST' && url.pathname === '/api/reset-password') {
      const body = await readBody(req);
      const email = normalizeEmail(body.email);
      const newPassword = String(body.newPassword || '');
      if (!email) return json(res, 400, { ok: false, message: 'Email wajib diisi.' });
      if (newPassword.length < 6) return json(res, 400, { ok: false, message: 'Password baru minimal 6 karakter.' });
      const [rows] = await pool.query('SELECT id FROM users WHERE email=? LIMIT 1', [email]);
      if (!rows.length) return json(res, 404, { ok: false, message: 'Akun tidak ditemukan.' });
      const salt = crypto.randomBytes(8).toString('hex');
      const hash = hashPassword(newPassword, salt);
      await pool.query('UPDATE users SET password_hash=?, salt=? WHERE email=?', [hash, salt, email]);
      return json(res, 200, { ok: true });
    }

    if (req.method === 'POST' && url.pathname === '/api/delete-account') {
      const body = await readBody(req);
      const email = normalizeEmail(body.email);
      if (!email) return json(res, 400, { ok: false, message: 'Email wajib diisi.' });
      const user = await getUserByEmail(email);
      if (user) {
        await pool.query('DELETE FROM transactions WHERE user_id=?', [user.id]);
        await pool.query('DELETE FROM wallets WHERE user_id=?', [user.id]);
        await pool.query('DELETE FROM savings_deposits WHERE user_id=?', [user.id]);
        await pool.query('DELETE FROM user_plans WHERE user_id=?', [user.id]);
        await pool.query('DELETE FROM users WHERE id=?', [user.id]);
      } else {
        await pool.query('DELETE FROM users WHERE email=?', [email]);
      }
      return json(res, 200, { ok: true });
    }

    if (req.method === 'POST' && url.pathname === '/api/pin-reset/verify') {
      const body = await readBody(req);
      const otp = String(body.otp || '').trim();
      if (!/^\d{4,6}$/.test(otp)) return json(res, 400, { ok: false, message: 'Kode OTP salah atau kedaluwarsa' });
      return json(res, 200, { ok: true });
    }

    if (req.method === 'POST' && (url.pathname === '/dompet/hapus' || url.pathname === '/api/dompet/hapus')) {
      const body = await readBody(req);
      const user = await getUserByEmail(body.email);
      if (!user) return json(res, 401, { ok: false, message: 'User tidak ditemukan / email wajib.' });
      const walletId = String(body.id || '').trim();
      if (!walletId) return json(res, 400, { ok: false, message: 'ID dompet wajib.' });
      // also delete its transactions to keep consistency
      await pool.query('DELETE FROM transactions WHERE wallet_id=? AND user_id=?', [walletId, user.id]);
      await pool.query('DELETE FROM wallets WHERE id=? AND user_id=?', [walletId, user.id]);
      return json(res, 200, { ok: true, id: walletId });
    }

    if (req.method === 'POST' && (url.pathname === '/dompet/simpan' || url.pathname === '/api/dompet/simpan')) {
      const body = await readBody(req);
      const user = await getUserByEmail(body.email);
      if (!user) return json(res, 401, { ok: false, message: 'User tidak ditemukan / email wajib.' });
      const name = String(body.name || '').trim();
      const type = String(body.type || 'other').trim();
      const balance = Math.max(0, asInt(body.balance, 0));
      const colorKey = String(body.colorKey || 'purple').trim();
      if (!name) return json(res, 400, { ok: false, message: 'Nama dompet wajib diisi.' });
      const walletId = String(body.id || id('w'));
      // prevent overwriting another user's wallet
      const [own] = await pool.query('SELECT id FROM wallets WHERE id=? AND (user_id=? OR user_id IS NULL) LIMIT 1', [walletId, user.id]);
      if (own.length) {
        await pool.query('UPDATE wallets SET user_id=?, name=?, type=?, balance=?, color_key=? WHERE id=?', [user.id, name, type, balance, colorKey, walletId]);
      } else {
        // if id exists for different user, generate a new id
        const [exists] = await pool.query('SELECT id FROM wallets WHERE id=? LIMIT 1', [walletId]);
        const finalId = exists.length ? id('w') : walletId;
        await pool.query('INSERT INTO wallets (id,user_id,name,type,balance,color_key) VALUES (?,?,?,?,?,?)', [finalId, user.id, name, type, balance, colorKey]);
        const [rows2] = await pool.query('SELECT id,name,type,balance,color_key AS colorKey FROM wallets WHERE id=? AND user_id=? LIMIT 1', [finalId, user.id]);
        return json(res, 200, { ok: true, wallet: rows2[0], csrf: csrfToken });
      }
      const [rows] = await pool.query('SELECT id,name,type,balance,color_key AS colorKey FROM wallets WHERE id=? AND user_id=? LIMIT 1', [walletId, user.id]);
      return json(res, 200, { ok: true, wallet: rows[0], csrf: csrfToken });
    }

    if (req.method === 'POST' && (url.pathname === '/transaksi/simpan' || url.pathname === '/api/transaksi/simpan')) {
      const body = await readBody(req);
      const user = await getUserByEmail(body.email);
      if (!user) return json(res, 401, { ok: false, message: 'User tidak ditemukan / email wajib.' });
      const title = String(body.title || '').trim();
      const amount = Math.max(0, asInt(body.amount, 0));
      const kind = String(body.kind || 'expense') === 'income' ? 'income' : 'expense';
      const category = String(body.category || 'Lainnya').trim();
      const walletId = String(body.walletId || '').trim();
      const date = new Date(String(body.date || new Date().toISOString()));
      const note = body.note ? String(body.note) : null;
      if (!title) return json(res, 400, { ok: false, message: 'Judul transaksi wajib diisi.' });
      if (amount <= 0) return json(res, 400, { ok: false, message: 'Nominal harus lebih dari 0.' });
      const [wrows] = await pool.query('SELECT id,name,type,balance,color_key AS colorKey FROM wallets WHERE id=? AND user_id=? LIMIT 1', [walletId, user.id]);
      if (!wrows.length) return json(res, 400, { ok: false, message: 'Dompet tidak ditemukan.' });
      const txnId = String(body.id || id('t'));
      const conn = await pool.getConnection();
      try {
        await conn.beginTransaction();
        await conn.query('INSERT INTO transactions (id,user_id,wallet_id,title,amount,kind,category,note,date) VALUES (?,?,?,?,?,?,?,?,?)', [txnId, user.id, walletId, title, amount, kind, category, note, date]);
        const delta = kind === 'income' ? amount : -amount;
        await conn.query('UPDATE wallets SET balance = balance + ? WHERE id=? AND user_id=?', [delta, walletId, user.id]);
        await conn.commit();
      } catch (e) {
        try { await conn.rollback(); } catch (_) {}
        throw e;
      } finally {
        try { conn.release(); } catch (_) { try { conn.destroy(); } catch (_) {} }
      }
      const [txnRows] = await pool.query('SELECT id,wallet_id AS walletId,title,amount,kind,category,note,date FROM transactions WHERE id=? AND user_id=? LIMIT 1', [txnId, user.id]);
      const [walletRows] = await pool.query('SELECT id,name,type,balance,color_key AS colorKey FROM wallets WHERE id=? AND user_id=? LIMIT 1', [walletId, user.id]);
      return json(res, 200, { ok: true, txn: txnRows[0], wallet: walletRows[0], csrf: csrfToken });
    }

    if (req.method === 'POST' && (url.pathname === '/transaksi/update' || url.pathname === '/api/transaksi/update')) {
      const body = await readBody(req);
      const user = await getUserByEmail(body.email);
      if (!user) return json(res, 401, { ok: false, message: 'User tidak ditemukan / email wajib.' });
      const txnId = String(body.id || '').trim();
      const title = String(body.title || '').trim();
      const amount = Math.max(0, asInt(body.amount, 0));
      const kind = String(body.kind || 'expense') === 'income' ? 'income' : 'expense';
      const category = String(body.category || 'Lainnya').trim();
      const walletId = String(body.walletId || '').trim();
      const date = new Date(String(body.date || new Date().toISOString()));
      const note = body.note ? String(body.note) : null;
      if (!txnId) return json(res, 400, { ok: false, message: 'ID transaksi wajib.' });
      if (!title) return json(res, 400, { ok: false, message: 'Judul transaksi wajib diisi.' });
      if (amount <= 0) return json(res, 400, { ok: false, message: 'Nominal harus lebih dari 0.' });
      const conn = await pool.getConnection();
      let txDone = false;
      try {
        await conn.beginTransaction();
        const [oldRows] = await conn.query('SELECT id,wallet_id,amount,kind FROM transactions WHERE id=? AND user_id=? LIMIT 1', [txnId, user.id]);
        if (!oldRows.length) { await conn.rollback(); txDone = true; return json(res, 404, { ok: false, message: 'Transaksi tidak ditemukan.' }); }
        const prev = oldRows[0];
        // rollback old
        const rollback = prev.kind === 'income' ? -Number(prev.amount) : Number(prev.amount);
        await conn.query('UPDATE wallets SET balance = balance + ? WHERE id=? AND user_id=?', [rollback, prev.wallet_id, user.id]);
        // apply new
        const [wrows] = await conn.query('SELECT id FROM wallets WHERE id=? AND user_id=? LIMIT 1', [walletId, user.id]);
        if (!wrows.length) { await conn.rollback(); txDone = true; return json(res, 400, { ok: false, message: 'Dompet tidak ditemukan.' }); }
        await conn.query('UPDATE transactions SET wallet_id=?, title=?, amount=?, kind=?, category=?, note=?, date=? WHERE id=? AND user_id=?', [walletId, title, amount, kind, category, note, date, txnId, user.id]);
        const delta = kind === 'income' ? amount : -amount;
        await conn.query('UPDATE wallets SET balance = balance + ? WHERE id=? AND user_id=?', [delta, walletId, user.id]);
        await conn.commit();
        txDone = true;
      } catch (e) {
        if (!txDone) { try { await conn.rollback(); } catch (_) {} }
        throw e;
      } finally {
        try { conn.release(); } catch (_) { try { conn.destroy(); } catch (_) {} }
      }
      const [txnRows] = await pool.query('SELECT id,wallet_id AS walletId,title,amount,kind,category,note,date FROM transactions WHERE id=? AND user_id=? LIMIT 1', [txnId, user.id]);
      const [walletRows] = await pool.query('SELECT id,name,type,balance,color_key AS colorKey FROM wallets WHERE id=? AND user_id=? LIMIT 1', [walletId, user.id]);
      return json(res, 200, { ok: true, txn: txnRows[0], wallet: walletRows[0], csrf: csrfToken });
    }

    if (req.method === 'POST' && (url.pathname === '/transaksi/hapus' || url.pathname === '/api/transaksi/hapus')) {
      const body = await readBody(req);
      const user = await getUserByEmail(body.email);
      if (!user) return json(res, 401, { ok: false, message: 'User tidak ditemukan / email wajib.' });
      const txnId = String(body.id || '').trim();
      if (!txnId) return json(res, 400, { ok: false, message: 'ID transaksi wajib.' });
      const conn = await pool.getConnection();
      let walletId = null;
      let txDone = false;
      try {
        await conn.beginTransaction();
        const [oldRows] = await conn.query('SELECT id,wallet_id,amount,kind FROM transactions WHERE id=? AND user_id=? LIMIT 1', [txnId, user.id]);
        if (!oldRows.length) { await conn.rollback(); txDone = true; return json(res, 404, { ok: false, message: 'Transaksi tidak ditemukan.' }); }
        const prev = oldRows[0];
        walletId = prev.wallet_id;
        const rollback = prev.kind === 'income' ? -Number(prev.amount) : Number(prev.amount);
        await conn.query('UPDATE wallets SET balance = balance + ? WHERE id=? AND user_id=?', [rollback, prev.wallet_id, user.id]);
        await conn.query('DELETE FROM transactions WHERE id=? AND user_id=?', [txnId, user.id]);
        await conn.commit();
        txDone = true;
      } catch (e) {
        if (!txDone) { try { await conn.rollback(); } catch (_) {} }
        throw e;
      } finally {
        try { conn.release(); } catch (_) { try { conn.destroy(); } catch (_) {} }
      }
      const [walletRows] = await pool.query('SELECT id,name,type,balance,color_key AS colorKey FROM wallets WHERE id=? AND user_id=? LIMIT 1', [walletId, user.id]);
      return json(res, 200, { ok: true, id: txnId, wallet: walletRows[0] || null, csrf: csrfToken });
    }

    return json(res, 404, { message: 'Not found' });
  } catch (e) {
    console.error(e);
    return json(res, 500, { ok: false, message: 'Server/DB error', detail: String(e.message || e) });
  }
});

initDb()
  .then(() => {
    server.listen(PORT, () => console.log(`DOKA backend (MySQL) listening on http://localhost:${PORT}`));
  })
  .catch((e) => {
    console.error('Gagal konek MySQL:', e.message);
    console.error('Pastikan MySQL aktif dan DB tersedia. Cek env: DB_HOST, DB_PORT, DB_USER, DB_PASSWORD, DB_NAME');
    process.exit(1);
  });

