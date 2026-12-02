const jwt = require('jsonwebtoken');
const SECRET = process.env.JWT_SECRET || 'change-me-demo-only';
function issueToken(sub) { return jwt.sign({ sub }, SECRET, { algorithm: 'HS256', expiresIn: '1h' }); }
function checkToken(req, res, next) {
  const h = req.headers.authorization || '';
  try { req.user = jwt.verify(h.replace(/^Bearer /, ''), SECRET, { algorithms: ['HS256'] }); return next(); }
  catch (e) { return res.status(401).json({ error: 'invalid token' }); }
}
module.exports = { issueToken, checkToken };
