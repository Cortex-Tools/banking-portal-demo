// Online Banking Portal - demo API.
// Dependencies are intentionally outdated. The code only USES some of them, so that
// Cortex Cloud reachability returns REACHABLE for some CVEs and NO_USAGE_FOUND for others:
//   used:     express, ejs, lodash (template), jsonwebtoken (sign/verify), axios (get)
//   NOT used: minimist, moment, node-forge  (declared in package.json only)
// User input is never passed to the vulnerable functions, so the running app is not exploitable.
const express = require('express');
const path = require('path');
const { renderStatement } = require('./statement');
const { issueToken, checkToken } = require('./auth');
const { fetchRates } = require('./rates');

const app = express();
app.set('view engine', 'ejs');
app.set('views', path.join(__dirname, '..', 'views'));
app.use(express.json());

const ACCOUNTS = [
  { id: 'FR76-0001', owner: 'Demo Customer', balance: 12450.32, currency: 'EUR' },
  { id: 'FR76-0002', owner: 'Demo Customer', balance: 830.1, currency: 'EUR' },
];

app.get('/', (req, res) => res.render('index', { accounts: ACCOUNTS }));
app.get('/health', (req, res) => res.json({ status: 'ok' }));
app.post('/login', (req, res) => res.json({ token: issueToken('demo-customer') }));
app.get('/accounts', checkToken, (req, res) => res.json(ACCOUNTS));
app.get('/accounts/:id/statement', checkToken, (req, res) => {
  const acc = ACCOUNTS.find((a) => a.id === req.params.id);
  if (!acc) return res.status(404).json({ error: 'unknown account' });
  res.type('text/plain').send(renderStatement(acc));
});
app.get('/rates', async (req, res) => res.json(await fetchRates()));

const port = process.env.PORT || 8080;
app.listen(port, () => console.log(`banking portal listening on ${port}`));
