const _ = require('lodash');
// lodash.template is the function affected by CVE-2021-23337. The template is a constant,
// never user-controlled: reachable for the scanner, not exploitable at runtime.
const TEMPLATE = _.template('Statement for <%= id %> (<%= owner %>)\nBalance: <%= balance %> <%= currency %>\n');
function renderStatement(account) {
  return TEMPLATE(_.pick(account, ['id', 'owner', 'balance', 'currency']));
}
module.exports = { renderStatement };
