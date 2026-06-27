#!/usr/bin/env bash
# Debug helper — loads index.js and reports any require/syntax errors
set -e
cd "$(dirname "$0")"
node -e "
process.on('uncaughtException', function(e) { console.error('UNCAUGHT:', e.message); process.exit(1); });
process.on('unhandledRejection', function(e) { console.error('UNHANDLED:', e); process.exit(1); });
try {
  var mod = require('./index.js');
  console.log('Module loaded OK. Exports:', Object.keys(mod));
} catch(e) {
  console.error('LOAD ERROR:', e.message);
  process.exit(1);
}
"
