const axios = require('axios');
// Fixed URL, never user-controlled.
async function fetchRates() {
  try { const r = await axios.get('https://api.frankfurter.app/latest?from=EUR', { timeout: 3000 }); return r.data; }
  catch (e) { return { base: 'EUR', rates: {}, note: 'rates unavailable' }; }
}
module.exports = { fetchRates };
